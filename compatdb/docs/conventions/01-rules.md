# Rules

- The rule format, the settings and the matching are defined only in `compatdb/core`. A launcher
  that writes rules uses that crate's types.
- A new built-in rule goes in `compatdb/core/src/builtin.rs` with a test in
  `compatdb/core/src/builtin/tests.rs`.
- A rule for one game in the data of Tannin goes in `compat-data`, which the application passes to
  the library in `WINE_COMPATDB`, and never in `builtin.rs`.
- `cargo test` and `cargo clippy --all-targets` pass before a change is merged.
