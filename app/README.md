# app

[![GitHub license](https://img.shields.io/badge/license-GPL%203.0-blue.svg?style=flat)](LICENSE)

The Mac application of Tannin and its command line tool.

### Table of contents

- [Command line tool](#command-line-tool)
- [Files](#files)
- [Building](#building)
- [Conventions](#conventions)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

## Command line tool

```bash
ln -s /Applications/Tannin.app/Contents/Helpers/tannin /usr/local/bin/tannin

tannin library --installed
tannin play steam:620
tannin bottle create Games
tannin run Games <path of a Windows program>
```

| Command | Description |
|---|---|
| `library`, `play`, `quit` | List and start games, and close everything |
| `bottle`, `pin`, `run`, `env` | Manage bottles and run programs in them |
| `engine` | Install and list engines |
| `recipe`, `tricks` | Apply a recipe or a winetricks verb to a bottle |
| `epic`, `gog` | Install and start Epic and GOG games |
| `verify`, `report`, `bugreport` | Test games and report problems |
| `config` | Change the folder of Tannin |

`tannin <command> --help` lists the options.

## Files

Engines, bottles, downloads and logs are in `~/Library/Application Support/Tannin`. Use
`tannin config home <folder>` or `TANNIN_HOME` to change it.

## Building

```bash
swift build -c release
swift test
```

To build `dist/Tannin.app` with an engine from [engine-build](../engine-build/README.md):

```bash
ENGINE_ARCHIVE=<engine .tar.xz> Scripts/make-app.sh debug
```

The tests and the release build need full Xcode.

## Conventions

- [01-structure.md](docs/conventions/01-structure.md)
- [02-swift.md](docs/conventions/02-swift.md)
- [03-recipes-and-data.md](docs/conventions/03-recipes-and-data.md)
- [04-signing-and-updates.md](docs/conventions/04-signing-and-updates.md)
- [05-copied-code.md](docs/conventions/05-copied-code.md)

## Building and contributing

See [Contributing guidelines](../CONTRIBUTING.md).

## Authors and acknowledgment

Developed and maintained by the [Phorus Group](https://phorus.group) team, based on Highball and the
projects in [NOTICE.md](NOTICE.md).
