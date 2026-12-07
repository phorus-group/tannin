# app

[![GitHub license](https://img.shields.io/badge/license-GPL%203.0-blue.svg?style=flat)](LICENSE)

The Mac application of tannin, which installs the engine, the Windows store clients and the games,
and starts them.

The code is a copy of [Highball](https://github.com/gauthierpiarrette/highball) at commit
`5b3f78f`, with its history, renamed to Tannin with the bundle id `app.tannin.Tannin`. Highball's
own README is in the history of this folder.

### Table of contents

- [Installing](#installing)
- [Not supported](#not-supported)
- [Building](#building)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

## Installing

The application will not be signed with an Apple Developer ID. The steps to open it the first time
are in the [root README](../README.md#installing).

## Not supported

Windows games with kernel-level anti-cheat are not supported, see
[03-anti-cheat.md](../docs/conventions/03-anti-cheat.md).

## Building

```bash
swift build -c release
swift test
```

`swift test` needs the XCTest module of full Xcode. `Scripts/make-app.sh release <version>` makes
`dist/Tannin.app` and needs the `actool` of full Xcode for the icon. It reads the public key of the
update feed from `SPARKLE_PUBLIC_KEY`. Both run on any Mac with full Xcode, and the `app` job of
`default.yml` runs both on GitHub's `macos-26` runner.

## Building and contributing

See [Contributing guidelines](../CONTRIBUTING.md) and [the conventions](docs/conventions/).

## Authors and acknowledgment

Highball is written by Gauthier Piarrette and its contributors. Changes developed and maintained by
the [Phorus Group](https://phorus.group) team.
