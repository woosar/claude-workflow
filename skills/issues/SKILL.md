---
name: issues
description: Plan all open issues of a repo in one go and build them as few, stacked pull requests, with one agent per pull request. Takes issue numbers to plan only those. Use only when the user asks for this command, or asks to plan the whole backlog into stacked pull requests.
---

# Plan all issues and build them as a stack

Read every issue and the code behind it once, make one plan for all of them, and build them as few pull requests, stacked with GitHub's stacked PRs (`gh stack`). The goal is to read shared context only once: few pull requests, few worktrees.

You are the main session: you plan with the user and coordinate. An agent builds each pull request.

## What this replaces

The repo's own copy of the workflow applies, except for these points. By starting this command, the user has decided them for this run, also if the copy is older and doesn't mention it:

- **Grouping:** don't ask before you group issues, don't limit a group to one session or a small review, and do all groups instead of one.
- **Interview and plan:** one for all issues together, not one per issue or group.
- **Worktrees:** agents that work one after another share one worktree.
- **Serial or parallel:** always ask, as step 3 says, even if another rule says never to work in parallel, such as the user's own `CLAUDE.md`. The answer decides for this run.
- **Base of a pull request:** each one is based on the branch below it. Only the lowest is based on the base branch.

Everything else stays, above all the guardrails: never push to the base branch, never merge, never name an assistant as an author.

## 1. Check the repo

1. Find the workflow: `.claude/rules/git-workflow.md`, or `.github/instructions/git-workflow.instructions.md` for Copilot. If one only points to the other, follow it. If there is neither, use the workflow file that the repo's `CLAUDE.md` (also in `.claude/`) or `AGENTS.md` names. If that is a template with placeholders, take their values from the file that names it. If none is named either, point the user to `/dev-workflow:setup` and stop.
2. Read it, and `starting-work.md` in `.claude/workflow/` or `.github/dev-workflow/`, or else next to it. `finishing-work.md` is in the same place. In an older copy, everything is in the first file. Do its check that the base branch is up to date, and update the interview skills as it says.
3. Check `gh stack --help`. If the extension is missing, ask whether to install it with `gh extension install github/gh-stack`. If the user doesn't want it, still base each pull request on the one below, and say that they have to be merged one by one from the bottom.
4. If the repo has several remotes, pass `--remote <name>` to the `gh stack` commands that have it, or they may stop to ask.

## 2. Read the issues and form the stack

Enter plan mode now, unless you are in it already.

1. **Collect the issues.** With numbers, take exactly those. Without, take every open issue. Leave out issues that already have a branch or an open pull request, and name them. If none are left, say so and stop.
2. **Read** them all with their comments, then the code they touch, each file once.
3. **Group:** issues that touch the same files or types, or need the same background, go into one pull request, even if it gets big. Unrelated issues get their own. A `breaking` change may share a pull request only with issues it belongs to.
4. **Order** the pull requests into one stack, and don't ask about the order: what others depend on goes to the bottom, then urgent fixes, and pull requests that share context go next to each other.
5. **Note which are independent:** neither needs code from the other, and they hardly touch the same files.

If everything fits in one pull request, it is an ordinary one. Skip what is said about stacks below.

## 3. Interview once, plan once

Interview the user as the workflow says, but over all issues together, until no decision is open. Being in the backlog settles nothing about an issue. Start with decisions that affect several issues. The user can drop issues here.

Then write one plan and ask for approval once:

- the stack from bottom to top: title, branch, issues, what it depends on, and which ones are independent
- a section per pull request, with the decisions, steps, acceptance criteria per issue and how to test it. Each has one step for its checks, at the end
- how you understood a term with several meanings, if there is one

Name each branch as the repo's workflow says for a group.

After the approval, always ask one question if there is more than one pull request, even if they all depend on each other: build in **serial** (recommended: one worktree, no conflicts between agents) or in **parallel** (faster, but more worktrees, and rebasing at the end). Say which pull requests could run at the same time, which ones overlap or have to wait for another, and what that would cost, such as conflicts to resolve. Only a single pull request needs no question. Ask nothing else from here on, unless only the user can decide it.

## 4. Build

Start one agent per pull request. If an agent can inherit this conversation, as with the type `fork` in Claude Code, use that: it reuses the context that is already read and cached. Otherwise start a fresh one and give it the full plan. Either way, tell it:

- the path of its worktree, its branch and the branch below it, and to change nothing outside that worktree
- its issues, its section of the plan, and that the other sections belong to other agents
- to read `finishing-work.md` before its first commit, and the code rules that fit its files. If the rules are ignored by git, they aren't in the worktree, so give it their full path in the main checkout
- to write all the code first and run the checks once, when its pull request is finished
- that no assistant is named as an author, in git or on GitHub
- whether it opens the pull request (serial) or stops after its last commit (parallel)
- to report what differs from the plan, what the agents above it should know, and what it didn't finish

### Serial

1. Create one worktree for the whole stack, on the lowest branch, from `origin/<base>`. Without the worktree part, use the main checkout.
2. Start the agent for the lowest pull request and wait until it is done. It pushes its branch and opens its pull request as step 5 says.
3. Check that the worktree is clean and the work is committed. Then create the next branch there with `git switch -c <branch>`, on top of the one below, and start the next agent. Pass on what the earlier ones reported.

When all are done, record the stack in that worktree:

```sh
gh stack init --base <base> <lowest branch> ... <top branch>
```

### Parallel

1. Give each branch that can be written without the code of another its own worktree from `origin/<base>`, even if they touch the same files, and start those agents at the same time. If the repo has no worktree part, use worktrees anyway: two agents can't share a checkout.
2. A branch that can't be written without the code of another starts only when that one is done, on top of it and in the same worktree. If it needs two, build it after step 3, on top of the stack so far.
3. Agents commit, but don't push or open pull requests. Builds and tests still take turns if the repo's rules say so.
4. When all are done and every worktree is clean, build the stack in one of them. The branches exist already, so `init` adopts them:

   ```sh
   git config rerere.enabled true
   gh stack init --base <base> <lowest branch> ... <top branch>
   gh stack rebase
   ```

   On a conflict, resolve it in the worktree that the message names so that both changes keep working, stage the files and run `gh stack rebase --continue`.
5. Run the checks again on the top branch, because it now holds everything together. Fix a failure on the branch it belongs to, then run `gh stack rebase --upstack` from there.
6. Push with `gh stack push` and open the pull requests from bottom to top, as step 5 says.

### A pull request that can't be finished

Leave it out of the stack, together with everything that depends on it, and finish the others. If only one issue is stuck, drop just that issue. If branches above already contain its commits, move them with `git rebase --onto <branch below> <stuck branch> <branch above>`. Comment on the open issues with what you found, and tell the user at the end.

## 5. Open and link the pull requests

Open each one with its own title and body, as `finishing-work.md` says, with a plan review for its section and a `Closes #N` line for each finished issue:

```sh
gh pr create --base <branch below> --head <branch> --title "<title>" --body-file <file>
```

Don't use `gh stack submit --auto`: it makes up the titles and opens drafts. When all are open and there is more than one, link them, from bottom to top:

```sh
gh stack link --base <base> <lowest PR> ... <top PR>
```

If linking fails, for example because the repo doesn't have stacked pull requests, leave the pull requests as they are. Tell the user the reason and that they have to merge one by one from the bottom, and rebase what is left after each merge.

Finish with the list of pull requests from bottom to top, with their issues, and what was left out. Say that merging is the user's step, on GitHub or with `gh stack merge`: merging one also merges everything below it, so merging the top one lands the whole stack.

## Afterwards

- **Review comments:** switch to the branch that owns the code, even if it is low in the stack, and fix it there in a new commit. Then run `gh stack rebase --upstack` and `gh stack push`.
- **The base branch moved, or part of the stack was merged:** `gh stack sync`. If it stops at a conflict, resolve it with `gh stack rebase`, then `gh stack push`.
- **Everything is merged:** check that the issues are closed, and remove the worktrees as the workflow says.
