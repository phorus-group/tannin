# compatdb

[![GitHub license](https://img.shields.io/badge/license-zlib-blue.svg?style=flat)](LICENSE)

Wine library that applies settings to each Windows process.

### Table of contents

- [Rules](#rules)
- [Building](#building)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

## Rules

Set one rule per line in `WINE_COMPATDB`, or a file with rules in `WINE_COMPATDB_FILE`:

```text
exe=Game.exe;company=Some Vendor;d3d9=wined3d;dpi_aware=false
exe=steam:440;large_address_aware=true
```

See [compatdb/core/src/lib.rs](compatdb/core/src/lib.rs) for all the settings.

## Building

```bash
cargo test
cargo build --release --target x86_64-apple-darwin
cargo build --release --target aarch64-apple-darwin
```

## Building and contributing

See [Contributing guidelines](../CONTRIBUTING.md) and [the conventions](docs/conventions/).

## Authors and acknowledgment

Based on `compatdb` of [Mach9](https://github.com/athei/mach9), under the licence in
[LICENSE.mach9](LICENSE.mach9). Maintained by the [Phorus Group](https://phorus.group) team.
