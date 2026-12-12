# design

UI design of Tannin.

| Path | Contents |
|---|---|
| `flows.md` | User flows |
| `screens.md` | Windows, screens and states |
| `copy.md` | Texts |
| `tokens.md`, `tokens-tables.md` | Layout, type and colours |
| `screenshots/` | Every screen in light and dark mode |
| `prototype/` | SwiftUI prototype |

## Running the prototype

```bash
cd prototype
swift run TanninPrototype
```

After a change in `Copy.swift` or `Tokens.swift`, update the documents and screenshots:

```bash
.build/debug/TanninPrototype --write-docs ..
.build/debug/TanninPrototype --snapshot ../screenshots
```

## Authors and acknowledgment

Developed and maintained by the [Phorus Group](https://phorus.group) team.
