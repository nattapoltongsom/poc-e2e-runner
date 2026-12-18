#!/usr/bin/env bash
set -euo pipefail

# Trigger a workflow_dispatch on another repo, find the exact run by correlation_id,
# watch it until completion, and return its URL in $GITHUB_OUTPUT.
#
# Required env:
#   GH_TOKEN       - Fine-grained PAT (or GitHub App token) with Actions:write & Contents:read
#   REPO_OWNER     - GitHub username or org (e.g. ${{ github.repository_owner }})
#   TARGET_REPO    - Target repo name (e.g. poc-e2e-api-test)
#   TARGET_BRANCH  - Branch or tag to run workflow on
#   TARGET_ENV     - Environment input (e.g. e2e, pd2)
#   CORRELATION_ID - Unique ID embedded in target run-name

WORKFLOW_FILE="${WORKFLOW_FILE:-deploy.yml}"
FULL_REPO="${REPO_OWNER}/${TARGET_REPO}"

echo "▶ Dispatching ${WORKFLOW_FILE} on ${FULL_REPO} (ref=${TARGET_BRANCH}, env=${TARGET_ENV}, id=${CORRELATION_ID})"

gh workflow run "${WORKFLOW_FILE}" \
  --repo "${FULL_REPO}" \
  --ref "${TARGET_BRANCH}" \
  -f "environment=${TARGET_ENV}" \
  -f "correlation_id=${CORRELATION_ID}"

echo "⏳ Waiting for GitHub Actions to register the triggered run..."

RUN_ID=""
RUN_URL=""

for attempt in $(seq 1 30); do
  RESULT=$(gh run list \
    --repo "${FULL_REPO}" \
    --workflow "${WORKFLOW_FILE}" \
    --event workflow_dispatch \
    --limit 15 \
    --json databaseId,displayTitle,url \
    --jq ".[] | select(.displayTitle | contains(\"(${CORRELATION_ID})\")) | \"\(.databaseId)|\(.url)\"" \
    | head -n 1 || true)

  if [[ -n "${RESULT}" ]]; then
    RUN_ID="${RESULT%%|*}"
    RUN_URL="${RESULT#*|}"
    break
  fi

  echo "  ... attempt ${attempt}/30 (not listed yet, retrying in 2s)"
  sleep 2
done

if [[ -z "${RUN_ID}" ]]; then
  echo "❌ Could not find triggered workflow run with correlation_id=${CORRELATION_ID} in ${FULL_REPO}"
  exit 1
fi

echo "🔗 Found Run #${RUN_ID}: ${RUN_URL}"
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  echo "run_id=${RUN_ID}" >> "${GITHUB_OUTPUT}"
  echo "run_url=${RUN_URL}" >> "${GITHUB_OUTPUT}"
fi

echo "👀 Watching Run #${RUN_ID} until completion..."
gh run watch "${RUN_ID}" --repo "${FULL_REPO}" --exit-status

echo "✅ ${FULL_REPO} (${TARGET_BRANCH}) deployed to [${TARGET_ENV}] successfully!"
