# engine-build

[![GitHub license](https://img.shields.io/badge/license-LGPL%202.1%20or%20later-blue.svg?style=flat)](LICENSE)

Build scripts of the Tannin engines, Wine with its graphics libraries.

---

## Table of contents

- [Building](#building)
- [Building a part from source](#building-a-part-from-source)
- [Sources](#sources)
- [Conventions](#conventions)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

---

## Building

The build needs full Xcode with its Metal toolchain, Homebrew and Cargo.

Intel engine:

```bash
make -C engine-build deps package
```

Apple silicon engine, on an Apple silicon Mac:

```bash
ARCH=arm64 BUILD="$PWD/engine-build/build/arm64" make -C engine-build deps package-arm64
```

The engine is written to `dist` in the build folder. The versions of all parts are in `pins.json`.

## Building a part from source

The parts with a release file are downloaded. Set `FROM_SOURCE` to a list of parts, or to `all`, to
build them from source:

```bash
FROM_SOURCE=all make -C engine-build deps package
FROM_SOURCE=wine WINE_SOURCE=<wine clone> make -C engine-build deps package
```

## Sources

Each [release](https://github.com/phorus-group/tannin/releases) has the source code and the licences
of the engine next to it. `make sources` builds the same files.

## Conventions

- [01-pins.md](docs/conventions/01-pins.md)
- [02-build-order.md](docs/conventions/02-build-order.md)
- [03-source-pack.md](docs/conventions/03-source-pack.md)
- [04-entitlements.md](docs/conventions/04-entitlements.md)

## Building and contributing

See [Contributing guidelines](../CONTRIBUTING.md).

## Authors and acknowledgment

Developed and maintained by the [Phorus Group](https://phorus.group) team.
