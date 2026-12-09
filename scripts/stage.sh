#!/usr/bin/env bash
# stage.sh <package> — copy a package's files into the local registry at
# build/packages/preview/<name>/<version>/ so templates that import
# @preview/<name>:<version> compile before the package is published.
#
# Only files git knows about (tracked, or untracked but not ignored) are copied,
# so ignored local files such as fonts/ or compiled PDFs never get published.
source "$(dirname "$0")/lib.sh"
load_pkg "${1:-}"

rm -rf "$STAGE_DIR"
mkdir -p "$STAGE_DIR"
(
  cd "$PKG_DIR"
  git ls-files -z --cached --others --exclude-standard -- . \
    | while IFS= read -r -d '' f; do
        [[ -e "$f" ]] || continue   # deleted in the working tree
        mkdir -p "$STAGE_DIR/$(dirname "$f")"
        cp -p "$f" "$STAGE_DIR/$f"
      done
)
info "staged $PKG_NAME $PKG_VERSION -> ${STAGE_DIR#"$REPO_ROOT"/}"
