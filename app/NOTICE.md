# Notice

Tannin's application is a modified version of Highball, by the Highball authors, from
https://github.com/gauthierpiarrette/highball at commit `5b3f78f`. Highball is under the GNU
General Public License version 3, and so is this modified version, in [LICENSE](LICENSE).

Phorus Group changed Highball from 2026-12-07 on. The history of this repository keeps every
Highball commit with its author, and every later commit names its change and its date.

## Parts of the bundle from other projects

| Part of `Tannin.app` | Project | Licence | Licence text in `Tannin.app` |
|---|---|---|---|
| `Contents/Frameworks/Sparkle.framework` | [Sparkle](https://github.com/sparkle-project/Sparkle) | MIT, with the licences of the code Sparkle includes | `Contents/Resources/licenses/Sparkle-LICENSE` |
| `Contents/Resources/tools/cabextract` | [cabextract](https://www.cabextract.org.uk), built from its source by `spike/tools/build-cabextract.sh` | GPL 3.0 or later | `Contents/Resources/tools/cabextract.LICENSE` |
| The recipes and game files in `Contents/Resources` | `compat-data` of the tannin repository, from [highball-db](https://github.com/gauthierpiarrette/highball-db) | CC0 1.0 | `Contents/Resources/licenses/compat-data-LICENSE` |
| `Contents/Helpers/tannin`, the command line tool | [swift-argument-parser](https://github.com/apple/swift-argument-parser), built into it | Apache 2.0 | `Contents/Resources/licenses/swift-argument-parser-LICENSE` |
| `Contents/Helpers/WineLoader.app` | Wine's `loader/main.c`, changed by Phorus Group in `spike/wineloader/main.c` | LGPL 2.1 or later | `Contents/Resources/licenses/WineLoader-LICENSE` |

`Contents/Resources/licenses/NOTICE.md` is this file, and `tannin-NOTICE.md` beside it is the
`NOTICE.md` of the tannin repository, with every project Tannin is built on. `Contents/Resources/Credits.html` has the text of the About window.
`Scripts/check-licences.sh` stops the build when a part of the bundle has no licence text.

The engine that the application installs is a separate download, with its own licence texts in
`share/licenses/` and its source on the release page, as `engine-build/README.md` describes.
