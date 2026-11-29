#!/bin/sh
# Prepare Construct 2 exports for AirConsole's separate screen/controller pages.
# POSIX sh; run from the directory containing the exported files.

set -eu

PROGRAM=${0##*/}
MODE=controller
DRY_RUN=0
LOG_PREFIX="[$PROGRAM]"

log() { printf '%s %s\n' "$LOG_PREFIX" "$*"; }
die() { printf '%s ERROR: %s\n' "$LOG_PREFIX" "$*" >&2; exit 1; }
usage() {
    cat <<'EOF'
Usage: magicwand.sh [--dry-run] [controller|screen]

controller (default): index.html, c2runtime.js, data.js
  -> controller.html, c2runtimectrl.js, datactrl.js
  Also updates the controller/runtime references.

screen: index.html -> screen.html

Options:
  --dry-run   Validate and show planned changes without writing files.
  -h, --help  Show this help.
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        controller|screen) MODE=$1 ;;
        -h|--help) usage; exit 0 ;;
        *) die "Unknown argument: $1 (use --help)" ;;
    esac
    shift
done

require_file() {
    [ -f "$1" ] || die "Required file not found: $1"
}
require_absent() {
    [ ! -e "$1" ] || die "Refusing to overwrite existing path: $1"
}

# Replace literal strings, not regular expressions. The replacement count
# is written separately so the caller can verify the expected reference exists.
replace_literal() {
    input=$1 output=$2 old=$3 new=$4 count_file=$5
    awk -v old="$old" -v new="$new" -v count_file="$count_file" '
        BEGIN { count = 0 }
        {
            line = $0
            result = ""
            while ((at = index(line, old)) != 0) {
                result = result substr(line, 1, at - 1) new
                line = substr(line, at + length(old))
                count++
            }
            print result line
        }
        END { print count > count_file; close(count_file) }
    ' "$input" > "$output"
}

if [ "$MODE" = screen ]; then
    require_file index.html
    require_absent screen.html
    log "Plan: index.html -> screen.html"
    [ "$DRY_RUN" -eq 1 ] && { log "Dry run; no files changed."; exit 0; }
    backup_dir=".magicwand-backup-$(date '+%Y%m%d-%H%M%S')-$$"
    mkdir "$backup_dir" || die "Cannot create backup directory: $backup_dir"
    cp -p index.html "$backup_dir/index.html" || die "Backup failed"
    if ! mv index.html screen.html; then
        cp -p "$backup_dir/index.html" index.html
        die "Rename failed; original restored from $backup_dir"
    fi
    log "Created screen.html (backup: $backup_dir)"
    exit 0
fi

require_file index.html
require_file c2runtime.js
require_file data.js
require_absent controller.html
require_absent c2runtimectrl.js
require_absent datactrl.js

grep -F 'c2runtime.js' index.html >/dev/null 2>&1 ||
    die "index.html does not reference c2runtime.js; export may not be a standard Construct 2 export"
grep -F 'data.js' c2runtime.js >/dev/null 2>&1 ||
    die "c2runtime.js does not reference data.js; refusing to guess the runtime layout"

log "Plan: update c2runtime.js (data.js -> datactrl.js)"
log "Plan: update index.html (c2runtime.js -> c2runtimectrl.js)"
log "Plan: rename index.html/c2runtime.js/data.js to controller.html/c2runtimectrl.js/datactrl.js"
[ "$DRY_RUN" -eq 1 ] && { log "Dry run; no files changed."; exit 0; }

umask 077
work_dir="${TMPDIR:-/tmp}/magicwand.$$"
mkdir "$work_dir" || die "Cannot create temporary directory: $work_dir"
cleanup() { rm -rf "$work_dir"; }
trap cleanup 0 HUP INT TERM

replace_literal c2runtime.js "$work_dir/runtime.js" 'data.js' 'datactrl.js' "$work_dir/runtime.count"
replace_literal index.html "$work_dir/controller.html" 'c2runtime.js' 'c2runtimectrl.js' "$work_dir/controller.count"

[ "$(cat "$work_dir/runtime.count")" -gt 0 ] ||
    die "No data.js references were replaced in c2runtime.js"
[ "$(cat "$work_dir/controller.count")" -gt 0 ] ||
    die "No c2runtime.js references were replaced in index.html"

grep -F 'datactrl.js' "$work_dir/runtime.js" >/dev/null ||
    die "Post-processing validation failed: datactrl.js reference missing"
grep -F 'c2runtimectrl.js' "$work_dir/controller.html" >/dev/null ||
    die "Post-processing validation failed: c2runtimectrl.js reference missing"

backup_dir=".magicwand-backup-$(date '+%Y%m%d-%H%M%S')-$$"
mkdir "$backup_dir" || die "Cannot create backup directory: $backup_dir"
cp -p index.html c2runtime.js data.js "$backup_dir/" ||
    die "Backup failed; originals were not changed"

# Install transformed files under temporary names first. The source exports
# remain intact until both transformed contents have passed validation.
cp "$work_dir/runtime.js" c2runtimectrl.js.tmp ||
    die "Could not stage transformed runtime"
cp "$work_dir/controller.html" controller.html.tmp ||
    { rm -f c2runtimectrl.js.tmp; die "Could not stage transformed controller"; }

if ! mv c2runtimectrl.js.tmp c2runtimectrl.js ||
   ! mv controller.html.tmp controller.html; then
    rm -f c2runtimectrl.js.tmp controller.html.tmp c2runtimectrl.js controller.html
    cp -p "$backup_dir/index.html" index.html
    cp -p "$backup_dir/c2runtime.js" c2runtime.js
    cp -p "$backup_dir/data.js" data.js
    die "Installation failed; original exports restored from $backup_dir"
fi

if ! mv c2runtime.js "$backup_dir/c2runtime.js.original" ||
   ! mv data.js "$backup_dir/data.js.original" ||
   ! mv index.html "$backup_dir/index.html.original"; then
    cp -p "$backup_dir/index.html" index.html
    cp -p "$backup_dir/c2runtime.js" c2runtime.js
    cp -p "$backup_dir/data.js" data.js
    rm -f controller.html c2runtimectrl.js
    die "Final rename failed; original exports restored from $backup_dir"
fi

log "Controller export prepared successfully."
log "Backups and original export files: $backup_dir"
log "Next, export the screen into this directory and run: ./magicwand2.sh"
