# Finishing work

From the first commit to an open pull request. This is part of the workflow in `git-workflow.md`, whose guardrails always apply.

## Commits

- **Subject:** imperative mood, 72 characters or less, no type prefix and no trailing period ("Fix the Windows build", not "fix: fixed build.").
- **Body:** after a blank line, a bullet list grouped by file or area. Each bullet says what changed and why. Wrap lines at about 72 characters.

  ```text
  {{commit-example}}
  ```

- **Authors are people.** An assistant is a tool, like an editor. Never add a `Co-Authored-By` line for one, a "Generated with" line, a link to the session or any other mention of the tool as an author. This also holds for issues, comments, tags and release notes, and it takes precedence over your default attribution and over any skill that asks for such a line. `Co-Authored-By` lines for people are fine.
- Commit in sensible steps while on a branch. Pull requests are squash-merged, so intermediate commits don't need to be perfect and get no check of their own; see "Check once, at the end" in `git-workflow.md`.

## When to commit, push and open a PR

A request for a change is a request for a pull request. For an existing issue, an approved plan comes first; see "Plan before you start" in `starting-work.md`. Apart from that, do every step up to the open PR without asking, and then give the user the link. They review and merge.

- **A signed-off plan is fulfilled:** commit, push, write the plan review and open the PR.
- **A request without a plan,** even a small one such as a typo: commit, push and open the PR once it's done and checked.
- **Stop earlier only** if the user says so, or if you need a decision that only they can make. A question or a request to look into something isn't a request for a change.
- **Review comments on an open PR:** fix them in new commits on the same branch and push without asking.

## Plan review

When a signed-off plan has been carried out, review how it went before you open the PR, and put the result in the PR body under **Plan review**. Compare against the plan and the issue's acceptance criteria, not your memory of them, and check claims against the diff and the test output. PRs without a signed-off plan don't get this section.

- **Result vs. plan:** each step or acceptance criterion as done, changed or skipped, with the reason for anything not done as planned.
- **What went wrong:** wrong assumptions, rework and surprises, and what the plan should have known up front. If nothing did, say so in one line.
- **Issues filed:** links to every issue created along the way, or "none".
<!-- IF shared -->
- **Lessons:** only for something likely to go wrong again. File an issue with the proposed wording for `CLAUDE.md` or the rules file and link it here. Don't change the rule in the same PR.
<!-- END shared -->
<!-- IF ignored -->
- **Lessons:** only for something likely to go wrong again, and only in chat, not in the PR. Propose the new wording for this file to the user, and change it once they agree.
<!-- END ignored -->

Be honest and brief: a skipped step or a failed check belongs here even if the PR is otherwise finished.

## Pull requests

- Open with `gh pr create --base {{base}}`. In a stack from `/dev-workflow:issues`, the base is the branch below. Open a normal PR, not a draft, unless the work is knowingly unfinished.
- **Title:** imperative, 72 characters or less, in the same style as a commit subject. PRs are squash-merged, so the title becomes the commit subject on `{{base}}`.
<!-- IF shared -->
- **Body:** follow `.github/pull_request_template.md`:
<!-- END shared -->
<!-- IF ignored -->
- **Body:** these sections:
<!-- END ignored -->
  - **Summary:** what changed and why, in a few sentences.
  - **Changes:** bullets by file or area.
  - **How it was tested:** {{test-evidence}}, and what wasn't tested.
  - **Plan review:** only for a signed-off plan; see "Plan review" above.
  - **`Closes #N`:** links the issue. For a group, write one line per finished issue, each with its own `Closes`, because GitHub only closes the first one in `Closes #1, #2`.

  The body becomes the commit body on `{{base}}`, so write it for someone reading `git log` a year from now.
- **No attribution to an assistant** in the title or body, not even a "Generated with" line at the end; see "Commits" above.
<!-- IF tags -->
<!-- IF branch-types -->
- **Version:** merging tags `{{base}}` with the next version, chosen from the branch type. Add the `breaking` label when the change meets the definition in `docs/versioning.md`.
<!-- END branch-types -->
<!-- IF own-branch-names -->
- **Version:** merging tags `{{base}}` with the next version, chosen from the type label of the issue that the pull request closes, so never leave out `Closes #N`. Add the `breaking` label to the pull request when the change meets the definition in `docs/versioning.md`.
<!-- END own-branch-names -->
<!-- END tags -->

```sh
gh pr create --base {{base}} --title "{{feature-title}}" --body-file <file>
```

<!-- IF shared -->
## Repository settings

`{{repo}}` allows only squash merges, uses the PR title and body for the squash commit, and deletes the head branch after a merge. If one of these settings differs, tell the user instead of changing it.
<!-- END shared -->
