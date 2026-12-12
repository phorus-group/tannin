# Tannin

[![Root license](https://img.shields.io/badge/root-Apache%20License%202.0-blue.svg?style=flat)](LICENSE)
[![app license](https://img.shields.io/badge/app-GPL%203.0-blue.svg?style=flat)](app/LICENSE)
[![engine-build license](https://img.shields.io/badge/engine--build-LGPL%202.1%20or%20later-blue.svg?style=flat)](engine-build/LICENSE)
[![compatdb license](https://img.shields.io/badge/compatdb-zlib-blue.svg?style=flat)](compatdb/LICENSE)
[![compat-data license](https://img.shields.io/badge/compat--data-CC0%201.0-blue.svg?style=flat)](compat-data/LICENSE)
[![tests license](https://img.shields.io/badge/tests-GPL%203.0-blue.svg?style=flat)](tests/LICENSE)
[![codecov](https://codecov.io/gh/phorus-group/tannin/branch/main/graph/badge.svg)](https://codecov.io/gh/phorus-group/tannin)

Free and open source Mac application to play Windows games, built on Wine.

### Notes

> The project will run a vulnerability analysis pipeline regularly.
> Any vulnerabilities found will be fixed as soon as possible.

> The project dependencies will be regularly updated by [Renovate](https://github.com/phorus-group/renovate).

---

## Table of contents

- [Features](#features)
- [Getting started](#getting-started)
  - [Installing](#installing)
  - [Playing a game](#playing-a-game)
- [Game compatibility](#game-compatibility)
- [Repository](#repository)
- [Licences](#licences)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

***

## Features

- Windows Steam client with your library, friends and online play
- Other Windows games and programs, from an `.exe`, `.msi` or `.bat` file
- Direct3D games on Metal
- MetalFX upscaling
- Intel and Apple silicon engines
- Games in Spotlight, the Dock and the menu bar
- Automatic updates
- [Command line tool](app/README.md#command-line-tool)

## Getting started

### Installing

Tannin needs macOS 27 or later. Download it from the
[releases](https://github.com/phorus-group/tannin/releases), or install it with Homebrew:

```bash
brew tap phorus-group/tap
brew trust --tap phorus-group/tap
brew install --cask tannin
```

Tannin is not signed with an Apple Developer ID, so macOS blocks it the first time:

1. Open Tannin once.
2. Go to System Settings, Privacy & Security, and click Open Anyway.
3. Enter your password and click Open.

See [Safely open apps on your Mac](https://support.apple.com/en-us/102445) for more information.

To verify a download, run `codesign -d -r- /Applications/Tannin.app` and compare the certificate with
this SHA-1:

```text
E4A3BD8BEB15FB0AF94C9D413C88A1198D1B0B01
```

### Playing a game

1. Open Tannin and follow the setup. It installs the engine and Steam.
2. Sign in to Steam.
3. Choose a game in the library, and click Install and then Play.

For a game that is not on Steam, click Add Game and choose its file.

## Game compatibility

The library shows whether each game works. The results are in [compat-data](compat-data/README.md), and
you can send yours with Report a Result on the page of a game.

Games with kernel-level anti-cheat are not supported.

## Repository

| Folder | Contents | Licence |
|---|---|---|
| [app](app/README.md) | Mac application and command line tool | GPL 3.0 |
| [engine-build](engine-build/README.md) | Engine build scripts | LGPL 2.1 or later |
| [compatdb](compatdb/README.md) | Per-process Wine settings | zlib |
| [compat-data](compat-data/README.md) | Install recipes and game compatibility | CC0 1.0, MIT for `anticheat/` |
| [tests](tests/README.md) | Tests on real Macs | GPL 3.0 |
| [design](design/README.md) | UI design and prototype | Apache 2.0 |
| [docs](docs/README.md) | Conventions | Apache 2.0 |

## Licences

Each folder has its own `LICENSE`. See [NOTICE.md](NOTICE.md) for the projects Tannin is built on.

## Building and contributing

See [Contributing guidelines](CONTRIBUTING.md).

## Authors and acknowledgment

Developed and maintained by the [Phorus Group](https://phorus.group) team, with the work of the
projects in [NOTICE.md](NOTICE.md).
