#!/usr/bin/env bash
# release.sh <package> — tag <name>-v<version> on the current commit and push
# the tag. The Release workflow then checks, builds, and opens the typst/packages PR.
#
# Env: NOTES  release notes; used as the tag message and the PR description
#             (required for updates to an already-published package)
source "$(dirname "$0")/lib.sh"
load_pkg "${1:-}"
cd "$REPO_ROOT"
tag="$PKG_NAME-v$PKG_VERSION"

[[ -z "$(git status --porcelain)" ]] || die "working tree is not clean"
branch="$(git rev-parse --abbrev-ref HEAD)"
[[ "$branch" == "main" ]] || die "release from main (currently on $branch)"
git fetch --quiet origin main --tags
[[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] \
  || die "local main differs from origin/main; pull or push first"
if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
  die "tag $tag already exists (bump the version: make bump PKG=$PKG_NAME V=x.y.z)"
fi

if [[ -z "${NOTES:-}" ]] && gh api "repos/typst/packages/contents/packages/preview/$PKG_NAME" >/dev/null 2>&1; then
  die "$PKG_NAME is already on Universe; describe the update with NOTES=\"...\""
fi

"$REPO_ROOT/scripts/check.sh" "$PKG_NAME"
git tag -a "$tag" -m "${NOTES:-$PKG_NAME $PKG_VERSION}"
git push origin "$tag"
info "pushed $tag; watch the Release workflow with: gh run watch"
