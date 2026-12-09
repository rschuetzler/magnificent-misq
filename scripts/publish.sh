#!/usr/bin/env bash
# publish.sh <package> — submit the staged package to Typst Universe:
#   sync the fork, sparse-clone typst/packages, copy build/packages/preview/<name>/<version>/
#   into it, push branch <name>-<version> to the fork, and open the PR.
#
# Run scripts/check.sh first (it stages the package). Used by the release
# workflow, and works locally with your own gh login.
#
# Env:
#   DRY_RUN=1     show what would happen; push nothing
#   FORK          fork of typst/packages to push to (default in scripts/config.sh)
#   ALLOW_OTHER_ACCOUNT=1  allow a gh login other than the fork owner to publish
#   NOTES         description for the PR (release notes; required wording for updates)
#   GH_TOKEN      in CI: classic PAT with public_repo + workflow scopes
source "$(dirname "$0")/lib.sh"
load_pkg "${1:-}"

UPSTREAM="typst/packages"
[[ -d "$STAGE_DIR" ]] || die "$PKG_NAME $PKG_VERSION is not staged; run scripts/check.sh $PKG_NAME first"
command -v gh >/dev/null || die "gh CLI not found"

login="$(gh api user --jq .login 2>/dev/null || echo unknown)"
fork_owner="${FORK%%/*}"
if [[ "$login" != "$fork_owner" && -z "${ALLOW_OTHER_ACCOUNT:-}" && -z "${DRY_RUN:-}" ]]; then
  die "gh is logged in as '$login', but releases go through $FORK. Publish as $fork_owner (or set ALLOW_OTHER_ACCOUNT=1)."
fi
BRANCH="$PKG_NAME-$PKG_VERSION"
TITLE="$PKG_NAME:$PKG_VERSION"
dest="packages/preview/$PKG_NAME/$PKG_VERSION"

# Refuse to resubmit a published version; detect new package vs update.
if gh api "repos/$UPSTREAM/contents/$dest" >/dev/null 2>&1; then
  die "$TITLE is already published in $UPSTREAM"
fi
if gh api "repos/$UPSTREAM/contents/packages/preview/$PKG_NAME" >/dev/null 2>&1; then
  kind=update
else
  kind=new
fi

existing_pr="$(gh pr list -R "$UPSTREAM" --state open --head "$BRANCH" \
  --json url,headRepositoryOwner --jq ".[] | select(.headRepositoryOwner.login == \"$fork_owner\") | .url")"

body_file="$(mktemp)"
"$REPO_ROOT/scripts/pr-body.sh" "$PKG_NAME" "$kind" "${NOTES:-}" > "$body_file"

info "Publishing $TITLE ($kind package)"
echo "    fork:    $FORK"
echo "    branch:  $BRANCH"
echo "    files:"; (cd "$STAGE_DIR" && find . -type f | sort | sed 's|^\./|      |')
[[ -n "$existing_pr" ]] && echo "    open PR: $existing_pr (will be updated by the push)"

if [[ -n "${DRY_RUN:-}" ]]; then
  echo; echo "---- PR title: $TITLE"; cat "$body_file"; echo "----"
  info "DRY_RUN set; nothing pushed"
  exit 0
fi

# Keep the fork's main current. Without this, pushing a branch whose history
# contains newer upstream workflow files fails unless the token has `workflow` scope.
gh repo sync "$FORK" --source "$UPSTREAM" --branch main

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
git clone --quiet --filter=blob:none --sparse --depth 1 "https://github.com/$UPSTREAM.git" "$work"
cd "$work"
git sparse-checkout set "packages/preview/$PKG_NAME"
git checkout --quiet -b "$BRANCH"
mkdir -p "$(dirname "$dest")"
cp -R "$STAGE_DIR" "$dest"
git add "$dest"

# Commit as the GitHub account that opens the PR (typst/packages expects the
# same author across versions), using its noreply address.
uid="$(gh api user --jq .id)"
name="$(gh api user --jq '.name // .login')"
git -c user.name="$name" -c user.email="$uid+$login@users.noreply.github.com" \
  commit --quiet -m "$TITLE"

if [[ "${CI:-}" == "true" ]]; then
  gh auth setup-git
  push_url="https://github.com/$FORK.git"
else
  push_url="git@github.com:$FORK.git"
fi
# Force: the branch belongs to this automation and is rebuilt from scratch each run.
git push --force --quiet "$push_url" "HEAD:refs/heads/$BRANCH"

if [[ -n "$existing_pr" ]]; then
  info "Updated existing PR: $existing_pr"
else
  gh pr create -R "$UPSTREAM" --base main --head "$fork_owner:$BRANCH" \
    --title "$TITLE" --body-file "$body_file"
fi
