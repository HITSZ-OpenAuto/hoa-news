#!/usr/bin/env bash
# Verifies gh search issues returns real issues (not PRs) under the caller's GH_TOKEN.
# Intended for GitHub Actions with the same permissions as .github/workflows/daily.yml.
set -euo pipefail

ORG="${1:-HITSZ-OpenAuto}"
LIMIT="${2:-150}"

mapfile -t URLS < <(
  gh search issues is:public is:issue \
    --include-prs=false \
    --state open \
    --owner "${ORG}" \
    --limit "${LIMIT}" \
    --json url \
    --jq '.[].url'
)

pull_urls=()
issue_urls=()
for u in "${URLS[@]}"; do
  if [[ "${u}" == */pull/* ]]; then
    pull_urls+=("${u}")
  elif [[ "${u}" == */issues/* ]]; then
    issue_urls+=("${u}")
  fi
done

echo "gh search issues: total=${#URLS[@]} issue_urls=${#issue_urls[@]} pull_urls=${#pull_urls[@]}"

if ((${#pull_urls[@]} > 0)); then
  echo "::error::Issue search returned pull request URLs (expected only /issues/):"
  printf '  %s\n' "${pull_urls[@]}"
  exit 1
fi

if ((${#issue_urls[@]} < 5)); then
  echo "::error::Expected at least 5 open issues for org ${ORG} in public repos; got ${#issue_urls[@]}"
  exit 1
fi

if ! gh search issues is:issue repo:"${ORG}/ECON3001" --state open --limit 1 --json url --jq '.[0].url' | grep -q '/issues/'; then
  echo "::error::ECON3001 open issue #1 not found in search (regression check)"
  exit 1
fi

echo "Issue search verification passed."