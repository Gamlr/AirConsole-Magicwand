# AirConsole Magicwand

Small POSIX-shell helpers for combining the two HTML5 exports produced by
Construct 2 for an AirConsole game.

## Requirements

- A POSIX-compatible `/bin/sh`
- Standard Unix utilities: `awk`, `grep`, `cp`, `mv`, `mkdir`, `date`
- Run the scripts from the export directory (or invoke them by path while the
  current directory is the export directory).

## Controller export

Export the Construct 2 controller project into an empty staging directory.
Then run:

```sh
/path/to/AirConsole-Magicwand/magicwand.sh --dry-run controller
/path/to/AirConsole-Magicwand/magicwand.sh controller
```

The script validates the expected Construct 2 files and references, creates a
timestamped `.magicwand-backup-*` directory, updates the runtime references,
and renames the controller files:

- `index.html` -> `controller.html`
- `c2runtime.js` -> `c2runtimectrl.js`
- `data.js` -> `datactrl.js`

The original exports are retained in the backup directory.

## Screen export

Export the screen project into the same staging directory after preparing the
controller. Preview and rename its entry point with:

```sh
/path/to/AirConsole-Magicwand/magicwand2.sh --dry-run
/path/to/AirConsole-Magicwand/magicwand2.sh
```

This renames the screen export's `index.html` to `screen.html`. The wrapper
also accepts `screen` directly through `magicwand.sh screen`.

## Safety features

- `--dry-run` performs preflight validation and prints the plan without writes.
- Existing destination files are never overwritten.
- Required inputs and expected references are checked before changes.
- Literal reference replacement avoids treating dots as regular-expression
  wildcards.
- Transformed references are checked before installation.
- Original files are backed up before mutation; failures attempt restoration.
- Every operation reports its action or failure.

Run the controller and screen stages in order. Use a fresh staging directory
for each game/export pair. The Windows `.cmd` scripts are retained unchanged.
