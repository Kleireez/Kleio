#!/usr/bin/env bash
# Kleiyo Linux Terminal Installer
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/Kleireez/Kleio/main/install.sh | bash
# Optional flags:
#   curl -fsSL https://raw.githubusercontent.com/Kleireez/Kleio/main/install.sh | bash -s -- --method appimage --version 0.8.0 --dir "$HOME/.local/bin" --no-launch

set -euo pipefail

REPO="Kleireez/Kleio"
VERSION=""
METHOD="appimage"
INSTALL_DIR="${HOME}/.local/bin"
NO_LAUNCH=0
DRY_RUN=0
MIN_FREE_KB=$((300 * 1024))

while [ "$#" -gt 0 ]; do
  case "$1" in
    --version) VERSION="${2:-}"; shift 2 ;;
    --method) METHOD="${2:-appimage}"; shift 2 ;;
    --dir) INSTALL_DIR="${2:-$INSTALL_DIR}"; shift 2 ;;
    --no-launch) NO_LAUNCH=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help)
      echo "Usage: install.sh [--version <ver>] [--method appimage|deb] [--dir <path>] [--no-launch] [--dry-run]"
      exit 0
      ;;
    *)
      echo "[Kleiyo] Argumen tidak dikenal: $1" >&2
      exit 1
      ;;
  esac
done

step() { printf '\033[36m[Kleiyo]\033[0m %s\n' "$1"; }
ok() { printf '\033[32m[Kleiyo]\033[0m %s\n' "$1"; }
die() { printf '\033[31m[Kleiyo]\033[0m %s\n' "$1" >&2; exit 1; }

[ "$(uname -s)" = "Linux" ] || die "Skrip ini hanya untuk Linux. Di Windows gunakan install.ps1."
ARCH="$(uname -m)"
case "$ARCH" in
  x86_64|amd64) ;;
  *) die "Arsitektur $ARCH belum didukung (saat ini hanya Linux x86_64)." ;;
esac

case "$METHOD" in
  appimage|deb) ;;
  *) die "Nilai --method harus 'appimage' atau 'deb' (bukan '$METHOD')." ;;
esac

command -v curl >/dev/null 2>&1 || die "Perintah 'curl' tidak ditemukan."
command -v sha256sum >/dev/null 2>&1 || die "Perintah 'sha256sum' tidak ditemukan."

is_trusted_url() {
  case "$1" in
    https://github.com/*|https://*.githubusercontent.com/*) return 0 ;;
    *) return 1 ;;
  esac
}

parse_sha256() {
  local raw="${1#sha256:}"
  raw="${raw#SHA256:}"
  local token
  token="$(printf '%s' "$raw" | awk '{print tolower($1)}')"
  if printf '%s' "$token" | grep -Eq '^[0-9a-f]{64}$'; then
    printf '%s' "$token"
  fi
}

check_free_space() {
  local dir="$1"
  while [ ! -d "$dir" ] && [ "$dir" != "/" ]; do
    dir="$(dirname "$dir")"
  done
  local avail_kb
  avail_kb="$(df -Pk "$dir" 2>/dev/null | awk 'NR==2 {print $4}')"
  if [ -n "$avail_kb" ] && [ "$avail_kb" -lt "$MIN_FREE_KB" ]; then
    local free_mb=$((avail_kb / 1024))
    local need_mb=$((MIN_FREE_KB / 1024))
    die "Ruang disk di $dir tidak cukup (${free_mb} MB tersisa, butuh minimal ${need_mb} MB)."
  fi
}

CLEAN_VER="${VERSION#v}"
CLEAN_VER="${CLEAN_VER#V}"
if [ -n "$CLEAN_VER" ]; then
  API_URL="https://api.github.com/repos/${REPO}/releases/tags/v${CLEAN_VER}"
else
  API_URL="https://api.github.com/repos/${REPO}/releases/latest"
fi

step "Mencari rilis Kleiyo dari GitHub..."
RELEASE_JSON="$(curl -fsSL --proto '=https' --tlsv1.2 --connect-timeout 15 \
  -H "Accept: application/vnd.github+json" \
  -H "User-Agent: Kleio-Installer/1.0" \
  "$API_URL")"

WANT_EXT=".AppImage"
[ "$METHOD" = "deb" ] && WANT_EXT=".deb"

if command -v python3 >/dev/null 2>&1; then
  PARSED="$(python3 -c '
import json, sys
want_ext = sys.argv[1].lower()
rel = json.load(sys.stdin)
tag = rel.get("tag_name", "")
assets = rel.get("assets") or []
asset = next((a for a in assets if a.get("name", "").lower().endswith(want_ext)), None)
if not asset:
    print(f"{tag}\t\t\t\t")
    sys.exit(0)
name = asset.get("name", "")
url = asset.get("browser_download_url", "")
digest = asset.get("digest") or ""
sha_asset = next((a for a in assets if a.get("name") == f"{name}.sha256"), None)
sha_url = sha_asset.get("browser_download_url", "") if sha_asset else ""
print(f"{tag}\t{name}\t{url}\t{sha_url}\t{digest}")
' "$WANT_EXT" <<<"$RELEASE_JSON")"
  IFS=$'\t' read -r TAG ASSET_NAME DOWNLOAD_URL SHA_URL ASSET_DIGEST <<<"$PARSED"
else
  TAG="$(printf '%s\n' "$RELEASE_JSON" | sed -n 's/.*"tag_name":[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)"
  DOWNLOAD_URL="$(printf '%s\n' "$RELEASE_JSON" | sed -n 's/.*"browser_download_url":[[:space:]]*"\([^"]*\)".*/\1/p' | grep -iE "${WANT_EXT//./\\.}$" | head -n1 || true)"
  ASSET_NAME="${DOWNLOAD_URL##*/}"
  SHA_URL="$(printf '%s\n' "$RELEASE_JSON" | sed -n 's/.*"browser_download_url":[[:space:]]*"\([^"]*\)".*/\1/p' | grep -F "${ASSET_NAME}.sha256" | head -n1 || true)"
  ASSET_DIGEST=""
fi

[ -n "${ASSET_NAME:-}" ] && [ -n "${DOWNLOAD_URL:-}" ] || die "Paket Linux (${WANT_EXT}) tidak ditemukan pada rilis ${TAG:-terbaru}."
is_trusted_url "$DOWNLOAD_URL" || die "URL unduhan tidak berasal dari host GitHub resmi: $DOWNLOAD_URL"

EXPECTED_SHA=""
if [ -n "${SHA_URL:-}" ] && is_trusted_url "$SHA_URL"; then
  SHA_TEXT="$(curl -fsSL --proto '=https' --tlsv1.2 --connect-timeout 15 -H "User-Agent: Kleio-Installer/1.0" "$SHA_URL" || true)"
  EXPECTED_SHA="$(parse_sha256 "$SHA_TEXT")"
fi
if [ -z "$EXPECTED_SHA" ] && [ -n "${ASSET_DIGEST:-}" ]; then
  EXPECTED_SHA="$(parse_sha256 "$ASSET_DIGEST")"
fi
[ -n "$EXPECTED_SHA" ] || die "Checksum SHA-256 untuk $ASSET_NAME tidak ditemukan; instalasi dibatalkan demi keamanan."

if [ "$DRY_RUN" -eq 1 ]; then
  step "Dry-run OK: ${TAG} | ${ASSET_NAME} | method=${METHOD} | sha256=${EXPECTED_SHA}"
  exit 0
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/kleio-install.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT

check_free_space "$TMP_DIR"
[ "$METHOD" = "appimage" ] && check_free_space "$INSTALL_DIR"

TMP_FILE="${TMP_DIR}/${ASSET_NAME}"
step "Mengunduh Kleiyo ${TAG} (${ASSET_NAME})..."
curl -fL --proto '=https' --tlsv1.2 --connect-timeout 15 --max-time 300 \
  -H "User-Agent: Kleio-Installer/1.0" \
  -o "$TMP_FILE" "$DOWNLOAD_URL"

step "Memverifikasi SHA-256..."
ACTUAL_SHA="$(sha256sum "$TMP_FILE" | awk '{print tolower($1)}')"
[ "$ACTUAL_SHA" = "$EXPECTED_SHA" ] || die "Verifikasi SHA-256 gagal! Expected=${EXPECTED_SHA} Actual=${ACTUAL_SHA}"

if [ "$METHOD" = "deb" ]; then
  command -v apt-get >/dev/null 2>&1 || die "Perintah 'apt-get' tidak ditemukan. Gunakan --method appimage."
  step "Memasang paket .deb (memerlukan sudo)..."
  sudo apt-get install -y "$TMP_FILE"
  ok "Berhasil memasang Kleiyo ${TAG} (.deb)!"
  if [ "$NO_LAUNCH" -eq 0 ] && command -v kleio >/dev/null 2>&1; then
    step "Membuka Kleiyo..."
    nohup kleio >/dev/null 2>&1 &
  fi
  exit 0
fi

mkdir -p "$INSTALL_DIR"
TARGET_APPIMAGE="${INSTALL_DIR}/kleio.AppImage"
TARGET_LINK="${INSTALL_DIR}/kleio"

if pgrep -x kleio >/dev/null 2>&1; then
  step "Menutup Kleiyo yang sedang berjalan..."
  pkill -x kleio || true
  sleep 1
fi

step "Memasang AppImage ke ${TARGET_APPIMAGE}..."
STAGE_FILE="${INSTALL_DIR}/.kleio.AppImage.new.$$"
cp -f "$TMP_FILE" "$STAGE_FILE"
chmod 0755 "$STAGE_FILE"
mv -f "$STAGE_FILE" "$TARGET_APPIMAGE"
ln -sf "$TARGET_APPIMAGE" "$TARGET_LINK"

DESKTOP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
mkdir -p "$DESKTOP_DIR"
cat > "${DESKTOP_DIR}/kleio.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Kleiyo
Comment=Pemutar musik desktop ringan dengan Dynamic Island
Exec=${TARGET_APPIMAGE}
Icon=audio-x-generic
Categories=AudioVideo;Audio;Player;
StartupWMClass=kleio
Terminal=false
EOF

ok "Berhasil memasang Kleiyo ${TAG}!"
case ":${PATH}:" in
  *":${INSTALL_DIR}:"*) ;;
  *) step "Tips: tambahkan ${INSTALL_DIR} ke PATH agar perintah 'kleio' bisa dipanggil dari mana saja." ;;
esac

if [ "$NO_LAUNCH" -eq 0 ]; then
  step "Membuka Kleiyo..."
  nohup "$TARGET_APPIMAGE" >/dev/null 2>&1 &
fi
