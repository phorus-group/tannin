# compatdb

[![GitHub license](https://img.shields.io/badge/license-zlib-blue.svg?style=flat)](LICENSE)

The per-process rule library that Wine's `ntdll` loads in every process before any Windows code
runs, to apply the settings of a game.

The code is Mach9's `compatdb` at commit `1081db4` of https://github.com/athei/mach9, with its zlib
notice in [LICENSE.mach9](LICENSE.mach9). The files changed by phorus group are listed in
[02-mach9-notice.md](docs/conventions/02-mach9-notice.md).

### Table of contents

- [Rules](#rules)
- [Building](#building)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

## Rules

A launcher passes rules in the environment variable `WINE_COMPATDB`, one rule per line, and can name
a file of rules in `WINE_COMPATDB_FILE`. The library adds them after its built-in rules, folds every
rule that matches the process and applies the result. A rule matches on the executable name, on a
Steam app id with `exe=steam:<id>`, and on fields of the version resource such as `company`.

```text
exe=Game.exe;company=Some Vendor;d3d9=wined3d;dpi_aware=false
exe=steam:440;large_address_aware=true
```

The format and every setting are described in the documentation of the `compatdb-core` crate, at the
top of [compatdb/core/src/lib.rs](compatdb/core/src/lib.rs).

## Building

```bash
cargo test
cargo build --release --target x86_64-apple-darwin
cargo build --release --target aarch64-apple-darwin
```

`make compatdb` in `engine-build` builds the x86_64 library and installs it in the engine as
`lib/wine/x86_64-unix/cxcompatdb.so`, the name the `ntdll` of the CrossOver sources loads.

## Building and contributing

See [Contributing guidelines](../CONTRIBUTING.md) and [the conventions](docs/conventions/).

## Authors and acknowledgment

Written by the authors of [Mach9](https://github.com/athei/mach9). Changes developed and maintained
by the [Phorus Group](https://phorus.group) team.
