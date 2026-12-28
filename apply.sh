#!/usr/bin/env bash
# apply.sh [directory]: gets d2r-handheld at the commit these patches were made for and applies them to it.
# The directory (default: d2r-thor) must not exist yet.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
TARGET="${1:-d2r-thor}"
SOURCE="${D2R_HANDHELD:-https://github.com/yazzang-homelab/d2r-handheld.git}"
BASE=792ffa6ae2c76edda619897f52e6dc3119487268
RESULT=de9485de8bf63fb8deed4d4805ccd5336406f005 # the tree the patches must lead to

[ ! -e "$TARGET" ] || { echo "apply.sh: $TARGET exists already" >&2; exit 1; }
git clone --quiet "$SOURCE" "$TARGET"
cd "$TARGET"
git -c advice.detachedHead=false checkout --quiet -b thor "$BASE"
git apply --index --whitespace=nowarn "$HERE"/patches/*.patch
[ "$(git write-tree)" = "$RESULT" ] || { echo "apply.sh: the result is not the expected one" >&2; exit 1; }
echo "Ready: $TARGET. Next: \"Build\" in the README."
