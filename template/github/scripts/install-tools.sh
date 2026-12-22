#!/usr/bin/env bash
# Installs the named check tools on a GitHub Actions Linux x64 runner, at pinned versions.
# Release binaries are verified against the SHA-256 below before anything runs.
# yamllint, zizmor and markdownlint-cli2 are pinned by version only: their own dependencies are
# resolved at install time. They run in the lint job, which has read access and no secrets.
# On a Mac, use: brew install gitleaks shellcheck shfmt actionlint yamllint zizmor markdownlint-cli2
# To upgrade: change the version, then the checksum (shown on the tool's GitHub release page).
set -euo pipefail

bin="${RUNNER_TEMP:?run this in GitHub Actions}/tools"
mkdir -p "$bin"
echo "$bin" >>"$GITHUB_PATH"

fetch() { # fetch <url> <sha256> <output file>
  curl -fsSL --retry 3 -o "$3" "$1"
  echo "$2  $3" | sha256sum --check --quiet
}

for tool in "$@"; do
  work="$(mktemp -d)"
  case "$tool" in
    gitleaks)
      v=8.30.1
      fetch "https://github.com/gitleaks/gitleaks/releases/download/v$v/gitleaks_${v}_linux_x64.tar.gz" \
        551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb "$work/t.tgz"
      tar -xzf "$work/t.tgz" -C "$bin" gitleaks
      ;;
    actionlint)
      v=1.7.12
      fetch "https://github.com/rhysd/actionlint/releases/download/v$v/actionlint_${v}_linux_amd64.tar.gz" \
        8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8 "$work/t.tgz"
      tar -xzf "$work/t.tgz" -C "$bin" actionlint
      ;;
    shellcheck)
      v=0.12.0
      fetch "https://github.com/koalaman/shellcheck/releases/download/v$v/shellcheck-v$v.linux.x86_64.tar.gz" \
        11b3672390576d2dc9d7172d52d51a90f917100b07e0f840a1a96bcc6bc9294e "$work/t.tgz"
      tar -xzf "$work/t.tgz" -C "$bin" --strip-components=1 "shellcheck-v$v/shellcheck"
      ;;
    shfmt)
      v=3.15.0
      fetch "https://github.com/mvdan/sh/releases/download/v$v/shfmt_v${v}_linux_amd64" \
        f2492d84c0608cccadabf7b1f94f0b669352f17c5d19ecac5f1418b6835f5e41 "$bin/shfmt"
      chmod +x "$bin/shfmt"
      ;;
    yamllint) pipx install yamllint==1.38.0 ;;
    zizmor) pipx install zizmor==1.33.1 ;;
    markdownlint-cli2) npm install --global --ignore-scripts markdownlint-cli2@0.25.0 ;;
    *)
      echo "install-tools: unknown tool $tool" >&2
      exit 2
      ;;
  esac
  rm -rf "$work"
done
