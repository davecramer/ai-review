#!/usr/bin/env bash
set -euo pipefail

ROLE="$1"          # "reviewer" or "fixer"
JOB_FILE="$2"      # e.g., queue/needs-review/pgjdbc-pr123.json

BUS_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REPO_URL="$(jq -r '.repo' "$JOB_FILE")"
BRANCH="$(jq -r '.branch' "$JOB_FILE")"
PR="$(jq -r '.pr' "$JOB_FILE")"

REPO_NAME="$(basename "$REPO_URL" .git)"
BASE_DIR="$HOME/work/repos/$REPO_NAME"
WT_DIR="/tmp/ai-wt-${ROLE}-${REPO_NAME}-pr${PR}"

mkdir -p "$HOME/work/repos"
if [ ! -d "$BASE_DIR" ]; then
  git clone --bare "$REPO_URL" "$BASE_DIR"
fi

git -C "$BASE_DIR" fetch origin "$BRANCH"
git -C "$BASE_DIR" worktree add --detach "$WT_DIR" "origin/$BRANCH"

cleanup() {
  git -C "$BASE_DIR" worktree remove --force "$WT_DIR" || true
  rm -rf "$WT_DIR"
}
trap cleanup EXIT

cd "$WT_DIR"
echo "[$ROLE] Isolated worktree ready at: $WT_DIR (bus: $BUS_DIR)"
# Invoke your CLI agent here in a fresh session using $JOB_FILE and $WT_DIR
