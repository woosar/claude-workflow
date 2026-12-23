---
name: update
description: Bring a repo that already has the dev workflow to its newest version. Updates the plugin, shows everything that is new in one list and opens one pull request. Use only when the user asks to update the workflow in a repo or accepts the offer to update it.
---

# Update the dev workflow

Update the plugin, then this repo's own copy of the workflow. The user approves once. The setup skill knows the templates and how to install them. This file says what an update does differently.

## 1. Check the repo

1. Run `git fetch` and bring the base branch up to date, as the repo's workflow says. If its copy doesn't say how, fast-forward only, and never touch uncommitted changes or local commits.
2. Look for `.claude/rules/git-workflow.md` and `.github/instructions/git-workflow.instructions.md`, in the main checkout and on the base branch on GitHub. If neither exists, point the user to `/dev-workflow:setup` and stop. If one only points to the other, the other one is the copy. The details may be in `starting-work.md` and `finishing-work.md`, in `.claude/workflow/` or `.github/dev-workflow/`. They belong to the copy.
3. Follow the rules in that copy from here on. If a pull request that updates the workflow is already open, give the user its link and stop.

## 2. Update the plugin

| Claude Code | Copilot CLI |
|---|---|
| `claude plugin marketplace update woosar` | `copilot plugin marketplace update woosar` |
| `claude plugin update dev-workflow@woosar` | `copilot plugin update dev-workflow@woosar` |

If this fails, or the plugin isn't installed this way, say so and go on with the version at hand.

## 3. Switch to the new version

This session still has the old skills loaded, but the new files are already on disk. No restart is needed.

- **Claude Code:** `claude plugin list --json` has an entry with the id `dev-workflow@woosar`. If there are several, take the one that is `enabled` here. The skills are in `skills/` in its `installPath`.
- **Copilot, or no such entry:** use the folder that contains this skill's folder. The setup skill is then [../setup/SKILL.md](../setup/SKILL.md). If it isn't there, tell the user to install the plugin or the setup skill, and stop.

Read `update/SKILL.md` there. If it differs from this file, follow it instead, from step 4 on. Then read `setup/SKILL.md` there, even if you know an older one. Its section "Updating" applies, and the rest of it where needed, except where this file differs. Take templates only from that folder.

## 4. Find out what is new

- **The copy records a version,** in a line `<!-- dev-workflow X.Y.Z -->` near the top: get the setup files of that version from GitHub, into a temporary folder outside the repo. The files are `SKILL.md` and everything in `templates/`:

  ```sh
  gh api "repos/woosar/claude-workflow/contents/skills/setup/<file>?ref=vX.Y.Z" -H "Accept: application/vnd.github.raw"
  ```

  What changed between those files and the new ones is new. Everything else that differs in the repo is the project's own adaptation and stays.
  If that version still has the whole workflow in `git-workflow.md`, compare it with the three current files together. Text that only moved is not new. The split itself is one item of the list, and not an optional one: "Updating" says how to apply it, and what to do if the user leaves it out.
- **No version, or the download fails:** compare the copy with the new templates and judge which differences are improvements, as "Updating" says.

The repo's answers on branch names and version tags stay. Read them from its files, as "Updating" says, take only the template blocks that fit them, and don't ask about them. Running the setup again is the way to change them.

Leave out what doesn't apply to this repo, what it already has, and changes to parts that the project dropped on purpose. New optional parts and code rules that fit are optional items. So are adding the other assistant and turning on auto-update, which "Updating" would ask about separately.

If nothing is new apart from optional items the user could have had before, say that the repo is up to date, name those in one line, and change nothing, not even the version line.

## 5. Show one list and ask once

Show a numbered list in chat, one plain line per item: what changes for the user, not which lines differ. List optional items separately, and say that they are only included if the user picks them.

Then ask for approval once, as "How to ask" in the setup skill describes: take everything except the optional items (recommended), choose items, or cancel. This replaces a question per improvement. If the user wants to choose and hasn't said which, let them pick from the list.

Ask anything else only if an item contradicts a rule of the project, or if the repo doesn't answer a new placeholder.

## 6. Apply it

- **Shared files:** one issue, one branch and one pull request, in a worktree if the repo uses them, as its rules say. The approved list is the plan, so don't start another interview. As in the setup, nothing in them names an assistant as an author, even if the repo's copy doesn't have that rule yet.
- **Ignored files:** change them directly in the main checkout.

Merge the approved changes into the repo's files and keep its adaptations. Set the version line as "Updating" says. Then do the checks for this kind of repo: step 7 of the setup skill, or "Check" in its `ignored.md` or `copilot.md`.

Finish with the link to the pull request. Merging is the user's step, and the repo has the update once they do. Ignored files apply from the next session on. If the plugin was updated, say that sessions that are already open keep the old one until `/reload-plugins` or a restart.
