| Token | Light | Dark | Use |
|---|---|---|---|
| `accent` | `#7A2E3A` | `#F0A3AC` | Links, selection, focus ring, the icon of the selected sidebar row |
| `accentFill` | `#7A2E3A` | `#9E3B4A` | Fill of the primary button |
| `onAccent` | `#FFFFFF` | `#FFFFFF` | Text and symbols on accentFill |
| `surface` | `#F6F5F4` | `#1C1B1C` | Window content background |
| `surfaceRaised` | `#FFFFFF` | `#2A2829` | Cards, sheets, the log view |
| `sidebar` | `#EDEBEA` | `#242223` | Sidebar background |
| `separator` | `#DAD6D4` | `#3D3A3B` | Card borders and dividers |
| `textPrimary` | `#1D1B1C` | `#F2F0F0` | Titles and body text |
| `textSecondary` | `#5E5759` | `#B4ADAF` | Second lines, captions, hints |
| `statusWorks` | `#1B6E31` | `#6FD58A` | Works |
| `statusIssues` | `#7F5300` | `#F2BE5C` | Works with problems |
| `statusFails` | `#A8261E` | `#FF8A80` | Does not run, not supported, errors |
| `statusUntested` | `#585D63` | `#AEB3BA` | Not tested yet |
| `statusInfo` | `#1F5FA8` | `#8CBDF5` | Running, downloading, information banners |


Contrast of each text colour on each background it is used on, by the WCAG formula. The HIG
specifies 4.5:1 for text up to 17 pt and 3:1 from 18 pt. [Apple HIG on accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)

| Text | Background | Light | Dark |
|---|---|---|---|
| `textPrimary` | `surface` | 15.7:1 | 15.1:1 |
| `textPrimary` | `surfaceRaised` | 17.1:1 | 12.9:1 |
| `textPrimary` | `sidebar` | 14.4:1 | 13.9:1 |
| `textSecondary` | `surface` | 6.5:1 | 7.8:1 |
| `textSecondary` | `surfaceRaised` | 7.0:1 | 6.7:1 |
| `textSecondary` | `sidebar` | 5.9:1 | 7.2:1 |
| `accent` | `surface` | 8.5:1 | 8.6:1 |
| `accent` | `surfaceRaised` | 9.2:1 | 7.3:1 |
| `accent` | `sidebar` | 7.8:1 | 7.9:1 |
| `onAccent` | `accentFill` | 9.2:1 | 6.6:1 |
| `statusWorks` | `surfaceRaised` | 6.3:1 | 8.1:1 |
| `statusIssues` | `surfaceRaised` | 6.7:1 | 8.6:1 |
| `statusFails` | `surfaceRaised` | 7.1:1 | 6.4:1 |
| `statusUntested` | `surfaceRaised` | 6.6:1 | 6.9:1 |
| `statusInfo` | `surfaceRaised` | 6.4:1 | 7.5:1 |
| `statusWorks` | `surface` | 5.8:1 | 9.5:1 |
| `statusIssues` | `surface` | 6.1:1 | 10.1:1 |
| `statusFails` | `surface` | 6.5:1 | 7.5:1 |
| `statusUntested` | `surface` | 6.1:1 | 8.1:1 |
| `statusInfo` | `surface` | 5.9:1 | 8.8:1 |
| `statusWorks` | badge fill on `surfaceRaised` | 5.2:1 | 6.0:1 |
| `statusWorks` | badge fill on `surface` | 4.7:1 | 7.1:1 |
| `statusIssues` | badge fill on `surfaceRaised` | 5.4:1 | 6.2:1 |
| `statusIssues` | badge fill on `surface` | 5.0:1 | 7.4:1 |
| `statusFails` | badge fill on `surfaceRaised` | 5.6:1 | 5.0:1 |
| `statusFails` | badge fill on `surface` | 5.2:1 | 5.9:1 |
| `statusUntested` | badge fill on `surfaceRaised` | 5.4:1 | 5.3:1 |
| `statusUntested` | badge fill on `surface` | 5.0:1 | 6.2:1 |
| `statusInfo` | badge fill on `surfaceRaised` | 5.3:1 | 5.6:1 |
| `statusInfo` | badge fill on `surface` | 4.8:1 | 6.6:1 |


| Token | Value | Use |
|---|---|---|
| `Space.xxs` | 2 pt | Between a badge symbol and its text |
| `Space.xs` | 4 pt | Between a title and its second line |
| `Space.s` | 8 pt | Between controls in a row, inside badges |
| `Space.m` | 12 pt | Between rows of a card |
| `Space.l` | 16 pt | Card padding, between cards, between columns of the games grid |
| `Space.xl` | 24 pt | Content margin of the window, between sections, between rows of the games grid |
| `Space.xxl` | 32 pt | Above a page title, empty state margins |
| `Space.xxxl` | 48 pt | Top margin of setup pages |


| Token | Value | Use |
|---|---|---|
| `Radius.s` | 4 pt | Progress bars, small tags |
| `Radius.m` | 8 pt | Buttons, covers in lists |
| `Radius.field` | 6 pt | Text fields and pop-up menus |
| `Radius.l` | 12 pt | Cards, covers in the grid, sheets |
| `Radius.pill` | full | Status badges, filter chips |
| `Stroke.hairline` | 1 pt | Card borders, dividers |
| `Stroke.focus` | 3 pt | Keyboard focus ring around covers and cards |


| Token | Value | Use |
|---|---|---|
| `TypeStyle.largeTitle` | SF Pro 26 bold | Game name on the game page, setup page titles |
| `TypeStyle.title` | SF Pro 17 semibold | Page titles in the main window |
| `TypeStyle.headline` | SF Pro 13 semibold | Card titles, cover titles, section headers |
| `TypeStyle.body` | SF Pro 13 regular | All running text |
| `TypeStyle.callout` | SF Pro 12 regular | Second lines, status text in cards |
| `TypeStyle.caption` | SF Pro 10 regular | Dates, sizes, the version line |
| `TypeStyle.mono` | SF Mono 12 regular | Log text, paths, versions |
| `TypeStyle.bannerSymbol` | SF Pro 15 regular | Symbols of banners and settings panes |
| `TypeStyle.rowSymbol` | SF Pro 16 regular | Symbols of sidebar rows and check rows |


| Token | Value | Use |
|---|---|---|
| `Size.windowMin` | 900 x 600 pt | Smallest main window |
| `Size.windowDefault` | 1100 x 720 pt | Main window at first start |
| `Size.setupWindow` | 640 x 520 pt | Setup window, not resizable |
| `Size.sidebarWidth` | 220 pt | Sidebar width |
| `Size.coverWidth x coverHeight` | 150 x 225 pt | Cover in the games grid, 2:3 as Steam's library art |
| `Size.heroCover` | 180 x 270 pt | Cover on the game page |
| `Size.iconSmall` | 16 pt | Symbols inside rows and badges |
| `Size.iconMedium` | 24 pt | Symbols in banners and cards |
| `Size.iconLarge` | 48 pt | Symbols in empty states |
| `Size.appIconSetup` | 96 pt | App icon on setup pages |
| `Size.buttonHeight` | 28 pt | Regular button |
| `Size.buttonHeightLarge` | 36 pt | Primary button of a page, such as Play |
| `Size.progressHeight` | 6 pt | Progress bar |
| `Size.sheetWidth` | 560 pt | Sheets |
| `Size.sheetWidthWide` | 600 pt | Add game sheet |
| `Size.sheetWidthLog` | 720 pt | Log sheet |
| `Size.sheetWidthSmall` | 420 pt | New bottle sheet |
| `Size.sheetListHeight` | 360 pt | Smallest height of the list in a details sheet |
| `Size.labelColumn` | 150 pt | Label column of a label and value row |
| `Size.sideColumn` | 300 pt | Details card beside the cards of the game page |
| `Size.inlineProgress` | 320 pt | Progress bar inside a page or banner |
| `Size.searchField` | 220 pt | Search field in the toolbar |
| `Size.toolbarHeight` | 50 pt | Toolbar of the main window |
| `Size.fieldHeight` | 22 pt | Text fields and pop-up menus |
| `Size.stepMarker` | 24 pt | Numbered circle of a step list |
| `Size.statusDot` | 6 pt | Running dot in the sidebar |
| `Size.listCover` | 40 x 60 pt | Cover in a list row of Add game |
| `Size.logHeight` | 220 pt | Visible part of the log in the log sheet |
| `Size.alertWidth` | 300 pt | Delete bottle alert |
| `Size.tourCard` | 320 pt | Card of a quick tour step |
| `Size.chartHeight` | 160 pt | Frame rate chart in the calibration sheet |
| `Size.helpWidth` | 280 pt | Widest text of a help popover |


| Token | Duration | Use |
|---|---|---|
| `Motion.fast` | 120 ms, ease out | Hover and press on covers and buttons |
| `Motion.standard` | 200 ms, ease out | Badge and banner changes, a step of setup sliding in |
| `Motion.slow` | 350 ms, ease out | A sheet with a progress page, the setup done check mark |
