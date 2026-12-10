#!/usr/bin/env bash
set -euo pipefail

TAG_REF="${1:?Usage: $0 <tag_ref> <pat_token> [event_type]}"
PAT_TOKEN="${2:?Usage: $0 <tag_ref> <pat_token> [event_type]}"
EVENT_TYPE="${3:-update-jar-cart}"
PROJECT_NAME="jar-cart"

LINUX_SHA_FILE="./dist/linux/jar-cart-x86_64-linux.tar.gz.sha256"
MACOS_SHA_FILE="./dist/macos/jar-cart-x86_64-macos.tar.gz.sha256"

if [[ ! -f "$LINUX_SHA_FILE" || ! -f "$MACOS_SHA_FILE" ]]; then
  echo "Error: Missing checksum files in ./dist/linux/ or ./dist/macos/" >&2
  exit 1
fi

LINUX_SHA256=$(awk '{print $1}' "$LINUX_SHA_FILE")
MACOS_SHA256=$(awk '{print $1}' "$MACOS_SHA_FILE")

echo "Triggering Homebrew tap dispatch (${EVENT_TYPE}) for ${PROJECT_NAME} (${TAG_REF})..."

if command -v jq >/dev/null 2>&1; then
  PAYLOAD=$(jq -nc \
    --arg event_type "$EVENT_TYPE" \
    --arg project_name "$PROJECT_NAME" \
    --arg ref "$TAG_REF" \
    --arg linux_sha256 "$LINUX_SHA256" \
    --arg macos_sha256 "$MACOS_SHA256" \
    '{
      event_type: $event_type,
      client_payload: {
        project_name: $project_name,
        ref: $ref,
        linux_sha256: $linux_sha256,
        macos_sha256: $macos_sha256
      }
    }')
else
  PAYLOAD=$(python3 -c '
import json, sys
print(json.dumps({
    "event_type": sys.argv[1],
    "client_payload": {
        "project_name": sys.argv[2],
        "ref": sys.argv[3],
        "linux_sha256": sys.argv[4],
        "macos_sha256": sys.argv[5],
    },
}))
' "$EVENT_TYPE" "$PROJECT_NAME" "$TAG_REF" "$LINUX_SHA256" "$MACOS_SHA256")
fi

curl -fsSL -X POST \
  -H "Accept: application/vnd.github+json" \
  -H "Authorization: Bearer ${PAT_TOKEN}" \
  -H "X-GitHub-Api-Version: 2022-11-28" \
  -H "Content-Type: application/json" \
  https://api.github.com/repos/Sudhanshu-Ambastha/homebrew-tap/dispatches \
  -d "$PAYLOAD"

echo "Dispatch event '${EVENT_TYPE}' sent successfully!"