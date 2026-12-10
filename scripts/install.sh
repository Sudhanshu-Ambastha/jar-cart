#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-${VERSION:-}}"

OS="$(uname -s)"
ARCH="$(uname -m)"

case "$ARCH" in
    x86_64|amd64)   TARGET_ARCH="x86_64" ;;
    aarch64|arm64)  TARGET_ARCH="aarch64" ;;
    *)              TARGET_ARCH="x86_64" ;;
esac

case "$OS" in
    Linux)  PLATFORM="linux"; EXTENSION="tar.gz" ;;
    Darwin) PLATFORM="macos"; EXTENSION="tar.gz" ;;
    *)
        if echo "$OS" | grep -qE "MINGW|MSYS|CYGWIN"; then
            PLATFORM="windows"; EXTENSION="zip"
        else
            echo "❌ Unsupported OS: $OS" >&2
            exit 1
        fi
        ;;
esac

if [ -z "$VERSION" ]; then
    echo "🔍 Fetching latest version tag..."
    VERSION=$(curl -fsSL -H "Accept: application/vnd.github+json" "https://api.github.com/repos/Sudhanshu-Ambastha/jar-cart/releases/latest" | grep '"tag_name":' | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/')
    if [ -z "$VERSION" ] || [ "$VERSION" = "null" ]; then
        echo "❌ Failed to resolve latest version." >&2
        exit 1
    fi
fi

FILE_NAME="jar-cart-${TARGET_ARCH}-${PLATFORM}.${EXTENSION}"
URL="https://github.com/Sudhanshu-Ambastha/jar-cart/releases/download/${VERSION}/${FILE_NAME}"
CHECKSUM_URL="${URL}.sha256"

TMP_DIR="/tmp/jar-cart-install-$$"
UNPACK_DIR="$TMP_DIR/unpack"
INSTALL_DIR="$HOME/.jar-cart/bin"
mkdir -p "$UNPACK_DIR" "$INSTALL_DIR"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "⚡ Downloading $FILE_NAME ($VERSION)..."
if ! curl -fsSL "$URL" -o "$TMP_DIR/$FILE_NAME"; then
    echo "❌ Failed to download binary. Check your internet connection." >&2
    exit 1
fi

if ! curl -fsSL "$CHECKSUM_URL" -o "$TMP_DIR/checksum.sha256"; then
    echo "❌ Failed to download checksum. Check your internet connection." >&2
    exit 1
fi

echo "🛡️ Verifying integrity..."
EXPECTED_HASH=$(tr -d '[:space:]' < "$TMP_DIR/checksum.sha256" | tr '[:upper:]' '[:lower:]')

if command -v sha256sum >/dev/null 2>&1; then
    ACTUAL_HASH=$(sha256sum "$TMP_DIR/$FILE_NAME" | awk '{print tolower($1)}')
elif command -v shasum >/dev/null 2>&1; then
    ACTUAL_HASH=$(shasum -a 256 "$TMP_DIR/$FILE_NAME" | awk '{print tolower($1)}')
else
    echo "❌ Error: No checksum tool (sha256sum/shasum) found. Installation aborted for security." >&2
    exit 1
fi

if [ "$ACTUAL_HASH" != "$EXPECTED_HASH" ]; then
    echo "❌ Hash mismatch! Expected $EXPECTED_HASH, got $ACTUAL_HASH." >&2
    exit 1
fi

echo "📦 Unpacking into $INSTALL_DIR..."
if [ "$EXTENSION" = "tar.gz" ]; then
    tar -xzf "$TMP_DIR/$FILE_NAME" -C "$UNPACK_DIR"
else
    unzip -qo "$TMP_DIR/$FILE_NAME" -d "$UNPACK_DIR"
fi

if [ "$PLATFORM" = "windows" ]; then
    BIN_FILE="jar-cart.exe"
    ALIAS_FILE="jcr.exe"
    LEGACY_ALIAS_FILE="jc.exe"
else
    BIN_FILE="jar-cart"
    ALIAS_FILE="jcr"
    LEGACY_ALIAS_FILE="jc"
fi

FOUND_BIN=""
for candidate in \
    "$UNPACK_DIR"/*/bin/"$BIN_FILE" \
    "$UNPACK_DIR/bin/$BIN_FILE" \
    "$UNPACK_DIR/$BIN_FILE"
do
    if [ -f "$candidate" ]; then
        FOUND_BIN="$candidate"
        break
    fi
done

if [ -z "$FOUND_BIN" ]; then
    FOUND_BIN=$(find "$UNPACK_DIR" -type f -name "$BIN_FILE" | head -n 1 || true)
fi

if [ -z "$FOUND_BIN" ] || [ ! -f "$FOUND_BIN" ]; then
    echo "❌ Could not find $BIN_FILE inside extracted archive." >&2
    exit 1
fi

LEGACY_ALIAS_PATH="$INSTALL_DIR/$LEGACY_ALIAS_FILE"
EXISTING_BIN_PATH="$INSTALL_DIR/$BIN_FILE"

if [ -e "$LEGACY_ALIAS_PATH" ] || [ -L "$LEGACY_ALIAS_PATH" ]; then
    IS_OUR_LEGACY=0

    if [ -L "$LEGACY_ALIAS_PATH" ]; then
        LINK_TARGET=$(readlink "$LEGACY_ALIAS_PATH" 2>/dev/null || true)
        if echo "$LINK_TARGET" | grep -q "jar-cart"; then
            IS_OUR_LEGACY=1
        fi
    fi

    if [ "$IS_OUR_LEGACY" -eq 0 ] && [ -f "$LEGACY_ALIAS_PATH" ] && [ -f "$EXISTING_BIN_PATH" ]; then
        if command -v sha256sum >/dev/null 2>&1; then
            H1=$(sha256sum "$LEGACY_ALIAS_PATH" | awk '{print tolower($1)}')
            H2=$(sha256sum "$EXISTING_BIN_PATH" | awk '{print tolower($1)}')
        elif command -v shasum >/dev/null 2>&1; then
            H1=$(shasum -a 256 "$LEGACY_ALIAS_PATH" | awk '{print tolower($1)}')
            H2=$(shasum -a 256 "$EXISTING_BIN_PATH" | awk '{print tolower($1)}')
        else
            H1=""; H2=""
        fi
        if [ -n "$H1" ] && [ "$H1" = "$H2" ]; then
            IS_OUR_LEGACY=1
        fi
    fi

    if [ "$IS_OUR_LEGACY" -eq 0 ] && [ -x "$LEGACY_ALIAS_PATH" ]; then
        if "$LEGACY_ALIAS_PATH" --version 2>/dev/null | grep -qi "jar-cart"; then
            IS_OUR_LEGACY=1
        fi
    fi

    if [ "$IS_OUR_LEGACY" -eq 1 ]; then
        rm -f "$LEGACY_ALIAS_PATH"
    fi
fi

cp -f "$FOUND_BIN" "$INSTALL_DIR/$BIN_FILE"

if [ "$PLATFORM" = "windows" ]; then
    cp -f "$INSTALL_DIR/$BIN_FILE" "$INSTALL_DIR/$ALIAS_FILE"
else
    chmod +x "$INSTALL_DIR/$BIN_FILE"
    ln -sf "$INSTALL_DIR/$BIN_FILE" "$INSTALL_DIR/$ALIAS_FILE"
fi

echo "---"
echo "✨ jar-cart $VERSION successfully installed!"
echo "👉 Add this to your shell config (~/.bashrc or ~/.zshrc):"
echo '    export PATH="$HOME/.jar-cart/bin:$PATH"'
echo "👉 Then run: source ~/.bashrc (or your config file)"
echo "🚀 You can now use both 'jar-cart' and the short 'jcr' alias!"