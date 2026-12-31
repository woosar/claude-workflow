# Versioning

Every pull request merged into `{{base}}` gets a version tag `vMAJOR.MINOR.PATCH` and a GitHub Release. There is no merge without a new version: every pull request is at least a PATCH. Nobody tags by hand, and Claude never does: `.github/workflows/tag-on-merge.yml` does it when a pull request is merged.

## How the bump is chosen

<!-- IF branch-types -->
The workflow reads the merged pull request's branch type and its labels:
<!-- END branch-types -->
<!-- IF own-branch-names -->
The workflow reads the labels of the merged pull request and of the issue that it closes:
<!-- END own-branch-names -->

| Pull request | Bump | Example |
|---|---|---|
| Has the `breaking` label | MAJOR (MINOR while on 0.x, see below) | `v1.4.2` → `v2.0.0` |
<!-- IF branch-types -->
| Branch `feature/...` | MINOR | `v1.4.2` → `v1.5.0` |
<!-- IF copilot -->
| No type prefix, such as `copilot/...`, and closes an issue with the `enhancement` label | MINOR | `v1.4.2` → `v1.5.0` |
| Any other branch | PATCH | `v1.4.2` → `v1.4.3` |
<!-- END copilot -->
<!-- IF claude-only -->
| Branch `fix/...`, `chore/...`, `docs/...`, or no type prefix | PATCH | `v1.4.2` → `v1.4.3` |
<!-- END claude-only -->
<!-- END branch-types -->
<!-- IF own-branch-names -->
| Closes an issue with the `enhancement` label | MINOR | `v1.4.2` → `v1.5.0` |
| Any other pull request | PATCH | `v1.4.2` → `v1.4.3` |
<!-- END own-branch-names -->

- The tag message is the PR title and its link, and the Release notes are the PR body, so the pull request template does double duty as the changelog.
- A stack of pull requests that is merged at once gets one version for each of them, from bottom to top.
<!-- IF versions-tag-only -->
- The tag goes on the squash commit on `{{base}}`.
<!-- END versions-tag-only -->
<!-- IF versions-stamped -->
- Before tagging, the workflow writes the version into {{manifests}} and commits that to `{{base}}` as `Release vX.Y.Z`. The tag goes on that commit. Never change these versions by hand or on a branch.
  In a stack that is merged at once, these commits come after all of its merged pull requests, from bottom to top. So the tag of a lower one already contains the code of the ones above it.
<!-- END versions-stamped -->
<!-- IF branch-types -->
<!-- IF copilot -->
- The issue's label only counts when the branch has no type. If the workflow can't read it, the pull request is a PATCH.
<!-- END copilot -->
<!-- END branch-types -->
<!-- IF own-branch-names -->
- The branch name never counts, not even if it starts with `feature/`. If the workflow can't read the issue's label, the pull request is a PATCH.
<!-- END own-branch-names -->
- The bump logic lives in `.github/scripts/next-version.sh`, which you can run locally:

  ```sh
<!-- IF branch-types -->
  bash .github/scripts/next-version.sh v0.3.1 {{feature-branch}} not-breaking   # v0.4.0
<!-- END branch-types -->
<!-- IF own-branch-names -->
  bash .github/scripts/next-version.sh v0.3.1 "" not-breaking feature   # v0.4.0
<!-- END own-branch-names -->
  ```

<!-- IF branch-types -->
The branch type says what kind of change it is. That is why the type in the branch name matters (see `.claude/workflow/starting-work.md`): a feature on a `fix/` branch ships as a patch.
<!-- END branch-types -->
<!-- IF own-branch-names -->
The issue's type label says what kind of change it is. That is why the label and `Closes #N` in the pull request matter (see `.claude/workflow/starting-work.md`): a feature whose issue has the label `bug` ships as a patch.
<!-- END own-branch-names -->

## What each bump means

Versions describe {{product}} **as {{audience}} see it**, not the code. A huge refactor that behaves the same is a patch, and a one-line change that breaks something they rely on is breaking.

### MAJOR: breaking (`breaking` label)

{{breaking-definition}}

If a migration or a fallback keeps the old state or usage working, it isn't breaking. That is usually the better choice.

<!-- IF branch-types -->
### MINOR: feature (`feature/` branch)
<!-- END branch-types -->
<!-- IF own-branch-names -->
### MINOR: feature (`enhancement` label on the issue)
<!-- END own-branch-names -->

{{feature-definition}}

<!-- IF branch-types -->
### PATCH: everything else (`fix/`, `chore/`, `docs/`)
<!-- END branch-types -->
<!-- IF own-branch-names -->
### PATCH: everything else
<!-- END own-branch-names -->

The same product, just more correct or polished: bug fixes, performance work, refactors, tooling, dependencies and documentation.

When a pull request does several things, the biggest bump wins: a feature that also breaks something gets the `breaking` label.

<!-- IF pre-1.0 -->
## 0.x: before the first stable release

The project stays on major version 0 until its first stable release. While MAJOR is 0:

- `breaking` bumps MINOR instead of MAJOR, so a project that still changes a lot doesn't reach `v40.0.0`.
- Still add the `breaking` label when it applies: it's recorded on the pull request, and it starts to count after `v1.0.0`.

Going to `v1.0.0` is a deliberate step that the user takes by pushing that tag once. Neither the workflow nor Claude does it.

<!-- END pre-1.0 -->
## Where the version shows up

{{version-location}}
