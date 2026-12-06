#!/usr/bin/env bash
set -e

TARGET_DIR="$1"
COMMIT_MSG="$2"
shift 2
FILES_TO_ADD=("$@")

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