#!/bin/sh
# Lightweight POSIX smoke tests for Magicwand. Run: sh tests/test-magicwand.sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=${TMPDIR:-/tmp}/magicwand-test.$$
trap 'rm -rf "$TMP"' 0 HUP INT TERM
mkdir -p "$TMP/controller" "$TMP/screen"

# Controller path: references must be rewritten and original exports backed up.
cd "$TMP/controller"
printf '<script src="c2runtime.js"></script>\n' > index.html
printf 'load("data.js"); load("data.js");\n' > c2runtime.js
printf 'controller data\n' > data.js
sh "$ROOT/magicwand.sh" --dry-run controller >/dev/null
[ -f index.html ] && [ ! -e controller.html ]
sh "$ROOT/magicwand.sh" controller >/dev/null
[ -f controller.html ] && [ -f c2runtimectrl.js ] && [ -f datactrl.js ]
grep -F 'c2runtimectrl.js' controller.html >/dev/null
grep -F 'datactrl.js' c2runtimectrl.js >/dev/null
grep -F 'data.js' .magicwand-backup-*/c2runtime.js >/dev/null

# Collision protection must leave the source untouched.
mkdir "$TMP/collision"
cd "$TMP/collision"
printf 'original\n' > index.html
printf 'existing\n' > controller.html
if sh "$ROOT/magicwand.sh" controller >/dev/null 2>&1; then
    echo "expected collision failure" >&2; exit 1
fi
[ -f index.html ] && [ "$(cat index.html)" = original ]

# Screen stage and dry-run.
cd "$TMP/screen"
printf '<html>screen</html>\n' > index.html
sh "$ROOT/magicwand2.sh" --dry-run >/dev/null
[ -f index.html ] && [ ! -e screen.html ]
sh "$ROOT/magicwand2.sh" >/dev/null
[ -f screen.html ] && [ ! -e index.html ]

echo "Magicwand tests passed."
