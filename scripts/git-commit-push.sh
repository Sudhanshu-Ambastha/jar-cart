#!/usr/bin/env bash
set -euo pipefail

TARGET_DIR="${1:?Usage: $0 <target_dir> <commit_msg> <files...>}"
COMMIT_MSG="${2:?Usage: $0 <target_dir> <commit_msg> <files...>}"
shift 2
FILES_TO_ADD=("$@")

if [ "${#FILES_TO_ADD[@]}" -eq 0 ]; then
  echo "Error: No files specified to stage." >&2
  exit 1
fi

cd "$TARGET_DIR"

git config user.name "github-actions[bot]"
git config user.email "github-actions[bot]@users.noreply.github.com"

git add "${FILES_TO_ADD[@]}"

if git diff --staged --quiet; then
  echo "No changes to commit"
  exit 0
fi

git commit -m "$COMMIT_MSG"
git push origin HEAD:main