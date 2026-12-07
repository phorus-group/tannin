# Source pack

## Rules

- Every release with an engine has the output of `make sources` on the same release page.
- `make sources` writes the Wine source at the built commit and its changes and commits since the
  upstream tag. It also writes each changed file with its date and the licence texts.
- `SOURCES.md` gives each component in the engine with its commit or version and the SHA-256 of its
  download. It also gives the licence of each component and the place of its source.
- The pack leaves out `.github/` and `AGENTS.md` of the fork.
