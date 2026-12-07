# Source pack

## Rules

- Every release with an engine has the output of `make sources` on the same release page.
- `make sources` writes the Wine and DXMT source at the built commits and their changes and commits
  since the upstream tag. It also writes each changed file with its date and the licence texts.
- `make sources` copies the pinned source archive of every other LGPL or GPL component of the engine
  and of `Tannin.app`. A component with `"in_app": true` in `pins.json` is in `Tannin.app`.
- `SOURCES.md` gives each component in the engine with its commit or version and the SHA-256 of its
  download. It also gives the licence of each component and the place of its source.
- The pack leaves out `.github/` and `AGENTS.md` of the fork.
