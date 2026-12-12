# tests

[![GitHub license](https://img.shields.io/badge/license-GPL%203.0-blue.svg?style=flat)](LICENSE)

Tests of the engines and store clients on real Macs. The results are written to `compat-data/records`.

### Table of contents

- [Usage](#usage)
- [Daily run](#daily-run)
- [Conventions](#conventions)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

## Usage

Store clients:

```bash
tests/daily.sh --engine engine-build/build/stage
tests/daily.sh --release <release tag> --launchers "steam epic-games"
```

Graphics layers:

```bash
make -C tests/feature-support
tests/layers.sh --engine engine-build/build/stage --layers "wined3d dxmt"
```

Steam on the Apple silicon engine:

```bash
tests/arm64-steam.sh --engine engine-build/build/arm64/stage
```

## Daily run

Clone `tannin` to `~/tannin-daily` and load the `launchd` job:

```bash
cp tests/app.tannin.daily.plist ~/Library/LaunchAgents/
launchctl bootstrap "gui/$(id -u)" ~/Library/LaunchAgents/app.tannin.daily.plist
```

## Conventions

- [01-runners.md](docs/conventions/01-runners.md)
- [02-test-accounts.md](docs/conventions/02-test-accounts.md)
- [03-records.md](docs/conventions/03-records.md)

## Building and contributing

See [Contributing guidelines](../CONTRIBUTING.md).

## Authors and acknowledgment

Developed and maintained by the [Phorus Group](https://phorus.group) team.
