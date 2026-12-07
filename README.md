# tannin

[![Root license](https://img.shields.io/badge/root-Apache%20License%202.0-blue.svg?style=flat)](LICENSE)
[![app license](https://img.shields.io/badge/app-GPL%203.0-blue.svg?style=flat)](app/LICENSE)
[![engine-build license](https://img.shields.io/badge/engine--build-LGPL%202.1%20or%20later-blue.svg?style=flat)](engine-build/LICENSE)
[![compatdb license](https://img.shields.io/badge/compatdb-zlib-blue.svg?style=flat)](compatdb/LICENSE)
[![compat-data license](https://img.shields.io/badge/compat--data-CC0%201.0-blue.svg?style=flat)](compat-data/LICENSE)
[![tests license](https://img.shields.io/badge/tests-GPL%203.0-blue.svg?style=flat)](tests/LICENSE)

Free and open source Mac application that runs Windows games through Wine, to play online with
friends on Windows.

### Notes

> The project will run a vulnerability analysis pipeline regularly,
> any found vulnerabilities will be fixed as soon as possible.

> The project dependencies will be regularly updated by [Renovate](https://github.com/phorus-group/renovate).

---

## Table of contents

- [What this repository is](#what-this-repository-is)
- [app](#app)
- [engine-build](#engine-build)
- [compatdb](#compatdb)
- [compat-data](#compat-data)
- [tests](#tests)
- [Installing](#installing)
- [Not supported](#not-supported)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

---

## What this repository is

The monorepo of tannin. It has phorus group's own code in five folders, each with its own
`LICENSE`. The Wine, Mesa, DXMT and vkd3d-proton forks and the Homebrew tap have their own
repositories. [docs/conventions/01-repositories.md](docs/conventions/01-repositories.md) says which
code goes where.

## app

The Mac application the player opens, a copy of Highball renamed to Tannin. It installs the
engine, the Windows store clients and the games, and starts them. GPL 3.0. It builds with
`swift build -c release` in `app`, see [app/README.md](app/README.md).

## engine-build

The build scripts of the engine, Wine with its graphics layers and `compatdb`, and the pins of
every component with SHA-256. LGPL 2.1 or later. The build entry point is `make deps package`, see
[engine-build/README.md](engine-build/README.md).

## compatdb

The per-process rule library that Wine's `ntdll` loads in every process, Mach9's `compatdb`.
zlib. It builds with `cargo build --release`, see [compatdb/README.md](compatdb/README.md).

## compat-data

Install recipes, per-game files, reports and test records, as JSON with a schema. CC0 1.0, and MIT
for `anticheat/`. It is checked with
`swift run --package-path app/CompatCheck compat-check compat-data`, see
[compat-data/README.md](compat-data/README.md).

## tests

Scripts that will run the store clients and games on phorus group's own test Macs and write each
result as a record into `compat-data`. GPL 3.0.

## Installing

tannin will not be signed with an Apple Developer ID, and macOS will refuse it on the first start.
These are the steps of Apple's page [Safely open apps on your Mac](https://support.apple.com/en-us/102445).

1. Download the application and open it once. macOS refuses it.
2. Open System Settings, then Privacy & Security, and scroll to Security.
3. Click Open Anyway. The button is there for about an hour after the first try.
4. Enter your login password. The warning appears again. Click Open.

macOS then keeps the application as an exception, and it opens with a double-click. A Mac that an
employer set to allow App Store apps only will not run tannin.

The releases will be signed with one self-signed certificate. Its SHA-1 will be published here, so
that a download can be checked against it.

## Not supported

Windows games with kernel-level anti-cheat are not supported, because Vanguard and Easy Anti-Cheat
cannot run on the Mac without a bypass or the vendor's yes.
[docs/conventions/03-anti-cheat.md](docs/conventions/03-anti-cheat.md) has the rule.

## Building and contributing

See [Contributing guidelines](CONTRIBUTING.md).

## Authors and acknowledgment

Developed and maintained by the [Phorus Group](https://phorus.group) team.
