# new-project

One command to start a side project that can't leak secrets or personal info.

`new-project my-idea` creates `~/Projects/my-idea` as a git repo that already has:

- **The right identity.** Commits use `gravpreet <180466128+gravpreet@users.noreply.github.com>`, set per repo, so your global real name and personal email never land in a commit.
- **A `.gitignore`** that keeps out `.env`, local config, keys and signing files (`*.pem`, `*.p12`, `*.key`, ...), build output and OS junk.
- **A `.env.example`** template. Real values go in `.env`, which is git-ignored.
- **A friend-runnable `README.md`** skeleton: what it does, prerequisites, setup, config, run, uninstall, credits.
- **An MIT `LICENSE`**, copyright gravpreet.
- **A pre-commit hook** that blocks the commit if gitleaks spots a secret or the repo's email isn't the no-reply one.
- **A pre-push hook** that blocks direct pushes to `main` (use a pull request), and blocks any push if an outgoing commit has another identity or the history has a secret.
- **GitHub checks** on every pull request: gitleaks over the full history, shellcheck, shfmt, yamllint, actionlint, zizmor, markdownlint and JSON validation. New projects also get Dependabot, which keeps the pinned actions current. See [docs/repo-security.md](docs/repo-security.md).
- **A first commit.**

It also comes with `check-secrets`, an audit to run before the first push or before making a repo public.

## Prerequisites

macOS or Linux with:

- `git`
- `gitleaks`: `brew install gitleaks`
- `gh` (only for `--github`): `brew install gh`, then `gh auth login`

## Setup

```sh
git clone https://github.com/gravpreet/new-project.git ~/Projects/new-project
ln -s ~/Projects/new-project/new-project /opt/homebrew/bin/new-project
ln -s ~/Projects/new-project/bin/check-secrets /opt/homebrew/bin/check-secrets
```

The links put both commands on your `PATH`. On Intel Macs or Linux, use `/usr/local/bin` instead of `/opt/homebrew/bin`.

Optional, for a deeper personal-info check:

```sh
mkdir -p ~/.config/repo-starter
cp ~/Projects/new-project/personal-patterns.example ~/.config/repo-starter/personal-patterns
# edit it: your address, school, phone, other emails, one per line
```

That file lives outside every repo, so it's never committed.

## Use

```sh
new-project my-idea -d "What it does in one line"            # local repo only
new-project my-idea -d "What it does in one line" --github   # also audit, create a PRIVATE GitHub repo and push
new-project --adopt ~/Projects/some-old-folder               # retrofit an existing folder
check-secrets ~/Projects/my-idea                             # audit any repo
```

To update hooks in a repo you already made, run `--adopt` on it again. To push to `main` in an emergency: `ALLOW_MAIN_PUSH=1 git push`.

`--adopt` sets the identity, installs the hooks, and adds any missing starter files. It never overwrites a file, and it leaves committing to you.

Repos are always created private. Make one public on GitHub when you're happy with it, after `check-secrets` comes back clean. On the free plan, GitHub's own secret scanning only switches on for public repos.

### What `check-secrets` checks

1. gitleaks over the working tree and the full history.
2. Every commit's author and committer email is the no-reply one. GitHub's own `noreply@github.com` is also accepted as committer, because pull requests merged on the website have it.
3. No tracked file or commit message contains your global git name or email, or any line from `~/.config/repo-starter/personal-patterns`.
4. A warning (not a failure) for private IP addresses such as `192.168.x.x` in tracked files.

It exits non-zero if anything fails.

## Configuration

Set these environment variables to use the starter as someone else (a friend forking it, for example):

| Variable | Default |
| --- | --- |
| `REPO_STARTER_OWNER` | `gravpreet` |
| `REPO_STARTER_EMAIL` | `180466128+gravpreet@users.noreply.github.com` |
| `PROJECTS_DIR` | `~/Projects` |
| `REPO_STARTER_PATTERNS` | `~/.config/repo-starter/personal-patterns` |

To find your own no-reply email, go to GitHub, then Settings, then Emails. Also turn on "Keep my email address private" and "Block command line pushes that expose my email" there.

To change what new projects start with, edit the files in `template/`. Placeholders such as `__NAME__`, `__DESCRIPTION__`, `__OWNER__`, `__YEAR__` and `__EMAIL__` are filled in automatically.

## Fixing a wrong identity

If the pre-push hook blocks a push because a commit used the wrong email, and the commits haven't been pushed anywhere yet:

```sh
git config user.email 180466128+gravpreet@users.noreply.github.com
git rebase -r --root --exec 'git commit --amend --no-edit --reset-author'
```

## Tests

```sh
./test/run-tests.sh                 # needs the linters below
bash .github/scripts/lint.sh        # needs: brew install shellcheck shfmt actionlint yamllint zizmor markdownlint-cli2
```

The tests build throwaway repos in a temporary folder with a temporary `HOME`, and check every guard above. They don't touch your real config.

## Uninstall

```sh
rm /opt/homebrew/bin/new-project /opt/homebrew/bin/check-secrets
rm -rf ~/Projects/new-project ~/.config/repo-starter
```

Repos you already made keep their hooks. To remove those, delete `.git/hooks/pre-commit` and `.git/hooks/pre-push` in each repo.

## Credits

- [gitleaks](https://github.com/gitleaks/gitleaks) does the secret scanning.

## License

MIT, see [LICENSE](LICENSE).
