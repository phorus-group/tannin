# compat-data

[![GitHub license](https://img.shields.io/badge/license-CC0%201.0-blue.svg?style=flat)](LICENSE)

Install recipes and game compatibility data of Tannin.

### Table of contents

- [Folders](#folders)
- [Recipe](#recipe)
- [Game file](#game-file)
- [Checking](#checking)
- [Building and contributing](#building-and-contributing)
- [Authors and acknowledgment](#authors-and-acknowledgment)

## Folders

| Folder | Contents |
|---|---|
| `recipes/` | Install recipes |
| `games/` | Compatibility of each game |
| `reports/` | Player reports |
| `records/` | Test results |
| `anticheat/` | Anti-cheat of each game, from Are We Anti-Cheat Yet, under the [MIT licence](anticheat/LICENSE) |
| `schema/` | JSON schemas |
| `scripts/` | Scripts that update the data |

## Recipe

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

See [recipe.schema.json](schema/recipe.schema.json) for all the fields.

## Game file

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

## Checking

```bash
swift run --package-path app/CompatCheck compat-check compat-data
python3 -m unittest discover -s compat-data/scripts/tests
```

## Building and contributing

See [Contributing guidelines](../CONTRIBUTING.md) and [the conventions](docs/conventions/).

## Authors and acknowledgment

Based on the data of [highball-db](https://github.com/gauthierpiarrette/highball-db) and Are We
Anti-Cheat Yet. Maintained by the [Phorus Group](https://phorus.group) team.
