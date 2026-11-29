#!/bin/sh
# Backwards-compatible screen-export entry point.
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
exec "$SCRIPT_DIR/magicwand.sh" screen "$@"
