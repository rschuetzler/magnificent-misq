#!/usr/bin/env bash
# check.sh <package> — everything typst/packages reviewers (and their bot) look
# at, run locally:
#   1. manifest sanity (dir name == package name, semver, required keys)
#   2. every @preview/<name>:<x> import in README/template uses the manifest version
#   3. bundled CSL files are byte-identical to their pinned upstream source
#   4. thumbnail exists, is a PNG, longest edge >= 1080 px, <= 3 MiB
#   5. stage, then compile the template from the local registry
#   6. `typst init` the template and compile the result ("works as initialized")
#   7. typst-package-check (Docker), if available; required when CI=true
#
# Set SKIP_NETWORK=1 to skip the CSL upstream comparison.
source "$(dirname "$0")/lib.sh"
load_pkg "${1:-}"
cd "$REPO_ROOT"

errors=0
fail() { echo "  FAIL: $*" >&2; errors=$((errors + 1)); }
ok()   { echo "  ok: $*"; }

manifest="$PKG_DIR/typst.toml"

info "[$PKG_NAME] manifest"
[[ "$(toml_get "$manifest" name)" == "$PKG_NAME" ]] \
  && ok "name matches directory" || fail "manifest name != directory name ($PKG_NAME)"
[[ "$PKG_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] \
  && ok "version $PKG_VERSION" || fail "version '$PKG_VERSION' is not MAJOR.MINOR.PATCH"
for key in entrypoint license description; do
  [[ -n "$(toml_get "$manifest" "$key")" ]] || fail "missing [package] $key"
done
grep -q '^authors' "$manifest" || fail "missing [package] authors"
[[ -f "$PKG_DIR/LICENSE" ]] || fail "missing LICENSE"
[[ -f "$PKG_DIR/README.md" ]] || fail "missing README.md"
[[ -f "$PKG_DIR/$(toml_get "$manifest" entrypoint)" ]] || fail "entrypoint file missing"

tpl_path="$(toml_get "$manifest" path template)"
tpl_entry="$(toml_get "$manifest" entrypoint template)"
thumb="$(toml_get "$manifest" thumbnail template)"

info "[$PKG_NAME] import versions"
mismatches="$(grep -rnoE "@preview/$PKG_NAME:[0-9]+\.[0-9]+\.[0-9]+" \
    "$PKG_DIR/README.md" ${tpl_path:+"$PKG_DIR/$tpl_path"} 2>/dev/null \
  | grep -v ":$PKG_VERSION\$" || true)"
if [[ -n "$mismatches" ]]; then
  fail "imports not at $PKG_VERSION:"; echo "$mismatches" | sed 's/^/    /' >&2
else
  ok "all imports use $PKG_VERSION"
fi

info "[$PKG_NAME] CSL files"
while IFS= read -r -d '' csl; do
  rel="${csl#"$REPO_ROOT"/}"
  url="$(awk -F'\t' -v p="$rel" '$1 == p { print $2 }' scripts/csl-sources.tsv)"
  if [[ -z "$url" ]]; then
    fail "$rel is not listed in scripts/csl-sources.tsv (bundle unmodified upstream styles only)"
  elif [[ "$url" == "-" ]]; then
    ok "$rel (legacy, not compared)"
  elif [[ -n "${SKIP_NETWORK:-}" ]]; then
    ok "$rel (comparison skipped: SKIP_NETWORK)"
  elif curl -fsSL "$url" | cmp -s - "$csl"; then
    ok "$rel matches upstream"
  else
    fail "$rel differs from $url"
  fi
done < <(find "$PKG_DIR" -name '*.csl' -print0)

if [[ -n "$tpl_path" ]]; then
  info "[$PKG_NAME] thumbnail"
  if [[ -z "$thumb" || ! -f "$PKG_DIR/$thumb" ]]; then
    fail "template thumbnail missing ($thumb)"
  else
    desc="$(file -b "$PKG_DIR/$thumb")"
    size=$(stat -c %s "$PKG_DIR/$thumb")
    if [[ "$desc" =~ PNG\ image\ data,\ ([0-9]+)\ x\ ([0-9]+) ]]; then
      w=${BASH_REMATCH[1]} h=${BASH_REMATCH[2]}
      (( (w > h ? w : h) >= 1080 )) && ok "${w}x${h}" || fail "thumbnail longest edge < 1080 px (${w}x${h})"
    else
      fail "thumbnail is not a PNG: $desc"
    fi
    (( size <= 3 * 1024 * 1024 )) && ok "$((size / 1024)) KiB" || fail "thumbnail larger than 3 MiB"
  fi
fi

info "[$PKG_NAME] compile"
"$REPO_ROOT/scripts/stage.sh" "$PKG_NAME" >/dev/null
out="$BUILD_DIR/out"; mkdir -p "$out"
if [[ -n "$tpl_path" ]]; then
  typst compile --package-path "$PACKAGE_PATH" \
      "$PKG_DIR/$tpl_path/$tpl_entry" "$out/$PKG_NAME.pdf" \
    && ok "template compiles -> build/out/$PKG_NAME.pdf" || fail "template does not compile"

  init_dir="$BUILD_DIR/init/$PKG_NAME"
  rm -rf "$init_dir"; mkdir -p "$(dirname "$init_dir")"
  if typst init --package-path "$PACKAGE_PATH" "@preview/$PKG_NAME:$PKG_VERSION" "$init_dir" >/dev/null \
     && typst compile --package-path "$PACKAGE_PATH" "$init_dir/$tpl_entry" "$out/$PKG_NAME-init.pdf"; then
    ok "typst init + compile"
  else
    fail "freshly initialized template does not compile"
  fi
else
  typst compile --package-path "$PACKAGE_PATH" --root "$STAGE_DIR" \
      "$STAGE_DIR/$(toml_get "$manifest" entrypoint)" "$out/$PKG_NAME.pdf" \
    && ok "entrypoint compiles" || fail "entrypoint does not compile"
fi

info "[$PKG_NAME] typst-package-check"
if command -v docker >/dev/null && docker info >/dev/null 2>&1; then
  # Human-readable report first; then decide from the JSON output, because the
  # exit status is non-zero for warnings too. Warnings are shown, errors fail.
  docker run --rm -v "$STAGE_DIR:/data" ghcr.io/typst/package-check check || true
  n_err="$(docker run --rm -v "$STAGE_DIR:/data" ghcr.io/typst/package-check check --json 2>/dev/null \
    | grep -c '"kind":"error"' || true)"
  if [[ "$n_err" == "0" ]]; then
    ok "package-check (no errors; review any warnings above)"
  else
    fail "package-check reported $n_err error(s)"
  fi
elif [[ "${CI:-}" == "true" ]]; then
  fail "docker is required in CI to run typst-package-check"
else
  warn "docker not available; skipping typst-package-check"
fi

if (( errors > 0 )); then
  echo "[$PKG_NAME] $errors check(s) failed" >&2
  exit 1
fi
echo "[$PKG_NAME] all checks passed"
