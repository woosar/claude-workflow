#!/usr/bin/env bash
# SessionStart hook: tells Claude to offer the setup in a GitHub repo without it,
# once per repo.
# Prints nothing if there is nothing to offer, makes no network calls and never
# fails, so it can't get in the way of a session.

rules=".claude/rules/git-workflow.md"

[[ -n "${CLAUDE_PLUGIN_DATA:-}" ]] || exit 0
# Claude Code sets this to 0 when nobody is there to answer, as in `claude -p`.
[[ "${CLAUDE_CODE_SESSION_ATTENDED:-}" != 0 ]] || exit 0
root="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
url="$(git remote get-url origin 2>/dev/null)" || exit 0
[[ "$url" =~ github\.com[:/]+([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+)/?$ ]] || exit 0
owner="${BASH_REMATCH[1]}"
name="${BASH_REMATCH[2]%.git}"

# Set up already, here or on the default branch while an older one is checked out.
[[ -e "$root/$rules" ]] && exit 0
git cat-file -e "origin/HEAD:$rules" 2>/dev/null && exit 0

# Recorded here and not by Claude, which needs the user's permission to write to
# this folder. If it can't be recorded, the offer would come up every time.
offered="$CLAUDE_PLUGIN_DATA/offered"
marker="$offered/${owner}__${name}"
[[ -e "$marker" ]] && exit 0
mkdir -p "$offered" 2>/dev/null || exit 0
(: > "$marker") 2>/dev/null || exit 0

cat <<TEXT
The dev-workflow plugin is installed, but $owner/$name is not set up for it yet. The setup is done once per repo, through a pull request: after that Claude takes every change from issue to pull request on its own, and GitHub Actions tags a version after each merge.

The user wants to be offered this setup once per repo. The offer belongs at the end of the first reply, after whatever they asked for, as one short question. This is the only session that gets this note, so nothing has to be recorded.

If they accept, the skill dev-workflow:setup does the setup. If they decline, they can still run /dev-workflow:setup later.
TEXT
exit 0
