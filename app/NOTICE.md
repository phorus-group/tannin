# Notice

tannin's application is a modified version of Highball, by Gauthier Piarrette and the Highball
contributors, from https://github.com/gauthierpiarrette/highball at commit `5b3f78f`. Highball is
under the GNU General Public License version 3, and so is this modified version, in
[LICENSE](LICENSE).

Phorus Group changed Highball from 2026-12-07 on. The history of this repository keeps every
Highball commit with its author, and every later commit names its change and its date.

## Parts of the bundle from other projects

| Part of `Tannin.app` | Project | Licence | Licence text in `Tannin.app` |
|---|---|---|---|
| `Contents/Frameworks/Sparkle.framework` | [Sparkle](https://github.com/sparkle-project/Sparkle), by Andy Matuschak and the Sparkle contributors | MIT, with the licences of the code Sparkle includes | `Contents/Resources/licenses/Sparkle-LICENSE` |
| `Contents/Resources/tools/cabextract` | [cabextract](https://www.cabextract.org.uk), by Stuart Caie, built from its source by `spike/tools/build-cabextract.sh` | GPL 3.0 or later | `Contents/Resources/tools/cabextract.LICENSE` |
| The recipes and game files in `Contents/Resources` | `compat-data` of the tannin repository, from [highball-db](https://github.com/gauthierpiarrette/highball-db) | CC0 1.0 | `Contents/Resources/licenses/compat-data-LICENSE` |

The command line tool `tannin` is built with
[swift-argument-parser](https://github.com/apple/swift-argument-parser) by Apple, under the Apache
License 2.0.

The engine that the application installs is a separate download, with its own licence texts in
`share/licenses/` and its source on the release page, as `engine-build/README.md` describes.
