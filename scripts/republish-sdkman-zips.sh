#!/usr/bin/env bash
set -euo pipefail

REPO="${REPO:-Sudhanshu-Ambastha/jar-cart}"
VERSIONS="${VERSIONS:-0.6.1 0.6.2 0.6.3}"

if [[ -z "${GH_TOKEN:-}" ]]; then
  echo "Error: GH_TOKEN environment variable is required." >&2
  exit 1
fi

if ! command -v zip >/dev/null 2>&1; then
  echo "Error: 'zip' is required (install via 'sudo apt-get install -y zip')." >&2
  exit 1
fi

TARGETS=(
  "linux-x64"
  "linux-arm64"
  "macos-x64"
  "macos-arm64"
)

for ver in $VERSIONS; do
  tag="v${ver}"
  echo "==============================="
  echo "Processing release ${tag}"
  echo "==============================="

  out_root="/tmp/republish_${ver}"
  rm -rf "$out_root"
  mkdir -p "$out_root"

  for target in "${TARGETS[@]}"; do
    tgz_name="jarcart-${ver}-${target}.tar.gz"
    zip_name="jarcart-${ver}-${target}.zip"
    tgz_path="${out_root}/${tgz_name}"
    zip_path="${out_root}/${zip_name}"
    extract_dir="${out_root}/extract_${target}"

    mkdir -p "$extract_dir"

    echo "Downloading ${tgz_name} from ${tag}..."
    gh release download "$tag" --repo "$REPO" --pattern "$tgz_name" --dir "$out_root"

    tar -xzf "$tgz_path" -C "$extract_dir"

    # Locate binary under jarcart-<ver>/bin/jar-cart (or top-level fallback if nested)
    bin_path="${extract_dir}/jarcart-${ver}/bin/jar-cart"
    if [[ ! -f "$bin_path" ]]; then
      found_bin="$(find "$extract_dir" -maxdepth 4 -type f -name "jar-cart" | head -n1 || true)"
      if [[ -z "$found_bin" ]]; then
        echo "Error: Could not find jar-cart binary inside ${tgz_name}" >&2
        find "$extract_dir" -maxdepth 4 >&2
        exit 1
      fi
      stage_bin_dir="${extract_dir}/jarcart-${ver}/bin"
      mkdir -p "$stage_bin_dir"
      cp "$found_bin" "${stage_bin_dir}/jar-cart"
      bin_path="${stage_bin_dir}/jar-cart"
    fi

    chmod 0755 "$bin_path"

    (
      cd "$extract_dir"
      zip -rq "$zip_path" "jarcart-${ver}"
    )

    unzip -Z "$zip_path"
    sha256sum "$zip_path" | awk '{print $1}' > "${zip_path}.sha256"

    echo "Uploading ${zip_name} & ${zip_name}.sha256 to ${tag}..."
    gh release upload "$tag" "$zip_path" "${zip_path}.sha256" --repo "$REPO" --clobber

    echo "Removing old ${tgz_name} assets from ${tag}..."
    gh release delete-asset "$tag" "$tgz_name" --repo "$REPO" --yes || true
    gh release delete-asset "$tag" "${tgz_name}.sha256" --repo "$REPO" --yes || true
  done

  rm -rf "$out_root"
done