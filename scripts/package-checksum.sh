#!/usr/bin/env bash
set -euo pipefail

ASSET_NAME="${1:?Usage: $0 <asset_name> <os_type>}"
OS_TYPE="${2:?Usage: $0 <asset_name> <os_type>}"

if [ ! -f "$ASSET_NAME" ]; then
  echo "Error: Asset file '${ASSET_NAME}' not found." >&2
  exit 1
fi

if [ "$OS_TYPE" == "windows" ]; then
  certutil -hashfile "$ASSET_NAME" SHA256 | grep -v "SHA256" | grep -v "CertUtil" | tr -d '\r\n ' > "${ASSET_NAME}.sha256"
else
  shasum -a 256 "$ASSET_NAME" | awk '{print $1}' > "${ASSET_NAME}.sha256"
fi