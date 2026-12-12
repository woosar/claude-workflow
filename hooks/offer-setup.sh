#!/usr/bin/env bash
# SessionStart hook: tells Claude to offer the setup in a GitHub repo without it.
# Prints nothing if there is nothing to offer, makes no network calls and never
# fails, so it can't get in the way of a session.

rules=".claude/rules/git-workflow.md"

[[ -n "${CLAUDE_PLUGIN_DATA:-}" ]] || exit 0
root="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
url="$(git remote get-url origin 2>/dev/null)" || exit 0
[[ "$url" =~ github\.com[:/]+([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+)/?$ ]] || exit 0
owner="${BASH_REMATCH[1]}"
name="${BASH_REMATCH[2]%.git}"

# Set up already, here or on the default branch while an older one is checked out.
[[ -e "$root/$rules" ]] && exit 0
git cat-file -e "origin/HEAD:$rules" 2>/dev/null && exit 0

answered="$CLAUDE_PLUGIN_DATA/answered"
marker="$answered/${owner}__${name}"
[[ -e "$marker" ]] && exit 0
mkdir -p "$answered" 2>/dev/null || exit 0

cat <<TEXT
The dev-workflow plugin is installed, but $owner/$name is not set up for it yet. The setup is done once per repo, through a pull request: after that Claude takes every change from issue to pull request on its own, and GitHub Actions tags a version after each merge.

The user wants to be offered this setup once per repo. The offer belongs at the end of the first reply, after whatever they asked for, as one short question. It doesn't apply in a non-interactive session or inside a subagent.

Whatever they answer, this command records it, so the offer doesn't come up again: touch "$marker"

If they accept, the skill dev-workflow:setup does the setup. If they decline, they can still run /dev-workflow:setup later.
TEXT
exit 0
