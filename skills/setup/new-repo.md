# Creating the GitHub repo

Read this only when the project has no GitHub repo yet. Create it as described here, then carry on with step 2 in [SKILL.md](SKILL.md). Nothing here depends on whether the workflow will be shared or ignored.

Creating the repo has its own approval and doesn't wait for the setup plan. Until the user has given it, change nothing: no `git init`, no commit, no repo.

## Look at what would be uploaded

- **State:** whether there is a git repo, whether it has commits, the branches and tags, and uncommitted files. If the folder is only a part of a bigger git repo, ask which of the two is the project.
- **Secrets:** keys, tokens, passwords, `.env` files, certificates and private data, in the files **and in every commit** of what would be pushed. A file that was deleted later is still in the history. Use `gitleaks` if it is installed, otherwise search the files and `git log -p`. Name the place, but never repeat the secret in chat.
- **Files that don't belong there:** dependencies, build output, editor folders, and big files. GitHub refuses files over 100 MB, also when they are only in the history.
- **`.gitignore`:** propose one that fits the project if it is missing, or the lines it lacks.
- **Email address:** the one in `git config user.email` and in the existing commits. On a public repo, everyone can read it.

If there is a secret, stop until it is dealt with. Uncommitted files can be ignored. A secret in the history has to be removed from it, which rewrites commits, so explain that and let the user decide. Never push it, not even to a private repo.

## Ask

Start with one prompt for the name, the visibility, the description and, if needed, the owner. Ask the rest in the next one.

- **Name:** the user types it. Say in the question that they can type any name in the free-text field. The prompt needs options, so offer the name of the folder and one variation of it as shortcuts, and recommend neither. GitHub allows letters, digits, `-`, `_` and `.`, so if something else is in it, ask again.
- **Visibility:** recommend private.
  - **Private:** only the user and people they invite can see it. Depending on the GitHub plan, branch protection is missing and Actions minutes are limited.
  - **Public:** everyone can read all files, the whole history, the issues and the pull requests, and making it private later doesn't take back what was copied. Mention the email address you found here. Also mention it if there is no license, because then nobody is allowed to reuse the code.
  - **Internal:** everyone in the company can see it. Offer it only for an organization that belongs to an enterprise.
- **Owner:** only if `gh api user/orgs --jq '.[].login'` lists organizations. Otherwise it is the user's own account.
- **Description:** propose one sentence, or none. The user can type their own. It is as visible as the repo.
- **Base branch:** keep the branch that the repo has, and never rename it. Ask only if there are several candidates, or no commits yet. Recommend `main` then.
- **Other branches and tags:** if there are any, ask which of them to push too. Recommend the `v*` tags, because the version tags count on from them.

Check the name with `gh repo view <owner>/<name>`. If it finds a repo, don't push to it. Ask whether that is this project, which then only needs the remote, or whether the user wants another name. Only "Could not resolve to a Repository" means that the name is free.

## Show it and wait

Show owner and name, visibility, description, and what is pushed: the branch, the number of commits, and any other branches and tags. If there has to be a first commit, list its files. Then ask for approval in a prompt that repeats the name, the visibility and what is pushed, with the options to create it, to change something or to cancel. Go on only after a clear yes. A changed answer needs a new one.

## Create it

1. **Only without commits:** run `git init -b <base>` if there is no git repo, add the agreed `.gitignore`, and commit the files you listed. This commit goes straight to the base branch, because there is nothing to branch from yet. Say that it is the only one that ever does. If `user.name` or `user.email` is missing, ask for it. For a public repo, recommend the `noreply` address from GitHub's email settings.

   If there are commits already, leave uncommitted files alone. A missing `.gitignore` then comes later, through a pull request.
2. Create the repo and push the base branch first, because GitHub makes the first branch the default one:

   ```sh
   gh repo create <owner>/<name> --private --description "<description>" --source=. --remote=origin
   git push -u origin <base>
   ```

   Use `--public` or `--internal` if the user chose that. Don't add `--push`: it pushes whatever branch is checked out.
3. Push the other branches and tags the user chose, each by its name.
4. Check the result:

   ```sh
   gh repo view <owner>/<name> --json url,visibility,defaultBranchRef,hasIssuesEnabled
   ```

5. **Go on with the setup.** Creating the repo isn't the end of it. Give the user the link in one line and continue with step 2 in [SKILL.md](SKILL.md) right away, in the same turn and without asking whether to continue.

If the push fails, the empty repo stays. Say so, fix the cause and push again. Never delete it, and never get around a push that GitHub blocked because of a secret.
