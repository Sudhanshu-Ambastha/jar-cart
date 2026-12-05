#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 5 ]; then
  echo "Usage: $0 <os> <binary_name> <alias_name> <sdkman_platform> <sdkman_ext>" >&2
  exit 1
fi

OS="$1"
BINARY_NAME="$2"
ALIAS_NAME="$3"
SDKMAN_PLATFORM="$4"
SDKMAN_EXT="$5"

VER="${GITHUB_REF_NAME#v}"
SDKMAN_ASSET="jarcart-${VER}-${SDKMAN_PLATFORM}.${SDKMAN_EXT}"
STAGE="sdkman-stage/jarcart-${VER}/bin"

rm -rf sdkman-stage
mkdir -p "${STAGE}"

cp "${BINARY_NAME}" "${STAGE}/${BINARY_NAME}"
cp "${BINARY_NAME}" "${STAGE}/${ALIAS_NAME}"

if [ "${OS}" != "windows" ]; then
  chmod 0755 "${STAGE}/${BINARY_NAME}" "${STAGE}/${ALIAS_NAME}"
fi

if [ "${SDKMAN_EXT}" = "tar.gz" ]; then
  tar -czf "${SDKMAN_ASSET}" -C sdkman-stage "jarcart-${VER}"
else
  rm -f "${SDKMAN_ASSET}"
  if command -v zip >/dev/null 2>&1; then
    (cd sdkman-stage && zip -qr "../${SDKMAN_ASSET}" "jarcart-${VER}")
  elif command -v powershell.exe >/dev/null 2>&1; then
    powershell.exe -NoProfile -Command "Compress-Archive -Path 'sdkman-stage/jarcart-${VER}' -DestinationPath '${SDKMAN_ASSET}' -Force"
  elif command -v python3 >/dev/null 2>&1; then
    python3 -c "import shutil; shutil.make_archive('jarcart-${VER}-${SDKMAN_PLATFORM}', 'zip', 'sdkman-stage', 'jarcart-${VER}')"
  else
    echo "Error: No zip utility found (zip, powershell.exe, or python3)" >&2
    exit 1
  fi
fi

rm -rf sdkman-stage

if [ -n "${GITHUB_ENV:-}" ]; then
  echo "SDKMAN_ASSET=${SDKMAN_ASSET}" >> "${GITHUB_ENV}"
fi

echo "Packaged ${SDKMAN_ASSET}"