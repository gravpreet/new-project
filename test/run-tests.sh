#!/bin/bash
# Self-test: builds throwaway projects in a temp folder and checks every guard.
# Touches nothing outside the temp folder (it uses a temporary HOME too).
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" PROJECTS_DIR="$tmp/projects"
mkdir -p "$HOME" "$PROJECTS_DIR"
git config --global user.name "Real Name Example"
git config --global user.email "real.person@school.example"
git config --global init.defaultBranch master

me=12345678+example-user@users.noreply.github.com
unset NEW_PROJECT_EMAIL NEW_PROJECT_OWNER NEW_PROJECT_IDENTITY NEW_PROJECT_PATTERNS
identity="$HOME/.config/new-project/identity"

n=0
failed=0
t() {
  n=$((n + 1))
  if "$@" >/dev/null 2>&1; then echo "ok   $n $desc"; else
    echo "FAIL $n $desc"
    failed=$((failed + 1))
  fi
}
not() { ! "$@"; }

setup() { printf '%s\n' "$1" | "$here/new-project" --setup; }
says() { # says <text> <command...>: the command fails and prints the text
  local want="$1" out
  shift
  out="$("$@" 2>&1 </dev/null)" && return 1
  case "$out" in *"$want"*) ;; *) return 1 ;; esac
}
desc="stops with a clear message when no identity is set"
t says "new-project --setup" "$here/new-project" demo
desc="makes nothing when no identity is set"
t not test -e "$PROJECTS_DIR/demo"
desc="check-secrets stops when no identity is set"
t says "new-project --setup" "$here/bin/check-secrets" "$here"
desc="--setup refuses a personal email"
t not setup real.person@school.example
desc="--setup saves nothing when it refuses"
t not test -e "$identity"
desc="refuses a personal email from the environment"
t says "not a GitHub no-reply email" env NEW_PROJECT_EMAIL=real.person@school.example "$here/new-project" demo
desc="--setup saves a no-reply email"
t setup "$me"
desc="the saved email is the one given"
t test "$(cat "$identity")" = "$me"
desc="no identity is built in"
t not grep -rqE '(OWNER|EMAIL)="?[$][{][A-Z_]+:-[^}$]' "$here/new-project" "$here/bin" "$here/template"

desc="creates a project"
t "$here/new-project" demo -d 'A demo & a | test'
p="$PROJECTS_DIR/demo"
desc="has all starter files"
t test -f "$p/README.md" -a -f "$p/LICENSE" -a -f "$p/.gitignore" -a -f "$p/.env.example"
desc="has GitHub checks and Dependabot"
t test -f "$p/.github/workflows/checks.yml" -a -f "$p/.github/scripts/install-tools.sh" -a -f "$p/.github/dependabot.yml"
desc="new project passes its own linters"
t bash "$p/.github/scripts/lint.sh"
desc="this repo runs the same checks it hands out"
t diff -r "$here/template/github" "$here/.github" -x tests.yml -x dependabot.yml
for f in markdownlint-cli2.yaml yamllint.yaml shellcheckrc; do
  desc="template $f matches this repo's"
  t cmp "$here/template/$f" "$here/.$f"
done
desc="branch is main"
t test "$(git -C "$p" branch --show-current)" = main
desc="description filled literally"
t grep -qF 'A demo & a | test' "$p/README.md"
desc="no placeholders left"
t not grep -rq '__[A-Z]*__' "$p/README.md" "$p/LICENSE" "$p/.git/hooks/pre-commit"
desc="LICENSE has your username"
t grep -q "Copyright (c) $(date +%Y) example-user" "$p/LICENSE"
desc="repo identity set"
t test "$(git -C "$p" config user.email)" = "$me"
desc="first commit uses no-reply"
t test "$(git -C "$p" log -1 --format=%ae)" = "$me"
desc="hooks executable"
t test -x "$p/.git/hooks/pre-commit" -a -x "$p/.git/hooks/pre-push"
desc="check-secrets passes clean repo"
t "$here/bin/check-secrets" "$p"
desc="refuses existing folder"
t not "$here/new-project" demo
desc="refuses bad name"
t not "$here/new-project" "Bad Name"

cd "$p" || exit 1
echo "real=1" >.env
desc=".env is ignored"
t git check-ignore -q .env
echo 'key.pem' >key.pem
desc="*.pem is ignored"
t git check-ignore -q key.pem
printf 'aws_access_key_id = AKIAZ3MSJV4WWNKWW5FG\naws_secret_access_key = Hx1Nh0uIKk1Lq3wZkAy3MZDCkaXFh1K8VgvNq5xT\n' >creds.txt # gitleaks:allow (fake test key)
git add creds.txt
desc="pre-commit blocks a secret"
t not git commit -qm "add creds"
git rm -q --cached creds.txt
rm creds.txt

git config user.email real.person@school.example
echo hi >a.txt
git add a.txt
desc="pre-commit blocks wrong email"
t not git commit -qm "a"
git config user.email "$me"
git -c core.hooksPath=/dev/null -c user.email=real.person@school.example commit -qm "sneaky"
desc="check-secrets flags wrong identity in history"
t not "$here/bin/check-secrets" .
git reset -q --hard HEAD~1

git init -q --bare "$tmp/remote.git"
git remote add origin "$tmp/remote.git"
desc="pre-push allows clean history"
t git push -q origin main
git -c core.hooksPath=/dev/null -c user.email=real.person@school.example commit -q --allow-empty -m "sneaky"
desc="pre-push blocks wrong identity"
t not git push -q origin HEAD:refs/heads/sneaky
git reset -q --hard HEAD~1
git commit -q --allow-empty -m "next"
desc="pre-push blocks a direct push to main"
t not git push -q origin main
desc="pre-push blocks deleting main"
t not git push -q origin :main
desc="pre-push allows a branch"
t git push -q origin HEAD:refs/heads/my-change
GIT_COMMITTER_EMAIL=noreply@github.com git commit -q --allow-empty -m "merged on github.com"
desc="pre-push allows a branch containing website merges"
t git push -q origin HEAD:refs/heads/after-merge
desc="check-secrets allows website merges"
t "$here/bin/check-secrets" .
git reset -q --hard HEAD~1
desc="ALLOW_MAIN_PUSH=1 overrides"
t env ALLOW_MAIN_PUSH=1 git push -q origin main
git reset -q --hard HEAD~1

echo "contact: real.person@school.example" >notes.md
git add notes.md
git commit -qm notes
desc="check-secrets flags global email in files"
t not "$here/bin/check-secrets" .
git reset -q --hard HEAD~1

mkdir -p "$HOME/.config/new-project"
echo "123 Secret Lane" >"$HOME/.config/new-project/personal-patterns"
echo "lives at 123 secret lane" >addr.md
git add addr.md
git commit -qm addr
desc="check-secrets flags personal-patterns"
t not "$here/bin/check-secrets" .
git reset -q --hard HEAD~1

old="$PROJECTS_DIR/oldthing"
mkdir -p "$old"
echo "# Mine" >"$old/README.md"
desc="--adopt retrofits a folder"
t "$here/new-project" --adopt "$old"
desc="--adopt keeps existing README"
t test "$(cat "$old/README.md")" = "# Mine"
desc="--adopt adds LICENSE + hooks"
t test -f "$old/LICENSE" -a -x "$old/.git/hooks/pre-commit"
desc="--adopt again is safe"
t "$here/new-project" --adopt "$old"

desc="NEW_PROJECT_EMAIL overrides the saved one"
t env NEW_PROJECT_EMAIL=87654321+someone-else@users.noreply.github.com "$here/new-project" other
desc="and that repo uses it"
t test "$(git -C "$PROJECTS_DIR/other" log -1 --format='%an %ae')" = "someone-else 87654321+someone-else@users.noreply.github.com"
git config --global user.name example-user
git config --global user.email "$me"
desc="check-secrets accepts a global identity that is already the public one"
t "$here/bin/check-secrets" "$p"

ln -s "$here/bin/check-secrets" "$tmp/cs"
desc="check-secrets works through a symlink"
t "$tmp/cs" "$p"
ln -s "$here/new-project" "$tmp/np"
desc="works through a symlink"
t "$tmp/np" linked

echo
echo "$((n - failed))/$n passed"
[ "$failed" -eq 0 ]
