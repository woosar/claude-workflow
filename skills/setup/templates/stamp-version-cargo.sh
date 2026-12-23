#!/usr/bin/env bash
# Writes a version into every Cargo.toml and Cargo.lock of this repo.
# Usage: stamp-version.sh <vMAJOR.MINOR.PATCH>   (run from the repo root)
# The repo has one version. Crates with another version keep theirs.
# Needs cargo to find the crates. It compiles and downloads nothing.
set -euo pipefail

# The folders of all Cargo workspaces and of packages outside of one. The
# first one says what the current version is.
workspaces=(.)

if [[ ! "${1:-}" =~ ^v([0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
  echo "version '${1:-}' is not vMAJOR.MINOR.PATCH" >&2
  exit 1
fi
version="${BASH_REMATCH[1]}"

export LC_ALL=C # positions in files are bytes
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# One line per crate (name, version, manifest), then one for its workspace.
# BINMODE keeps Windows line endings in the awk of Git Bash.
for workspace in "${workspaces[@]}"; do
  (cd "$workspace" && cargo metadata --no-deps --format-version 1 --manifest-path Cargo.toml) |
    awk -v BINMODE=3 '
      BEGIN { RS = "\"" } # every other record is a string
      in_string {
        text = text $0
        if (match($0, /\\+$/) && RLENGTH % 2) { text = text "\""; next } # escaped quote
        in_string = 0
        has_text = 1
        next
      }
      {
        if (has_text && /^[ \t\r\n]*:/) key[depth] = text
        else if (has_text && depth == 1 && key[1] == "workspace_root") root = text
        else if (has_text && depth == 3 && key[1] == "packages") field[key[3]] = text
        for (i = 1; i <= length($0); i++) {
          c = substr($0, i, 1)
          if (c == "{" || c == "[") depth++
          if (c != "}" && c != "]") continue
          if (depth == 3 && key[1] == "packages") {
            gsub(/\\\\/, "/", field["manifest_path"]) # Windows
            print "crate\t" field["name"] "\t" field["version"] "\t" field["manifest_path"]
          }
          depth--
        }
        in_string = 1
        text = ""
      }
      END { gsub(/\\\\/, "/", root); print "workspace\t" root }
    '
done > "$work/crates"

# Works out every change and writes the new files into $work. Nothing in the
# repo changes until all of it has worked.
awk -v BINMODE=3 -v new="$version" -v work="$work" '
  function fail(message) {
    print message > "/dev/stderr"
    exit 1
  }

  # Reads a whole file into S.
  function load(file,   found) {
    S = ""
    found = (getline S < file)
    close(file)
    return found > 0
  }

  # A small TOML reader. It notes each value with its key, such as
  # dependencies/a/version, and its place in the file.
  function parse(file,   table, c) {
    if (!load(file)) fail("can not read " file)
    FILE = file
    P = (substr(S, 1, 3) == "\357\273\277" ? 4 : 1) # byte order mark
    N = length(S)
    count = tables = 0
    split("", value)
    table = ""
    for (skip(); P <= N; skip()) {
      if (substr(S, P, 2) == "[[") {
        P += 2
        table = read_key("") SEP (++tables)
        P += 2
      } else if (substr(S, P, 1) == "[") {
        P++
        table = read_key("")
        P++
      } else read_pair(table)
    }
  }
  function skip() { # white space and comments
    while (P <= N) {
      if (substr(S, P, 1) == "#") while (P <= N && substr(S, P, 1) != "\n") P++
      else if (substr(S, P, 1) ~ /[ \t\r\n]/) P++
      else return
    }
  }
  function read_key(key,   start) {
    while (1) {
      skip()
      start = P
      if (substr(S, P, 1) ~ /["\047]/) read_string()
      else {
        while (substr(S, P, 1) ~ /[A-Za-z0-9_-]/) P++
        text = substr(S, start, P - start)
      }
      if (P == start) fail("can not read " FILE " at byte " P)
      key = (key == "" ? "" : key SEP) text
      skip()
      if (substr(S, P, 1) != ".") return key
      P++
    }
  }
  function read_string(   quote, c) { # sets text, from and to
    quote = substr(S, P, 1)
    if (substr(S, P, 3) == quote quote quote) quote = quote quote quote
    P += length(quote)
    from = P
    while (P <= N && substr(S, P, length(quote)) != quote)
      P += (substr(S, P, 1) == "\\" && quote ~ /"/ ? 2 : 1)
    to = P
    text = substr(S, from, to - from)
    P += length(quote)
    while (length(quote) == 3 && substr(S, P, 1) == substr(quote, 1, 1)) P++
  }
  function read_pair(table,   key) {
    key = read_key(table)
    P++ # the equals sign
    read_value(key)
  }
  function read_value(key,   c, i) {
    skip()
    c = substr(S, P, 1)
    if (c == "[" || c == "{") {
      P++
      for (skip(); substr(S, P, 1) != (c == "[" ? "]" : "}"); skip()) {
        if (P > N) fail("can not read " FILE)
        if (substr(S, P, 1) == ",") P++
        else if (c == "[") read_value(key SEP (++i))
        else read_pair(key)
      }
      P++
      return
    }
    if (c ~ /["\047]/) read_string()
    else {
      from = P
      while (P <= N && substr(S, P, 1) !~ /[],}#\r\n]/) P++
      to = P
      text = substr(S, from, to - from)
      sub(/[ \t]+$/, "", text)
      if (text == "") fail("can not read " FILE " at byte " P)
    }
    count++
    keys[count] = key
    starts[count] = from
    ends[count] = to
    value[key] = text
  }

  function folder(file) {
    sub(/\/[^\/]*$/, "", file)
    return file
  }
  function resolve(base, path,   part, n, i, out, depth) { # an absolute path without . and ..
    if (path !~ /^(\/|[A-Za-z]:)/) path = base "/" path
    n = split(path, part, "/")
    for (i = 1; i <= n; i++) {
      if (part[i] == "" || part[i] == ".") continue
      if (part[i] == "..") depth--
      else out[++depth] = part[i]
    }
    path = ""
    for (i = 1; i <= depth; i++) path = path "/" out[i]
    return path
  }

  # Is this the key of a dependency, such as dependencies/a?
  function is_dependency(key,   part, n) {
    n = split(key, part, SEP)
    if (n == 3 && part[1] == "patch") return 1
    if (part[n - 1] !~ /^((dev|build)[-_])?dependencies$/) return 0
    return n == 2 || (n == 3 && part[1] == "workspace") || (n == 4 && part[1] == "target")
  }
  function new_requirement(old_one, key,   operator) {
    if (old_one ~ /^[ \t]*(\*|>[^=,]*)[ \t]*$/) return old_one # always allows the next version
    if (old_one !~ /^[ \t]*(=|\^|~|>=|<=)?[ \t]*[0-9][0-9A-Za-z.+-]*[ \t]*$/) {
      gsub(SEP, ".", key)
      fail(FILE ": " key " = \"" old_one "\" is a range. Use a single version.")
    }
    operator = old_one
    sub(/[0-9].*/, "", operator)
    return operator new
  }

  function output(file) { # where the new content of this file goes
    print ++outputs "\t" file > (work "/changed")
    return work "/" outputs
  }
  function stamp_manifest(file,   i, key, parent, text, last, out, changed) {
    parse(file)
    last = 1
    for (i = 1; i <= count; i++) {
      key = keys[i]
      text = value[key]
      if (key == "package" SEP "version" || key == "workspace" SEP "package" SEP "version") {
        if (text == old) {
          text = new
          stamped[file, key] = 1
        }
      } else if (key ~ (SEP "version$")) {
        parent = substr(key, 1, length(key) - length(SEP "version"))
        if (is_dependency(parent) && (parent SEP "path") in value &&
            resolve(folder(file), value[parent SEP "path"]) in moved_folder)
          text = new_requirement(text, key)
      }
      if (text == value[key]) continue
      if (!changed++) out = output(file)
      printf "%s%s", substr(S, last, starts[i] - last), text > out
      last = ends[i]
    }
    if (changed) {
      printf "%s", substr(S, last) > out
      close(out)
    }
    inherits[file] = value["package" SEP "version" SEP "workspace"] == "true"
  }

  function stamp_lockfile(file,   line, n, i, text, part, name, at, found, out) {
    if (!load(file)) return
    n = split(S, line, "\n")
    for (i = 1; i <= n + 1; i++) {
      text = line[i]
      sub(/\r$/, "", text)
      if (i > n || text ~ /^\[/) {
        if (at) { # crates without a source are local ones
          sub(/"[^"]*"/, "\"" new "\"", line[at])
          found = 1
        }
        name = ""
        at = 0
      }
      else if (text ~ /^name = "/) { split(text, part, "\""); name = part[2] }
      else if (text == "version = \"" old "\"" && name in moved_name) at = i
      else if (text ~ /^source = "/) at = 0
      else if (text ~ /^ "[^ ]+ [^ ]+",?$/) { # names its version if there are several
        split(text, part, /[ "]+/)
        if (part[2] in moved_name && part[3] == old) {
          sub(/ [^ "]+"/, " " new "\"", line[i])
          found = 1
        }
      }
    }
    if (!found) return
    out = output(file)
    for (i = 1; i <= n; i++) printf "%s%s", line[i], (i < n ? "\n" : "") > out
    close(out)
  }

  BEGIN {
    SEP = "\034"
    RS = "\001" # not in any of the files, so a record is a whole file

    load(work "/crates")
    lines = split(S, line, "\n")
    for (i = 1; i <= lines; i++) {
      split(line[i], part, "\t")
      if (part[1] == "crate" && !(part[4] in crate_name)) {
        crates[++crate_count] = part[4]
        crate_name[part[4]] = part[2]
        crate_version[part[4]] = part[3]
      }
      if (part[1] == "workspace") {
        roots[++root_count] = part[2]
        for (; assigned < crate_count; ) root_of[crates[++assigned]] = part[2]
      }
    }

    # The current version
    parse(roots[1] "/Cargo.toml")
    old = value["workspace" SEP "package" SEP "version"]
    if (old == "") old = crate_version[roots[1] "/Cargo.toml"]
    if (old == "") {
      for (i = 1; i <= crate_count; i++) {
        text = crate_version[crates[i]]
        if (++uses[text] == most) tie = 1
        if (uses[text] > most) { most = uses[text]; old = text; tie = 0 }
      }
      if (tie) {
        message = "can not tell which version is the one of the repo:"
        for (i = 1; i <= crate_count; i++)
          message = message "\n  " crate_name[crates[i]] " " crate_version[crates[i]]
        fail(message)
      }
    }
    if (old == "") fail("no crate has a version")
    if (old == new) {
      print "the version is already " new
      exit
    }

    for (i = 1; i <= crate_count; i++) {
      file = crates[i]
      files[file] = 1
      if (crate_version[file] != old) continue
      moved_name[crate_name[file]] = 1
      moved_folder[resolve("", folder(file))] = 1
    }
    for (i = 1; i <= root_count; i++) files[roots[i] "/Cargo.toml"] = 1
    for (file in files) stamp_manifest(file)
    for (i = 1; i <= root_count; i++)
      if (!(roots[i] in done)) { done[roots[i]]; stamp_lockfile(roots[i] "/Cargo.lock") }

    for (i = 1; i <= crate_count; i++) {
      file = crates[i]
      if (crate_version[file] != old || (file, "package" SEP "version") in stamped) continue
      if (inherits[file] && (root_of[file] "/Cargo.toml", "workspace" SEP "package" SEP "version") in stamped) continue
      fail("found no version to change in " file)
    }
    if (!outputs) fail("found no version " old " to change")
  }
'

if [[ -f "$work/changed" ]]; then
  while IFS=$'\t' read -r number file; do
    cat "$work/$number" > "$file"
  done < "$work/changed"
fi
