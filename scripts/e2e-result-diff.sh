#!/usr/bin/env bash
set -euo pipefail

: "${BASE_SHA:?}" "${GITHUB_REPOSITORY:?}" "${GITHUB_SERVER_URL:?}"
current=$1
skip() {
    echo "Comparison unavailable. $1"
    exit 0
}

pr=$(gh api "repos/${GITHUB_REPOSITORY}/commits/${BASE_SHA}/pulls" | jq -er --arg sha "${BASE_SHA}" '
    map(select(.merged_at and .merge_commit_sha == $sha))
    | select(length == 1) | first | [.number, .head.sha] | @tsv') ||
    skip "No unique merged PR was found for the base commit."
read -r number head_sha <<< "${pr}"

run=$(gh pr checks "${number}" --repo "${GITHUB_REPOSITORY}" --json name,link | jq -er '
    map(select(.name == "Run E2E Tests") | .link | capture("/actions/runs/(?<id>[0-9]+)/job/").id)
    | unique | select(length == 1) | first') ||
    skip "No unique E2E check was found for the merged PR."
gh api "repos/${GITHUB_REPOSITORY}/actions/runs/${run}" | jq -e --arg sha "${head_sha}" '
    .head_sha == $sha and .event == "pull_request" and .status == "completed"
    and .path == ".github/workflows/e2e.yml"' >/dev/null ||
    skip "The E2E run does not match the merged PR head."

dir=$(mktemp -d)
trap 'rm -rf "${dir}"' EXIT
gh run download "${run}" --repo "${GITHUB_REPOSITORY}" --name e2e-test-results --dir "${dir}" ||
    skip "The baseline artifact is missing, expired, or inaccessible."
base="${dir}/${current}"
jq -es '
    map([.summary.agent.model, .summary.judge.model])
    | .[0] == .[1] and all(.[0][]; type == "string" and length > 0)' "${base}" "${current}" >/dev/null ||
    skip "The reports are unreadable or their model identities do not match."
diff=$(e2e-tests/bin/mcpchecker result diff --base "${base}" --current "${current}" --output markdown) ||
    skip "mcpchecker could not compare the reports."
echo "[Baseline E2E run for PR #${number}](${GITHUB_SERVER_URL}/${GITHUB_REPOSITORY}/actions/runs/${run})"
echo
echo "${diff}"
