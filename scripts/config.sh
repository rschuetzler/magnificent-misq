# shellcheck shell=bash
# Repository-wide publishing settings, sourced by lib.sh.

# Fork of typst/packages that release branches are pushed to. Its owner should
# be the account that submitted earlier versions (typst/packages asks that
# updates come from the original author).
FORK="${FORK:-rschuetzler/typst-packages}"
