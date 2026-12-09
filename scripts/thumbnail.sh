#!/usr/bin/env bash
# thumbnail.sh <package> — render page 1 of the template at 250 PPI into the
# manifest's thumbnail path, then losslessly shrink it with oxipng if installed.
source "$(dirname "$0")/lib.sh"
load_pkg "${1:-}"
tpl_path="$(toml_get "$PKG_DIR/typst.toml" path template)"
tpl_entry="$(toml_get "$PKG_DIR/typst.toml" entrypoint template)"
thumb="$(toml_get "$PKG_DIR/typst.toml" thumbnail template)"
[[ -n "$tpl_path" && -n "$thumb" ]] || die "$PKG_NAME has no [template] thumbnail"

"$REPO_ROOT/scripts/stage.sh" "$PKG_NAME" >/dev/null
typst compile --package-path "$PACKAGE_PATH" --format png --ppi 250 --pages 1 \
  "$PKG_DIR/$tpl_path/$tpl_entry" "$PKG_DIR/$thumb"
if command -v oxipng >/dev/null; then
  oxipng --quiet --opt max --strip safe "$PKG_DIR/$thumb"
else
  warn "oxipng not found; thumbnail left unoptimized (run: mise install)"
fi
info "wrote ${PKG_DIR#"$REPO_ROOT"/}/$thumb ($(( $(stat -c %s "$PKG_DIR/$thumb") / 1024 )) KiB)"
