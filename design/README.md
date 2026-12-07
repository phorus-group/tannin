# tannin design

The UI design of tannin, with enough detail to build each screen from it.

| Path | Contents |
|---|---|
| `flows.md` | The ten user flows as ordered steps, each step naming a screen state |
| `screens.md` | Every window, screen and state, with its content, buttons, keyboard keys and data source, the menu bar and the accessibility rules |
| `copy.md` | Every label, message, button and VoiceOver label, by key. Generated from the prototype |
| `tokens.md` | Layout, type, colour, light and dark mode, motion, the app icon and accessibility |
| `tokens-tables.md` | The token values and the contrast table. Generated from the prototype |
| `screenshots/` | Every state in light and dark mode, `<id>-light.png` and `<id>-dark.png`, the app icon at 1024, and `index.md` |
| `research/` | Screenshots of the apps looked at, the Apple HIG pages used, and `README.md` with what each one shows |
| `prototype/` | The SwiftUI package that draws every screen |
| `log.md` | What was done and decided, in order |

## Running the prototype

Needs macOS 14 or later and the Command Line Tools.

```
cd prototype
swift build
swift run TanninPrototype
```

The gallery window lists every state by flow. A click on a state shows it, and the buttons in the
screen go to the next state of the flow. Buttons that would open Steam, Finder or a browser do
nothing in the prototype.

```
.build/debug/TanninPrototype --snapshot ../screenshots
.build/debug/TanninPrototype --snapshot ../screenshots --only game.ready
.build/debug/TanninPrototype --write-docs ..
```

`--snapshot` renders every state, or one, to PNG in light and dark mode. `--write-docs` writes
`copy.md`, `tokens-tables.md` and `screenshots/index.md` from the source. Change copy in
`Copy.swift` and tokens in `Tokens.swift`, then run both commands.

## For the builder

- The ids in `flows.md` and `screens.md` are the ids of the screenshots and of the gallery.
- `Tokens.swift` and `Copy.swift` can be copied into the app as they are.
- The other prototype files draw the screens with plain shapes so they render offscreen. The app
  uses the real controls: `NavigationSplitView`, `Toggle`, `Picker`, `Menu`, `.sheet`, `.alert`,
  `Settings`, and `ProgressView`.
- Lines marked `ASSUMPTION:` in `flows.md` and `screens.md` need a check against the real engine
  and Steam before the screen is final.

## Licence

The design and the prototype are under the Apache License 2.0 of the repository root. The
screenshots in `research/` show other applications and are the property of their owners.

## Authors and acknowledgment

Developed and maintained by the [Phorus Group](https://phorus.group) team.
