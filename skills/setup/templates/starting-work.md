# Starting work

From an issue to a branch that is ready to work on. This is part of the workflow in `git-workflow.md`, whose guardrails always apply. What comes after the work is in `finishing-work.md`.

## Issues

GitHub Issues are the backlog for both planned work and bugs.

- Every change starts with an issue. When the user asks for a change or signs off a plan and there is no issue for it yet, create one without asking. Create it **before** the branch. Problems you find while working on something else get an issue too; see "Findings along the way" in `git-workflow.md`.
<!-- IF shared -->
- Use the templates in `.github/ISSUE_TEMPLATE/`:
<!-- END shared -->
<!-- IF ignored -->
- Write every issue with these sections:
<!-- END ignored -->
  - **Feature:** goal, acceptance criteria, notes.
  - **Bug:** steps to reproduce, expected, actual.
<!-- IF branch-types -->
- Use one type label per issue, matching the branch type:

  | Branch type | Label |
  |---|---|
  | `feature` | `enhancement` |
  | `fix` | `bug` |
  | `chore` | `chore` |
  | `docs` | `documentation` |

<!-- END branch-types -->
<!-- IF own-branch-names -->
- Use one type label per issue:

  | Kind of change | Label |
  |---|---|
  | New behavior or content | `enhancement` |
  | Bug fix | `bug` |
  | Tooling, settings, generated files, dependencies | `chore` |
  | Documentation only | `documentation` |

<!-- END own-branch-names -->
<!-- IF extra-labels -->
  Project labels, added on top of the type label: {{extra-labels}}
<!-- END extra-labels -->
<!-- IF glossary -->
- Use the terms from `{{glossary}}` in issue titles.
<!-- END glossary -->

```sh
gh issue create --title "{{feature-title}}" --label enhancement --body-file <file>
```

### Cut issues to size

Every issue starts with a fresh context, so two issues on the same code make you read it twice. Cut new issues so that each one uses its context well:

- **Group** findings that touch the same files or types, or need the same background, in one issue. Label it `enhancement` if any part is a feature.
- **Keep unrelated work apart,** even if each part is small.
- **Split** what doesn't fit in one session or in one pull request that can be reviewed in one go. More than about seven acceptance criteria is a warning sign, not a limit.
- **Link the issues it depends on** in the body (`Depends on #N.`), so the order is clear.

With several findings at once, such as after an audit, plan all the groups before you file the first issue. Then file them without asking and show the user the list.

A new finding can also go into an open issue it belongs to; see "Findings along the way" in `git-workflow.md`. Add it to the body, with its own acceptance criterion, and keep the rest of the text. An issue that is being done as part of a group counts as having a branch, even though the branch carries another number.

A group counts as one topic, whether it is one issue or several that the user agreed to do together. It gets one branch, and its pull request stays on that topic.

This is about new issues. For issues that already exist, the next section applies.

### Group issues that share context

Every issue handled by itself reads its code and background from scratch. Issues that touch the same context cost fewer tokens each when they are done together, in one pull request. So when the user asks you to work on an issue ("work on issue 12") or on the backlog ("let's work on the issues"), look for such issues first, before you plan:

1. **List all open issues** with `gh issue list --state open --limit 200 --json number,title,labels`. Open the body only where the title suggests a match, and don't read code for this: finding a group must cost less than it saves. Leave out issues that already have a branch or an open pull request.
2. **Look for groups:** issues that change the same files or types, or need the same background. The same label or a similar title isn't enough. Keep a group small enough for one session and for a pull request that can be reviewed in one go. Features and fixes can share a group, but urgent and breaking issues stay separate.
3. **Ask** with the interactive question tool, and never group without a yes. Name the issues and the context they share, and say so if a fix would have to wait for a feature in the same pull request.
   - **One issue named:** look only for others that fit it, and offer to do it alone too.
   - **Several issues named** ("work on 12 and 14"): don't search for more. If they share context, ask whether to do them in one pull request or separately. If they don't, say so. If more than one pull request comes out of it, go on with "Serial or parallel" below.
   - **The backlog:** show all groups and the issues left over in one overview, suggest which to start with, and let the user pick one or more. Start only those. If they pick several, go on with "Serial or parallel" below.

   If nothing fits together, don't ask about grouping; say so in one line and carry on.

A request for a new change that has no issue yet starts without this search. For several changes at once, the next section applies too.

If the user starts `/dev-workflow:issues`, that command replaces this search: it plans all open issues at once and builds them as a stack of pull requests. Where it says something else about grouping, planning, worktrees or the base of a pull request, follow it.

A group is then handled like one issue: one branch, one pull request, and one interview and plan with a section for each issue. Being in a group settles nothing about an issue, so ask about every decision it leaves open. The issues themselves stay as they are: don't merge, rewrite or refile them.

- **An issue turns out much bigger than planned, or is blocked:** drop it from the group without asking and finish the others. Leave it open with a comment on what you found, and explain it in the plan review.
- **The pull request is open:** if the user picked from the backlog and everything they picked is done, name the next group and wait. If it needs other context, suggest a fresh session for it, because that is cheaper.

### Serial or parallel

When the user wants several issues, groups or changes done and that takes more than one pull request, always ask whether to work on them in serial or in parallel, with the interactive question tool and before you plan the first one. Ask even if they depend on each other, and even if another rule says never to work in parallel, such as the user's own `CLAUDE.md`. The answer decides for this work.

Say in the question which ones overlap or depend on each other and what parallel would cost, such as conflicts to resolve later. Recommend serial if they do.

- **Serial:** take one from the plan to the open pull request, then go on with the next.
- **Parallel:** give each one its own worktree and its own agent, even if this repo doesn't use worktrees otherwise. Finish all interviews and plans before you start the first agent, because an agent can't ask the user. One that can't be written without the code of another has to wait until that one is merged; `/dev-workflow:issues` can stack them instead.

### Plan before you start

Issues are often too vague to build from. When you are told to work on an existing issue ("address issue 12"), go into plan mode and interview the user until there is a plan, without being asked to and even if the issue looks simple. Do this for each issue when its turn comes, or once for a group; see "Group issues that share context" above.

Skip the interview only in these cases, no matter who filed the issue. It still gets a plan to approve.

- **The user says so.**
- **The user already decided every design question in this conversation.** Before you skip it, list each decision and where the user made it. If one is missing, ask. An audit, a list of findings, approved titles or grouping, or a request to work through several issues doesn't count as a decision.
- **The issue is purely mechanical,** such as fixing a typo, so there is nothing to decide. Keep the plan short.

Do the check in "Before you start" in `git-workflow.md` first, because plan mode allows no changes. Then:

1. **Update the skills.** The interview uses the plugin `mattpocock-skills`. If it is installed, run this before plan mode too:

   ```sh
   claude plugin marketplace update claude-plugins-official
   claude plugin update mattpocock-skills@claude-plugins-official
   ```

   A new version only loads after `/reload-plugins` or a restart. Tell the user about it, and carry on with the version that is loaded. Carry on too if the update fails.
2. **Enter plan mode** with the `EnterPlanMode` tool, unless you are in it already. Stay in it until the plan is approved.
3. **Read** the issue, its comments and the code it touches.
4. **Interview the user** with the skills `grilling` and `domain-modeling`. Start both: together they are `grill-with-docs`, which only the user can start. If they are missing, do the same without them: ask in rounds, recommend an answer to each question, look up facts yourself, and go on until no decision is open. Mention once that `claude plugin install mattpocock-skills@claude-plugins-official` adds them.

   Always ask with the interactive `AskUserQuestion` tool and never in plain chat text, even if a skill describes another format. Put the recommended answer first. If a round has more questions than fit in one prompt, ask several prompts in a row.
5. **Write the plan** from the answers: the decisions, the steps, the acceptance criteria, how to test it, and any glossary entries and decision records to write. Put all checks in one step at the end. If the request or the issue has a term with several meanings, add a line on how you understood it. If you skip the interview, go straight from step 3 to this one.
6. **Ask for approval** with the `ExitPlanMode` tool. The approval also confirms the result of the interview, so don't ask for that separately.
7. **Implement it** as soon as it is approved. It is now a signed-off plan: carry it out up to the open PR without asking again. Don't post the plan on the issue.

Glossary entries and decision records can't be written in plan mode. Collect them in the plan, and write them on the issue's branch after the approval, never on `{{base}}`.
<!-- IF worktrees -->
The main session does the planning before it starts an agent, because the agent can't ask the user. It gives the agent the full approved plan, because the agent can't see it otherwise.
<!-- END worktrees -->

<!-- IF copilot -->
#### In GitHub Copilot

The same steps apply, with these differences:

- **Update the skills** (step 1) with Copilot's own commands, if the plugin is installed there:

  ```sh
  copilot plugin marketplace update mattpocock
  copilot plugin update mattpocock-skills@mattpocock
  ```

  To install it: `copilot plugin marketplace add mattpocock/skills`, then `copilot plugin install mattpocock-skills@mattpocock`.
- **Plan mode** (steps 2 and 6): if you can't switch to it yourself, tell the user once that `/plan`, or the plan mode in the Copilot app, turns it on. Carry on with the interview either way, but change no files until the user has approved the plan.
- **Every question,** in the interview (step 4) and elsewhere: ask with the interactive question tool, `ask_user` in Copilot CLI. Ask in plain chat text only if there is no such tool.
- **The cloud agent** on GitHub doesn't interview anyone; see "Copilot cloud agent" below.

<!-- END copilot -->
## Branches

<!-- IF branch-types -->
Name new branches `<type>/<issue>-<kebab-case-summary>`:

- `{{feature-branch}}`: new behavior or content
- `{{fix-branch}}`: a bug fix
- `chore/<n>-...`: tooling, settings, generated files, dependencies
- `docs/<n>-...`: documentation only
<!-- END branch-types -->
<!-- IF own-branch-names -->
Name new branches the way this repo does it: {{branch-scheme}}. For example:

- `{{feature-branch}}`: new behavior or content
- `{{fix-branch}}`: a bug fix
<!-- END own-branch-names -->

Branch from `{{base}}` once it is up to date; see "Before you start" in `git-workflow.md`. One branch per issue, or per group the user agreed to; see "Group issues that share context" above.

<!-- IF branch-types -->
A group's branch carries the number of its main issue: the one the user named, or the biggest if they named several or none. Its type is `feature` if any issue in the group is one.
<!-- END branch-types -->
<!-- IF own-branch-names -->
A group's branch is named after its main issue: the one the user named, or the biggest if they named several or none.
<!-- END own-branch-names -->

<!-- IF worktrees -->
### Worktrees

Work on every issue, or group of issues, in its own git worktree on a new branch. The main checkout stays on `{{base}}`, so it is always clean to branch from, and several issues can be in progress at once.

<!-- IF branch-types -->
- Worktrees live next to the main checkout, in `{{repo-dir}}.wt/`, named after the branch without its type:
<!-- END branch-types -->
<!-- IF own-branch-names -->
- Worktrees live next to the main checkout, in `{{repo-dir}}.wt/`, named after the branch, with `-` instead of `/`:
<!-- END own-branch-names -->

  ```sh
  git fetch
  git worktree add --no-track -b {{fix-branch}} ../{{repo-dir}}.wt/{{fix-dir}} origin/{{base}}
  ```

- **Always deploy a new agent to a new worktree,** one agent per worktree, even when only one issue is in progress. Only the agents of a stack from `/dev-workflow:issues` share one, one after another. The main session creates the issue, the branch and the worktree, then starts the agent and stays in the main checkout to coordinate. An agent that was deployed to a worktree does the work itself and doesn't deploy another one.
- Tell the agent the path of its worktree, the issue number, or all of them for a group, and the decisions already made, because it starts without the conversation. Tell it to read `.claude/workflow/finishing-work.md` before its first commit, and not this file. Tell it to write all the code first and to check once at the end. It must not edit anything outside its worktree: two agents in one checkout overwrite each other's files and commit each other's changes.
<!-- IF ignored -->
- **The rules aren't in a worktree,** because they aren't in git. Give the agent the full path of `.claude/` in the main checkout. Tell it to read `rules/git-workflow.md` and the code rules in `rules/` that fit its files there before it starts, and `workflow/finishing-work.md` before its first commit. It must not copy them into its worktree.
<!-- END ignored -->
<!-- IF worktree-setup -->
- **A fresh worktree only has what is in git.** {{worktree-setup}}
<!-- END worktree-setup -->
<!-- IF code-rules -->
- **Code rules don't load by themselves in a worktree.** The rules in {{code-rules}} only load for files inside the folder the session was started in. Tell the agent to read the ones that fit its files, in its own worktree, before it writes code.
<!-- END code-rules -->
<!-- IF heavy-builds -->
- **Run one build at a time,** across all worktrees. {{heavy-builds}} That includes agents: they can write code at the same time, but their builds and tests take turns.
<!-- END heavy-builds -->
<!-- IF copilot -->
- **If your session already runs in its own worktree,** as in the Copilot app, work there instead of creating another one. Only create the issue's branch in it: `git switch --no-track -c {{fix-branch}} origin/{{base}}`.
<!-- END copilot -->
- Remove the worktree once its pull request is merged: `git worktree remove ../{{repo-dir}}.wt/{{fix-dir}}`. If git refuses because of uncommitted work, look at that work instead of using `--force`.

<!-- END worktrees -->

<!-- IF copilot -->
## Copilot cloud agent

If you are Copilot working on GitHub instead of on the user's computer, these points replace the rules above and in the other two workflow files:

- **Branch:** stay on the `copilot/...` branch you were given. Don't create or rename a branch, and don't create a worktree. Skip the check in "Before you start" in `git-workflow.md`: your branch already comes from GitHub.
- **No grouping:** work only on the issue you were given.
- **No interview and no approval:** nobody is there to answer. Where the issue is unclear or leaves a decision open, pick the most sensible option and build it. List every such decision under **Assumptions** in the PR body, with the reason, so the user can object in the review.
<!-- IF tags -->
- **Always write `Closes #N`.** Your branch name doesn't say what kind of change it is, so the version comes from the label of that issue: `enhancement` is a feature, everything else a patch.
<!-- END tags -->
- **Findings:** if you can't create an issue, list the finding in the PR body.

<!-- END copilot -->
