# shellcheck shell=bash
# Shared helpers for the package scripts. Source this file; don't run it.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$REPO_ROOT/build"
PACKAGE_PATH="$BUILD_DIR/packages"   # local registry: <ns>/<name>/<version>/
# shellcheck source=config.sh
source "$REPO_ROOT/scripts/config.sh"

# Fonts fetched by fonts.sh (Times New Roman) for machines without them.
if [[ -d "$REPO_ROOT/fonts" ]]; then
  export TYPST_FONT_PATHS="$REPO_ROOT/fonts${TYPST_FONT_PATHS:+:$TYPST_FONT_PATHS}"
fi

die()  { echo "error: $*" >&2; exit 1; }
info() { echo "==> $*"; }
warn() { echo "warning: $*" >&2; }

# toml_get <file> <key> [table] — read a string value from a manifest table
# (default [package]). Enough for typst.toml; not a general TOML parser.
toml_get() {
  awk -v key="$2" -v table="[${3:-package}]" '
    /^\[/ { in_tbl = ($0 == table) }
    in_tbl && $0 ~ "^"key"[[:space:]]*=" {
      sub(/^[^=]*=[[:space:]]*"/, ""); sub(/".*$/, ""); print; exit
    }' "$1"
}

# load_pkg <name> — set PKG_NAME, PKG_DIR, PKG_VERSION, STAGE_DIR for a package.
load_pkg() {
  [[ -n "${1:-}" ]] || die "no package given (use PKG=<name>; available: $(list_pkgs | tr '\n' ' '))"
  PKG_NAME="$1"
  PKG_DIR="$REPO_ROOT/packages/$PKG_NAME"
  [[ -f "$PKG_DIR/typst.toml" ]] || die "no such package: $PKG_DIR/typst.toml"
  PKG_VERSION="$(toml_get "$PKG_DIR/typst.toml" version)"
  [[ -n "$PKG_VERSION" ]] || die "could not read version from $PKG_DIR/typst.toml"
  STAGE_DIR="$PACKAGE_PATH/preview/$PKG_NAME/$PKG_VERSION"
}

list_pkgs() {
  find "$REPO_ROOT/packages" -mindepth 2 -maxdepth 2 -name typst.toml -printf '%h\n' | xargs -n1 basename | sort
}
