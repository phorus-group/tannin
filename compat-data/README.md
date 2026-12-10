# compat-data

[![GitHub license](https://img.shields.io/badge/license-CC0%201.0-blue.svg?style=flat)](LICENSE)

The data Tannin uses to install store clients and run games: install recipes, per-game files, test
records and reports, as JSON with a schema.

### Table of contents

- [Folders](#folders)
- [Recipe](#recipe)
- [Game file](#game-file)
- [Reports](#reports)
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
| `records/` | Test results of Tannin and of the free products | CC0 1.0 |
| `anticheat/` | `anticheat.json` from Are We Anti-Cheat Yet | MIT, in [anticheat/LICENSE](anticheat/LICENSE) |
| `schema/` | The JSON schema of recipes and game files | CC0 1.0 |
| `scripts/` | The report and highball-db scripts of the workflow `player-reports.yml`, with their tests | CC0 1.0 |

`recipes/`, `games/`, `reports/` and `anticheat/` were first copied from `recipes/`, `db/games/`,
`db/reports/` and `db/anticheat.json` of
[highball-db](https://github.com/gauthierpiarrette/highball-db) at commit `a2a71d5`.
`highball-db-commit.txt` has the commit they are synced to now. Copied recipes have a `provenance`
field with their source file, and game files keep the `provenance` they had in highball-db.
highball-db's `db/derived/` was not copied because it is licensed under the ODbL.

`scripts/sync_highball.py` copies what highball-db changed after the commit in
`highball-db-commit.txt` and then writes the new commit to that file. [Reports](#reports) says how it
merges game files.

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
  "lastVerified": { "date": "2026-08-24", "engine": "x64-sikarugir10.0_6-r0", "macos": "14.6", "chip": "Apple M1 Pro" }
}
```

## Game file

A game file has an `id` equal to its file name, a `title`, a `status` and a `provenance` that says
where its values come from. The game page of the app shows `lastVerified`, the date of the last
test, with `verified.chip` when the file has it. The example is the start of
`games/half-life-2.json`.

```json
{
  "id": "half-life-2",
  "title": "Half-Life 2",
  "status": "community",
  "steam_appid": 220,
  "renderer": "wined3d",
  "provenance": "Reported in highball#122, Apple M1, macOS 27, DXVK: playable, ..."
}
```

## Reports

`reports/<game id>.jsonl` has one line per report. A line with `source`, such as the one below,
comes from an issue of this repository and `source` is its link. A line without `source` comes from
highball-db, and `issue` is the number of a highball-db issue.

```json
{"issue": 3, "source": "https://github.com/phorus-group/tannin/issues/3", "date": "2026-12-10T09:12:00Z", "title": "Counter-Strike 2", "game_id": "counter-strike-2", "resolved_via": "appid+body-label+title-prefix", "steam_appid": "730", "rating": "4", "renderer": "dxmt", "chip": "Apple M4", "macos": "27.2.1", "model_identifier": null, "engine": "x64-r21", "version": "2026.12.1", "settings": null, "notes": null, "session": null, "issues": null, "ingested_by": "workflow"}
```

`scripts/ingest_reports.py` writes the lines from the open issues with the label `report`. It reads
the game from a line `game_id: <id>` in the issue, the Steam app id, the Game or launcher field or
the issue title, and leaves a field it cannot read as `null`. An issue whose game matches no game
file gets the label `report-no-game` and one comment. Each run reads these issues again, adds the
ones that now match a game file and removes their label. `scripts/sync_highball.py` takes each
field of a game file that highball-db changed, unless this folder changed the same field, and
prints the fields it kept. Both run every day in `player-reports.yml`.

```bash
python3 compat-data/scripts/ingest_reports.py issues.json compat-data result.json
python3 compat-data/scripts/sync_highball.py ../highball-db compat-data
python3 -m unittest discover -s compat-data/scripts/tests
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
