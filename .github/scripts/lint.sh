#!/usr/bin/env bash
# Lints every tracked file. CI runs this, and so can you: bash .github/scripts/lint.sh
# Needs: brew install shellcheck shfmt actionlint yamllint zizmor markdownlint-cli2
# To fix shell formatting: shfmt -i 2 -ci -w <file>
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 2

fail=0
check() { # check <label> <command...>
  local label="$1"
  shift
  if "$@"; then
    printf 'ok    %s\n' "$label"
  else
    printf 'FAIL  %s\n' "$label"
    fail=1
  fi
}

# Tracked files by type. Shell scripts are found by extension or by their #! line.
shell=() json=()
while IFS= read -r -d '' f; do
  [ -f "$f" ] || continue
  case "$f" in
    *.sh) shell+=("$f") ;;
    *.json) json+=("$f") ;;
    *)
      first=""
      IFS= read -r first 2>/dev/null <"$f" || true
      case "$first" in
        '#!'*[/\ ]bash* | '#!'*[/\ ]sh | '#!'*[/\ ]sh\ *) shell+=("$f") ;;
      esac
      ;;
  esac
done < <(git ls-files -z)

if [ "${#shell[@]}" -gt 0 ]; then
  check "shellcheck (${#shell[@]} files)" shellcheck "${shell[@]}"
  check "shfmt (${#shell[@]} files)" shfmt -i 2 -ci -d "${shell[@]}"
fi

for f in ${json[@]+"${json[@]}"}; do
  check "JSON $f" python3 -m json.tool "$f" /dev/null
done

check "yamllint" yamllint --strict .
check "actionlint" actionlint
check "zizmor (workflow security)" zizmor --offline --quiet .
check "markdownlint" markdownlint-cli2

# Anything specific to this repo goes in .github/scripts/lint-extra.sh.
if [ -f .github/scripts/lint-extra.sh ]; then
  check "repo-specific checks" bash .github/scripts/lint-extra.sh
fi

exit "$fail"
