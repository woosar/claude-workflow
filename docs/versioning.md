# Versioning

Every pull request merged into `master` gets a version tag `vMAJOR.MINOR.PATCH` and a GitHub Release. There is no merge without a new version: every pull request is at least a PATCH. Nobody tags by hand, and Claude never does: `.github/workflows/tag-on-merge.yml` does it when a pull request is merged.

## How the bump is chosen

The workflow reads the merged pull request's branch type and its labels:

| Pull request | Bump | Example |
|---|---|---|
| Has the `breaking` label | MAJOR (MINOR while on 0.x, see below) | `v1.4.2` → `v2.0.0` |
| Branch `feature/...` | MINOR | `v1.4.2` → `v1.5.0` |
| Branch `fix/...`, `chore/...`, `docs/...`, or no type prefix | PATCH | `v1.4.2` → `v1.4.3` |

- The tag message is the PR title and its link, and the Release notes are the PR body, so the pull request template does double duty as the changelog.
- A stack of pull requests that is merged at once gets one version for each of them, from bottom to top.
- Before tagging, the workflow writes the version into `.claude-plugin/plugin.json` and commits that to `master` as `Release vX.Y.Z`. The tag goes on that commit. Never change these versions by hand or on a branch.
  In a stack that is merged at once, these commits come after all of its merged pull requests, from bottom to top. So the tag of a lower one already contains the code of the ones above it.
- The bump logic lives in `.github/scripts/next-version.sh`, which you can run locally:

  ```sh
  bash .github/scripts/next-version.sh v0.3.1 feature/12-python-rules not-breaking   # v0.4.0
  ```

The branch type says what kind of change it is. That is why the type in the branch name matters (see `skills/setup/templates/starting-work.md`): a feature on a `fix/` branch ships as a patch.

## What each bump means

Versions describe the plugin **as the people who install it and the repos they set up see it**, not the code. A huge refactor that behaves the same is a patch, and a one-line change that breaks something they rely on is breaking.

### MAJOR: breaking (`breaking` label)

After the update, someone has to do something, or their setup stops working the way it did.

- Renaming the plugin, the marketplace or a skill, because install commands and slash commands stop working.
- Removing a part of the workflow, or a set of code rules.
- A template change that forces repos that are already set up to change how they work.

If a migration or a fallback keeps the old state or usage working, it isn't breaking. That is usually the better choice.

### MINOR: feature (`feature/` branch)

The plugin can do something new, and everything that worked before still works.

- A new optional part, a new set of code rules or a new question during setup.
- A template improvement that repos can adopt by running the update, but don't have to.

### PATCH: everything else (`fix/`, `chore/`, `docs/`)

The same product, just more correct or polished: bug fixes, performance work, refactors, tooling, dependencies and documentation.

When a pull request does several things, the biggest bump wins: a feature that also breaks something gets the `breaking` label.

## 0.x: before the first stable release

The project stays on major version 0 until its first stable release. While MAJOR is 0:

- `breaking` bumps MINOR instead of MAJOR, so a project that still changes a lot doesn't reach `v40.0.0`.
- Still add the `breaking` label when it applies: it's recorded on the pull request, and it starts to count after `v1.0.0`.

Going to `v1.0.0` is a deliberate step that the user takes by pushing that tag once. Neither the workflow nor Claude does it.

## Where the version shows up

`claude plugin list` shows the installed version. It comes from `version` in `.claude-plugin/plugin.json`, and users get an update only when that version changes. So every merge reaches them, including documentation-only ones.
