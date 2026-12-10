#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 4 ]; then
  echo "Usage: $0 <os> <binary_name> <sdkman_platform> <sdkman_ext>" >&2
  exit 1
fi

OS="$1"
BINARY_NAME="$2"
SDKMAN_PLATFORM="$3"
SDKMAN_EXT="$4"

RAW_REF="${GITHUB_REF_NAME:-}"
VER="${RAW_REF#v}"
if [ -z "${VER}" ]; then
  echo "Error: GITHUB_REF_NAME is not set." >&2
  exit 1
fi

SDKMAN_ASSET="jarcart-${VER}-${SDKMAN_PLATFORM}.${SDKMAN_EXT}"
STAGE="sdkman-stage/jarcart-${VER}/bin"

rm -rf sdkman-stage
mkdir -p "${STAGE}"

cp "${BINARY_NAME}" "${STAGE}/${BINARY_NAME}"

if [ "${OS}" = "windows" ]; then
  cp -f "${STAGE}/${BINARY_NAME}" "${STAGE}/jcr.exe"
else
  chmod 0755 "${STAGE}/${BINARY_NAME}"
  ln -sf "${BINARY_NAME}" "${STAGE}/jcr"
fi

if [ "${SDKMAN_EXT}" = "tar.gz" ]; then
  tar -czf "${SDKMAN_ASSET}" -C sdkman-stage "jarcart-${VER}"
else
  rm -f "${SDKMAN_ASSET}"
  if command -v zip >/dev/null 2>&1; then
    (cd sdkman-stage && zip -qr "../${SDKMAN_ASSET}" "jarcart-${VER}")
  elif command -v python3 >/dev/null 2>&1 || command -v python >/dev/null 2>&1; then
    PY_BIN=$(command -v python3 || command -v python)
    "${PY_BIN}" -c "
import os, zipfile
with zipfile.ZipFile('${SDKMAN_ASSET}', 'w', zipfile.ZIP_DEFLATED) as zf:
    for root, _, files in os.walk('sdkman-stage'):
        for f in files:
            full = os.path.join(root, f)
            arc = os.path.relpath(full, 'sdkman-stage').replace('\\\\', '/')
            zf.write(full, arc)
"
  elif command -v 7z >/dev/null 2>&1; then
    (cd sdkman-stage && 7z a -tzip "../${SDKMAN_ASSET}" "jarcart-${VER}" >/dev/null)
  else
    echo "Error: No forward-slash zip utility found (zip, python3, or 7z)" >&2
    exit 1
  fi
fi

rm -rf sdkman-stage

if [ -n "${GITHUB_ENV:-}" ]; then
  echo "SDKMAN_ASSET=${SDKMAN_ASSET}" >> "${GITHUB_ENV}"
fi

echo "Packaged ${SDKMAN_ASSET}"