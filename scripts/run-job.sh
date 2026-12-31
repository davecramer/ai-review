#!/usr/bin/env bash
set -euo pipefail

ROLE="$1"          # "reviewer" or "fixer"
JOB_FILE="$2"      # e.g., queue/needs-review/pgjdbc-pr123.json

BUS_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REPO_URL="$(jq -r '.repo' "$JOB_FILE")"
BRANCH="$(jq -r '.branch // empty' "$JOB_FILE")"
PR="$(jq -r '.pr' "$JOB_FILE")"

REPO_NAME="$(basename "$REPO_URL" .git)"
BASE_DIR="$HOME/work/repos/$REPO_NAME"
WT_DIR="/tmp/ai-wt-${ROLE}-${REPO_NAME}-pr${PR}"
LOCAL_REF="refs/ai-review/${ROLE}-pr-${PR}"

mkdir -p "$HOME/work/repos"
if [ ! -d "$BASE_DIR" ]; then
  git clone --bare "$REPO_URL" "$BASE_DIR"
fi

# Fetch into a per-job ref with '+' so bare repos work without origin/*
# tracking refs, force-pushed PRs update, and concurrent jobs do not
# share FETCH_HEAD.
if [ -n "$BRANCH" ]; then
  REMOTE_REF="$BRANCH"
else
  REMOTE_REF="refs/pull/${PR}/head"
fi

git -C "$BASE_DIR" fetch origin "+${REMOTE_REF}:${LOCAL_REF}"
git -C "$BASE_DIR" worktree add --detach "$WT_DIR" "$LOCAL_REF"

cleanup() {
  git -C "$BASE_DIR" worktree remove --force "$WT_DIR" || true
  rm -rf "$WT_DIR"
}
trap cleanup EXIT

cd "$WT_DIR"
echo "[$ROLE] Isolated worktree ready at: $WT_DIR (bus: $BUS_DIR)"
# Invoke your CLI agent here in a fresh session using $JOB_FILE and $WT_DIR
