# Repositories

tannin is kept in the GitHub organisation `tannin-app`, in these repositories.

| Repository | What it has | Licence |
|---|---|---|
| `tannin` | phorus group's own code, in the folders below | One per folder |
| `wine` | Fork of upstream Wine with its history, the CodeWeavers changes and phorus group's commits | LGPL 2.1 or later |
| `mesa` | Fork of Mesa for phorus group's KosmicKrisp commits | MIT for the core, each file's own licence otherwise |
| `dxmt` | Fork of DXMT, with Mullion's history on a branch `mullion` | LGPL 2.1 or later, MIT for tags up to v0.80 |
| `vkd3d-proton` | Fork of vkd3d-proton | LGPL 2.1 |
| `homebrew-tap` | The cask of the application | MIT |

The folders of `tannin`.

| Folder | What goes in it | Licence |
|---|---|---|
| `app` | The Mac application and the `CompatCheck` Swift package that reads `compat-data` | GPL 3.0 |
| `engine-build` | Build scripts of the engine, `pins.json`, the bundle layout, the entitlements list and the source pack script | LGPL 2.1 or later |
| `compatdb` | The per-process rule library from Mach9's code | zlib |
| `compat-data` | Install recipes, per-game files, test records, the game and Mac lists, the JSON schema | CC0 1.0, and `compat-data/anticheat/` MIT |
| `tests` | Scripts for phorus group's test Macs and the `CheckFeatureSupport` program | GPL 3.0 |
| Root files, `.github/`, `docs/` | Repository files, workflows and conventions | Apache 2.0 |

## Rules

- Code that phorus group writes for tannin goes in a folder of `tannin`, never in a new repository.
- An upstream project that tannin uses unchanged, such as DXVK, MoltenVK, FEX or Wine Mono, is a
  pin with its commit or release and SHA-256 in `engine-build/pins.json`.
- When phorus group changes the code of an upstream project, that project gets its own fork
  repository, with the branches `upstream` and `main` as in the forks above.
- A fork keeps upstream's tree unchanged apart from phorus group's commits. Fork files of phorus
  group go under `.github/` and `AGENTS.md`, outside upstream's paths.
- The Homebrew tap stays in its own repository, because `brew tap tannin-app/tap` finds a tap by
  the name `homebrew-tap`.
