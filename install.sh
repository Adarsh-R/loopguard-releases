#!/bin/sh
# LoopGuard 1-line POSIX native binary installer (Linux & macOS 64-bit)
# Usage: curl -fsSL https://raw.githubusercontent.com/Adarsh-R/loopguard-releases/main/install.sh | sh
set -eu

err() {
  printf 'loopguard install.sh: error: %s\n' "$1" >&2
}

RAW_VERSION="${LOOPGUARD_VERSION:-v1.0.1}"
NL='
'
case "$RAW_VERSION" in
  *"$NL"* | *" "* | *"	"* | "")
    err "invalid LOOPGUARD_VERSION format"
    exit 1
    ;;
esac

if ! printf '%s\n' "$RAW_VERSION" | LC_ALL=C grep -Eq '^v?[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z]+(\.[0-9A-Za-z]+)*)?$'; then
  err "invalid LOOPGUARD_VERSION syntax: ${RAW_VERSION}"
  exit 1
fi

CLEAN_VERSION="${RAW_VERSION#v}"
TAG_VERSION="v${CLEAN_VERSION}"

RAW_OS="${LOOPGUARD_OS_OVERRIDE:-$(uname -s)}"
RAW_ARCH="${LOOPGUARD_ARCH_OVERRIDE:-$(uname -m)}"

case "$RAW_OS" in
  Linux | linux)
    NORM_OS="linux"
    ;;
  Darwin | darwin)
    NORM_OS="darwin"
    ;;
  *)
    err "unsupported operating system: ${RAW_OS}"
    exit 1
    ;;
esac

case "$RAW_ARCH" in
  x86_64 | amd64 | AMD64)
    NORM_ARCH="amd64"
    ;;
  aarch64 | arm64 | ARM64)
    NORM_ARCH="arm64"
    ;;
  *)
    err "unsupported 64-bit CPU architecture: ${RAW_ARCH}"
    exit 1
    ;;
esac

TARGET="${NORM_OS}-${NORM_ARCH}"
ARCHIVE_NAME="loopguard-${CLEAN_VERSION}-${TARGET}.tar.gz"

DEFAULT_GH_RELEASES="https://github.com/Adarsh-R/loopguard-releases/releases/download"
RAW_BASE_URL="${LOOPGUARD_RELEASE_BASE_URL:-$DEFAULT_GH_RELEASES}"
BASE_URL="${RAW_BASE_URL%/}"
ALLOW_FILE="${LOOPGUARD_ALLOW_FILE_URL:-0}"

case "$BASE_URL" in
  *"$NL"* | *" "* | *"://"*@"*" | *"?"* | *"#"*)
    err "release base URL contains forbidden credentials, query, or whitespace"
    exit 1
    ;;
  https://?*)
    ;;
  file:///?*)
    if [ "$ALLOW_FILE" != "1" ]; then
      err "release base URL must use https:// (file:// disabled)"
      exit 1
    fi
    ;;
  *)
    err "release base URL must use https://"
    exit 1
    ;;
esac

case "$BASE_URL" in
  */releases/download)
    ASSET_BASE_URL="${BASE_URL}/${TAG_VERSION}"
    ;;
  *)
    ASSET_BASE_URL="${BASE_URL}"
    ;;
esac

INSTALL_DIR="${LOOPGUARD_INSTALL_DIR:-${HOME}/.local/bin}"
if [ -L "$INSTALL_DIR" ]; then
  err "refusing symlinked install directory: ${INSTALL_DIR}"
  exit 1
fi

DEST_BIN="${INSTALL_DIR}/loopguard"
if [ -L "$DEST_BIN" ]; then
  err "refusing symlinked target binary: ${DEST_BIN}"
  exit 1
fi

if [ -f "$DEST_BIN" ]; then
  UPG_RC=0
  "$DEST_BIN" check-upgrade --target-version "$TAG_VERSION" >/dev/null || UPG_RC=$?
  if [ "$UPG_RC" -eq 3 ]; then
    err "solo_v1 1-year updates window expired; existing v1.x binary preserved (still works forever)."
    exit 3
  fi
fi

download_to() {
  src_url="$1"
  dst_file="$2"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$src_url" -o "$dst_file"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO "$dst_file" "$src_url"
  else
    err "curl or wget is required to download LoopGuard"
    exit 1
  fi
}

compute_sha256() {
  target_file="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$target_file" | awk '{print tolower($1)}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$target_file" | awk '{print tolower($1)}'
  elif command -v openssl >/dev/null 2>&1; then
    openssl dgst -sha256 "$target_file" | awk '{print tolower($NF)}'
  else
    err "sha256sum, shasum, or openssl is required for SHA-256 verification"
    exit 1
  fi
}

WORK_DIR="$(mktemp -d 2>/dev/null || mktemp -d -t loopguard_install)"
cleanup() {
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT INT TERM

SUMS_PATH="${WORK_DIR}/SHA256SUMS.txt"
ARCHIVE_PATH="${WORK_DIR}/${ARCHIVE_NAME}"

download_to "${ASSET_BASE_URL}/SHA256SUMS.txt" "$SUMS_PATH"
download_to "${ASSET_BASE_URL}/${ARCHIVE_NAME}" "$ARCHIVE_PATH"

MATCH_COUNT="$(awk -v fn="$ARCHIVE_NAME" '
  NF == 2 {
    name = $2
    sub(/^\*/, "", name)
    if (name == fn) count++
  }
  END { print count + 0 }
' "$SUMS_PATH")"

if [ "$MATCH_COUNT" -ne 1 ]; then
  err "expected exactly 1 SHA256SUMS.txt entry for ${ARCHIVE_NAME}, found ${MATCH_COUNT}"
  exit 1
fi

EXPECTED_HASH="$(awk -v fn="$ARCHIVE_NAME" '
  NF == 2 {
    name = $2
    sub(/^\*/, "", name)
    if (name == fn) print tolower($1)
  }
' "$SUMS_PATH")"

if ! printf '%s\n' "$EXPECTED_HASH" | LC_ALL=C grep -Eq '^[0-9a-f]{64}$'; then
  err "malformed SHA-256 digest in SHA256SUMS.txt"
  exit 1
fi

ACTUAL_HASH="$(compute_sha256 "$ARCHIVE_PATH")"
if [ "$ACTUAL_HASH" != "$EXPECTED_HASH" ]; then
  err "SHA-256 checksum mismatch for ${ARCHIVE_NAME} (expected ${EXPECTED_HASH}, got ${ACTUAL_HASH})"
  exit 1
fi

if ! TAR_LIST="$(tar -tzf "$ARCHIVE_PATH" 2>/dev/null)"; then
  err "corrupt or unreadable tar.gz archive: ${ARCHIVE_NAME}"
  exit 1
fi

FOUND_BIN=0
for entry in $TAR_LIST; do
  case "$entry" in
    /* | *..* | *\\* | *:*)
      err "unsafe path entry inside release archive: ${entry}"
      exit 1
      ;;
    loopguard | ./loopguard)
      FOUND_BIN=1
      ;;
  esac
done

if [ "$FOUND_BIN" -ne 1 ]; then
  err "loopguard executable missing from archive ${ARCHIVE_NAME}"
  exit 1
fi

if tar -tvzf "$ARCHIVE_PATH" 2>/dev/null | LC_ALL=C grep -Eq '^[lhcbdp]'; then
  err "symlink or special file forbidden inside release archive"
  exit 1
fi

UNPACK_DIR="${WORK_DIR}/unpack"
mkdir -p "$UNPACK_DIR"
tar -xzf "$ARCHIVE_PATH" -C "$UNPACK_DIR"

EXTRACTED_BIN="${UNPACK_DIR}/loopguard"
if [ ! -f "$EXTRACTED_BIN" ] || [ -L "$EXTRACTED_BIN" ]; then
  err "extracted loopguard binary missing or symlinked"
  exit 1
fi

mkdir -p "$INSTALL_DIR"
TMP_DEST="${INSTALL_DIR}/.loopguard.tmp.$$"
cp "$EXTRACTED_BIN" "$TMP_DEST"
chmod 0755 "$TMP_DEST"
mv -f "$TMP_DEST" "$DEST_BIN"

printf 'Installed LoopGuard %s (%s) to %s\n' "$TAG_VERSION" "$TARGET" "$DEST_BIN"

case ":${PATH:-}:" in
  *":${INSTALL_DIR}:"*)
    exit 0
    ;;
esac

SHELL_NAME="$(basename "${SHELL:-sh}")"
case "$SHELL_NAME" in
  zsh)
    PROFILE_FILE="${ZDOTDIR:-$HOME}/.zshrc"
    PATH_LINE="export PATH=\"${INSTALL_DIR}:\$PATH\""
    ;;
  bash)
    if [ "$NORM_OS" = "darwin" ]; then
      PROFILE_FILE="${HOME}/.bash_profile"
    else
      PROFILE_FILE="${HOME}/.bashrc"
    fi
    PATH_LINE="export PATH=\"${INSTALL_DIR}:\$PATH\""
    ;;
  fish)
    PROFILE_FILE="${HOME}/.config/fish/conf.d/loopguard.fish"
    PATH_LINE="fish_add_path -g \"${INSTALL_DIR}\""
    ;;
  *)
    PROFILE_FILE="${HOME}/.profile"
    PATH_LINE="export PATH=\"${INSTALL_DIR}:\$PATH\""
    ;;
esac

print_manual_path_hint() {
  printf 'Add %s to your PATH permanently by running:\n' "$INSTALL_DIR"
  printf "  echo '%s' >> \"%s\"\n" "$PATH_LINE" "$PROFILE_FILE"
  printf 'Then open a new terminal (or run: %s)\n' "$PATH_LINE"
}

MODIFY_PATH="ask"
if [ "${LOOPGUARD_NO_MODIFY_PATH:-0}" = "1" ]; then
  MODIFY_PATH="no"
elif [ "${LOOPGUARD_MODIFY_PATH:-0}" = "1" ]; then
  MODIFY_PATH="yes"
fi

case "$INSTALL_DIR" in
  *"$NL"* | *'"'* | *"'"* | *'$'* | *'`'* | *'\'* | *';'*)
    MODIFY_PATH="no"
    ;;
esac

if [ "$MODIFY_PATH" = "ask" ]; then
  MODIFY_PATH="no"
  if [ -t 1 ] && { : </dev/tty; } 2>/dev/null; then
    printf 'Add %s to your PATH in %s? [Y/n] ' "$INSTALL_DIR" "$PROFILE_FILE"
    REPLY=""
    read -r REPLY </dev/tty || REPLY="n"
    case "$REPLY" in
      "" | y | Y | yes | YES | Yes)
        MODIFY_PATH="yes"
        ;;
    esac
  fi
fi

if [ "$MODIFY_PATH" = "yes" ]; then
  if [ -f "$PROFILE_FILE" ] && grep -Fq "# >>> loopguard PATH >>>" "$PROFILE_FILE" 2>/dev/null; then
    printf '%s already configures the LoopGuard PATH; open a new terminal.\n' "$PROFILE_FILE"
  elif mkdir -p "$(dirname "$PROFILE_FILE")" 2>/dev/null \
    && printf '\n# >>> loopguard PATH >>>\n%s\n# <<< loopguard PATH <<<\n' "$PATH_LINE" >>"$PROFILE_FILE"; then
    printf 'Added %s to PATH in %s (open a new terminal to use loopguard).\n' "$INSTALL_DIR" "$PROFILE_FILE"
  else
    err "could not update ${PROFILE_FILE}"
    print_manual_path_hint
  fi
else
  print_manual_path_hint
fi
