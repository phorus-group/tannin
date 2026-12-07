# compat-data

[![GitHub license](https://img.shields.io/badge/license-CC0%201.0-blue.svg?style=flat)](LICENSE)

The data tannin uses to install store clients and run games: install recipes, per-game files, test
records and reports, as JSON with a schema.

### Table of contents

- [Folders](#folders)
- [Recipe](#recipe)
- [Game file](#game-file)
- [Adding a record](#adding-a-record)
- [Checking](#checking)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

## Folders

| Folder | What is in it | Licence |
|---|---|---|
| `recipes/` | Install recipes for store clients (`launchers/`), games (`games/`) and fixes (`tweaks/`) | CC0 1.0 |
| `games/` | One file per game, with its renderer, known issues and anti-cheat | CC0 1.0 |
| `reports/` | Player reports per game, one JSON object per line | CC0 1.0 |
| `records/` | Test results of tannin and of the free products | CC0 1.0 |
| `anticheat/` | `anticheat.json` from Are We Anti-Cheat Yet | MIT, in [anticheat/LICENSE](anticheat/LICENSE) |
| `schema/` | The JSON schema of recipes and game files | CC0 1.0 |

`recipes/`, `games/`, `reports/` and `anticheat/` were copied from
[highball-db](https://github.com/gauthierpiarrette/highball-db) at commit `a2a71d5`. Each copied
recipe has a `provenance` field that names its source file. Each game file keeps the `provenance` of
highball-db. Nothing was copied from `db/derived/`, which is ODbL.

## Recipe

A recipe has an `id` equal to its file name, a `kind`, a `title` and `steps`. It has a source, a
`lastVerified` object or a `provenance` text. The step types are in
[recipe.schema.json](schema/recipe.schema.json).

```json
{
  "id": "steam",
  "kind": "launcher",
  "title": "Steam",
  "steps": [
    { "type": "installer", "url": "https://cdn.akamai.steamstatic.com/client/installer/SteamSetup.exe", "arguments": ["/S"], "label": "SteamSetup" }
  ],
  "lastVerified": { "date": "2026-12-07", "engine": "tannin-engine-x86_64", "macos": "27.0.1", "chip": "Apple M2 Pro" }
}
```

## Game file

A game file has an `id` equal to its file name, a `title`, a `status` and a `provenance` that says
where its values come from. The example is the start of `games/half-life-2.json`.

```json
{
  "id": "half-life-2",
  "title": "Half-Life 2",
  "status": "community",
  "steam_appid": 220,
  "renderer": "wined3d",
  "provenance": "Reported by HasAks38 (highball#122, 2026-09-16), Apple M1, macOS 27, ..."
}
```

## Adding a record

A test result goes in `records/<source>/<name>-<date>.json`, with the chip, the macOS build, the
engine version, the recipe version, the date, the result of each check and the log.

## Checking

```bash
swift run --package-path app/CompatCheck compat-check compat-data
```

It refuses a file that is not JSON, a recipe or game file that does not match the format, a value
without its source, and any file from `db/derived/`.

## Building and contributing

See [Contributing guidelines](../CONTRIBUTING.md) and [the conventions](docs/conventions/).

## Authors and acknowledgment

The copied data is by the contributors of highball-db and of Are We Anti-Cheat Yet. Developed and
maintained by the [Phorus Group](https://phorus.group) team.
