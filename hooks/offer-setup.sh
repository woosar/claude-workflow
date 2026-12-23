#!/usr/bin/env bash
# SessionStart hook: tells Claude to offer the setup in a GitHub repo without it,
# once per repo, or an update where the repo's copy of the workflow is older than
# the plugin, once per repo and minor version.
# Prints nothing if there is nothing to offer, makes no network calls and never
# fails, so it can't get in the way of a session.

rules=".claude/rules/git-workflow.md"
# With Copilot, the workflow is here. If the repo is for Claude too, $rules only
# points to it.
instructions=".github/instructions/git-workflow.instructions.md"

# Git Bash on Windows would take origin/HEAD:.claude/... for a list of paths and
# rewrite it.
export MSYS_NO_PATHCONV=1
# In a partial clone, git would download a file that is missing.
export GIT_NO_LAZY_FETCH=1

minor() { # <text> <what comes before the version>: MAJOR.MINOR as one number
  [[ "$1" =~ $2([0-9]+)\.([0-9]+)\. ]] || return
  echo $((10#${BASH_REMATCH[1]} * 1000000 + 10#${BASH_REMATCH[2]}))
}

[[ -n "${CLAUDE_PLUGIN_DATA:-}" ]] || exit 0
# Claude Code sets this to 0 when nobody is there to answer, as in `claude -p`.
[[ "${CLAUDE_CODE_SESSION_ATTENDED:-}" != 0 ]] || exit 0
root="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
url="$(git remote get-url origin 2>/dev/null)" || exit 0
[[ "$url" =~ github\.com[:/]+([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+)/?$ ]] || exit 0
owner="${BASH_REMATCH[1]}"
name="${BASH_REMATCH[2]%.git}"

offered="$CLAUDE_PLUGIN_DATA/offered"
latest=""
# Set up already, here or on the default branch while an older one is checked out.
# One copy that is up to date is enough: the other one is only an old checkout.
if [[ -e "$root/$rules" ]] || git cat-file -e "origin/HEAD:$rules" 2>/dev/null; then
  plugin="${CLAUDE_PLUGIN_ROOT:-${BASH_SOURCE[0]%/*}/..}/.claude-plugin/plugin.json"
  latest="$(minor "$(cat "$plugin" 2>/dev/null)" '"version": *"')"
  [[ -n "$latest" ]] || exit 0
  for file in "$rules" "$instructions"; do
    for text in "$(cat "$root/$file" 2>/dev/null)" "$(git show "origin/HEAD:$file" 2>/dev/null)"; do
      copy="$(minor "$text" '<!-- dev-workflow ')"
      [[ "${copy:-0}" -ge "$latest" ]] && exit 0
    done
  done
  offered="$offered/update-$latest"
fi

# Recorded here and not by Claude, which needs the user's permission to write to
# this folder. If it can't be recorded, the offer would come up every time.
marker="$offered/${owner}__${name}"
[[ -e "$marker" ]] && exit 0
mkdir -p "$offered" 2>/dev/null || exit 0
(: > "$marker") 2>/dev/null || exit 0

if [[ -n "$latest" ]]; then
  cat <<TEXT
The dev-workflow plugin is installed, and $owner/$name is set up for it, but the repo's copy of the workflow is older than the plugin. Updating the plugin doesn't change that copy, so it may lack newer rules.

The user wants to be offered this update once per repo and minor version of the plugin. The offer belongs at the end of the first reply, after whatever they asked for, as one short question. This is the only session that gets this note for this version, so nothing has to be recorded.

If they accept, the skill dev-workflow:update does the update. Nothing in the repo changes unless they accept. If they decline, they can still run /dev-workflow:update later.
TEXT
  exit 0
fi

cat <<TEXT
The dev-workflow plugin is installed, but $owner/$name is not set up for it yet. The setup is done once per repo, through a pull request: after that Claude takes every change from issue to pull request on its own. If the user wants, GitHub Actions also tags a version after each merge.

The user wants to be offered this setup once per repo. The offer belongs at the end of the first reply, after whatever they asked for, as one short question. This is the only session that gets this note, so nothing has to be recorded.

If they accept, the skill dev-workflow:setup does the setup. If they decline, they can still run /dev-workflow:setup later.
TEXT
exit 0
