#!/usr/bin/env bash
# Fails unless the commit being built reached main through a merged pull request.
# Runs in GitHub Actions; needs GH_TOKEN with contents:read and pull-requests:read.
set -euo pipefail

for _ in 1 2 3 4 5; do
  pr="$(gh api "repos/$GITHUB_REPOSITORY/commits/$GITHUB_SHA/pulls" \
    --jq '[.[] | select(.merged_at != null and .base.ref == "main") | .number][0] // empty')"
  if [ -n "$pr" ]; then
    echo "Commit $GITHUB_SHA came from merged pull request $pr."
    exit 0
  fi
  sleep 5 # GitHub can take a moment to link a fresh merge to its pull request
done

echo "::error::Commit $GITHUB_SHA was pushed to main without a merged pull request. Check who pushed it and what changed."
exit 1
