#!/usr/bin/env bash
# fonts.sh — fetch Times New Roman from Microsoft's freely redistributable
# "core fonts for the web" package into fonts/ (gitignored), for machines (Linux
# servers, CI) that don't have it. lib.sh adds fonts/ to Typst's font path.
# In CI, ttf-mscorefonts-installer from apt does the same job.
source "$(dirname "$0")/lib.sh"
command -v 7z >/dev/null || command -v cabextract >/dev/null || die "need 7z or cabextract to unpack times32.exe"

dest="$REPO_ROOT/fonts"
dl="$(mktemp -d)"
trap 'rm -r "$dl"' EXIT
curl -fsSL -o "$dl/times32.exe" https://downloads.sourceforge.net/corefonts/times32.exe
mkdir -p "$dest"
if command -v cabextract >/dev/null; then
  cabextract -q -L -F '*.ttf' -d "$dest" "$dl/times32.exe"
else
  7z e -y -bso0 -o"$dest" "$dl/times32.exe" '*.ttf' '*.TTF'
fi
info "fonts in ${dest#"$REPO_ROOT"/}: $(cd "$dest" && ls | tr '\n' ' ')"
