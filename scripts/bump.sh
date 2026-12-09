#!/usr/bin/env bash
# bump.sh <package> <new-version> — set the version in typst.toml and in every
# @preview/<name>:<version> import in the README and template.
source "$(dirname "$0")/lib.sh"
load_pkg "${1:-}"
new="${2:-}"
[[ "$new" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "usage: bump.sh <package> <MAJOR.MINOR.PATCH>"
old="$PKG_VERSION"
[[ "$new" != "$old" ]] || die "$PKG_NAME is already at $new"

sed -i -E "0,/^version[[:space:]]*=/s/^version[[:space:]]*=.*/version = \"$new\"/" "$PKG_DIR/typst.toml"
grep -rlE "@preview/$PKG_NAME:[0-9]+\.[0-9]+\.[0-9]+" "$PKG_DIR" --include='*.typ' --include='*.md' \
  | while read -r f; do
      sed -i -E "s#@preview/$PKG_NAME:[0-9]+\.[0-9]+\.[0-9]+#@preview/$PKG_NAME:$new#g" "$f"
      echo "  updated ${f#"$REPO_ROOT"/}"
    done
info "$PKG_NAME: $old -> $new (regenerate the thumbnail if the first page changed: make thumbnail PKG=$PKG_NAME)"
