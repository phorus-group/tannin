# tests

[![GitHub license](https://img.shields.io/badge/license-GPL%203.0-blue.svg?style=flat)](LICENSE)

Scripts that run on Phorus Group's own test Macs. They install each store client from its recipe,
start it, and write each result as a record into `compat-data`.

### Table of contents

- [daily.sh](#dailysh)
- [layers.sh](#layerssh)
- [arm64-steam.sh](#arm64-steamsh)
- [Daily run on a test Mac](#daily-run-on-a-test-mac)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

## daily.sh

```bash
tests/daily.sh --engine engine-build/build/stage
tests/daily.sh --release <release tag> --launchers "steam epic-games" --publish
```

For each launcher recipe in `compat-data/recipes/launchers/`, the script makes a new prefix in
`tests/.work/<date>/prefixes/`, and runs these checks.

| Check | Passes when |
|---|---|
| `wineboot` | `wine wineboot -i` exits 0 |
| `installer` | Each installer step downloads, matches its SHA-256 when the recipe has one, and exits 0 within 10 minutes |
| `pin-file` | The file of the recipe's pin exists in the prefix |
| `pin-runs` | A process of the pin's executable runs `--run-seconds` after the start, 180 by default |

`--release` downloads the engine of that release with `gh`. `--dry-run` checks the arguments and
the recipes and starts nothing. The script exits 1 when a check fails. More than `MAX_PROCESSES`
processes with `.exe` in their command line, 20 by default, stop the prefix.

## layers.sh

```bash
make -C tests/feature-support
tests/layers.sh --engine engine-build/build/stage --layers "wined3d dxmt"
```

`feature-support/check-feature-support.c` is a Windows console program built with llvm-mingw. It
prints the DXGI adapter, the Direct3D 11 feature level, and the Direct3D 12 feature level, shader
model, tiled resources, resource binding, ray tracing and mesh shader tiers, or the error of each
device creation, as JSON. `layers.sh` runs it once per DXGI layer in one new prefix, the layer
chosen with a `WINE_COMPATDB` rule, writes `compat-data/records/layers/feature-support-<date>.json`
with the output, the exit code and the compatdb lines of each run, and exits 1 when any run exits
with a nonzero code or is stopped at the process or time limit. The games of the list and the user's own
D3DMetal will be added as rows when the game list exists.

## arm64-steam.sh

```bash
tests/arm64-steam.sh --engine engine-build/build/arm64/stage
```

On an Apple silicon Mac, the script makes a new prefix in `tests/.work/<date>/prefixes/`, runs
`wineboot -i`, the Steam installer of `compat-data/recipes/launchers/steam.json` with `/S`, and the
pinned `steam.exe` for `--run-seconds`, 300 by default. It writes
`compat-data/records/arm64/steam-<date>.json` with the checks of `daily.sh`, the machine type of
the installer and of `steam.exe`, and each Wine process it saw with whether it ran under Rosetta.
The prefix is deleted at the end. The script exits 1 when a check fails, and `--dry-run` checks
the arguments and the recipe.

## Daily run on a test Mac

Clone `tannin` to `~/tannin-daily`, sign `gh` in with the token of
[02-test-accounts.md](docs/conventions/02-test-accounts.md), then load the `launchd` job:

```bash
cp tests/app.tannin.daily.plist ~/Library/LaunchAgents/
launchctl bootstrap "gui/$(id -u)" ~/Library/LaunchAgents/app.tannin.daily.plist
```

It runs at 05:00 from the newest release tag and writes its output to `/Users/Shared/tannin-daily.log`.

## Building and contributing

See [Contributing guidelines](../CONTRIBUTING.md) and the conventions:

- [01-runners.md](docs/conventions/01-runners.md)
- [02-test-accounts.md](docs/conventions/02-test-accounts.md)
- [03-records.md](docs/conventions/03-records.md)

## Authors and acknowledgment

Developed and maintained by the [Phorus Group](https://phorus.group) team.
