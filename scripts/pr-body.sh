#!/usr/bin/env bash
# pr-body.sh <package> <new|update> [notes] — print a typst/packages PR body
# that follows their pull_request_template.md with the boxes filled in.
source "$(dirname "$0")/lib.sh"
load_pkg "${1:-}"
kind="${2:?new|update}"
notes="${3:-}"
description="$(toml_get "$PKG_DIR/typst.toml" description)"
prefix="${PKG_NAME%%-*}"
entity="${PKG_NAME#*-}"
entity_uc="$(tr '[:lower:]' '[:upper:]' <<<"$entity")"

if [[ "$kind" == "new" ]]; then
  cat <<MD
I am submitting
- [x] a new package
- [ ] an update for a package

Description: ${description} ${notes}

I have read and followed the submission guidelines and, in particular, I
- [x] selected [a name](https://github.com/typst/packages/blob/main/docs/manifest.md#naming-rules) that isn't the most obvious or canonical name for what the package does
  - Explanation: The name contains a non-descriptive prefix (\`${prefix}\`) followed by the official abbreviation of the journal (${entity_uc}), as the template naming rules ask. This is an unofficial template, not affiliated with the journal.
- [x] added a [\`typst.toml\`](https://github.com/typst/packages/blob/main/docs/manifest.md#package-metadata) file with all required keys
- [x] added a [\`README.md\`](https://github.com/typst/packages/blob/main/docs/documentation.md) with documentation for my package
- [x] have chosen [a license](https://github.com/typst/packages/blob/main/docs/licensing.md) and added a \`LICENSE\` file or linked one in my \`README.md\`
- [x] tested my package locally on my system and it worked
- [x] [\`exclude\`d](https://github.com/typst/packages/blob/main/docs/tips.md#what-to-commit-what-to-exclude) PDFs or README images, if any, but not the LICENSE
- [x] ensured that my package is licensed such that users can use and distribute the contents of its template directory without restriction, after modifying them through normal use.
MD
else
  cat <<MD
I am submitting
- [ ] a new package
- [x] an update for a package

Description: ${notes:-Update to ${PKG_VERSION}.}
MD
fi
