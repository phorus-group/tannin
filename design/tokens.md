# Visual design

The values of every token, with their use and the contrast of each text colour, are in
`tokens-tables.md`. That file is written by the prototype from
`prototype/Sources/TanninPrototype/Tokens.swift`, so the tables and the screenshots use the same
values. The implementation copies `Tokens.swift` and uses the token names in every view, never a
number or a hex value.

## Layout

- The main window has a sidebar of `Size.sidebarWidth` and a content area with a margin of
  `Space.xl`. Pages scroll inside the content area, the toolbar stays.
- Content is cards of `surfaceRaised` with a `Stroke.hairline` border of `separator`, corner
  `Radius.l` and padding `Space.l`, on `surface`. Cards are `Space.l` apart.
- The games grid uses covers of `Size.coverWidth` x `Size.coverHeight`, 2:3 like Steam's library
  art, with `Space.l` between columns and `Space.xl` between rows. The number of columns follows
  the window width.
- The game page puts the cover at `Size.heroCover` next to the name and the actions. The cards
  under it are a wide column and a `Size.sideColumn` column for Details.
- Setup pages have one column with `Space.xxxl` at the top and the buttons at the bottom edge.
- Banners span the content width above the page content.

## Type

The system font in the system text styles, listed as `TypeStyle` in `tokens-tables.md`. The
sizes are the macOS defaults, so they grow with the text size setting. Names of games and page
titles are `largeTitle` or `title`, running text is `body`, second lines are `callout`, and
dates and sizes are `caption`. Logs, paths and versions are `mono`.

## Colour

- One accent, a wine red, from the name. tannin is the part of wine that gives it colour and
  grip. `accent` is used for links, selection, focus and the selected sidebar symbol, and
  `accentFill` for the one primary button of a page.
- Neutrals are warm greys, so the accent does not look like an error colour next to them.
- Five status colours, each paired with a symbol and a word. Status colour is used for the badge
  text, a tint of `0.14` of it for the badge fill, and the banner border and symbol.
- `statusFails` is a red that is not the accent red. In the contrast table it stays above 5:1 on
  every background, so it is safe for small text.
- Covers without store art use a gradient of one hue taken from the game id, from a medium tone at
  the top left to a dark tone at the bottom right, with the name in white at the bottom.

## Light and dark mode

Every colour token has a light and a dark value, and the app follows the system appearance.
Dark values are lighter tints of the same hue, because the saturated light values lose contrast
on dark grey. Every screenshot exists as `-light.png` and `-dark.png`.

## Motion

| Use | Token |
|---|---|
| Hover and press of buttons and covers | `Motion.fast` |
| A banner appears, a setup page changes, a sheet opens | `Motion.standard` |
| Progress bar movement | `Motion.slow` |

Everything uses ease out. With Reduce Motion on, `Motion.animation` returns no animation and
changes happen at once. Progress bars still update their value. The prototype shows still states
and does not animate, so the durations were not tried on screen.

## App icon

![App icon](screenshots/appicon-1024.png)

A drop of wine in cream on a wine red rounded square, with a play triangle inside the drop. The
drop is the name, and the triangle says the app is for playing games. The background is a
vertical gradient from `#9A3B49` to `#4A1620`, the drop a gradient from `#F7E3D4` to `#E9B9A3`,
and the triangle `#6E2433`. These are the icon's own colours and are not used elsewhere in the
app.

For Icon Composer the icon is two layers, the background and the drop with its triangle, so
macOS can make the dark, clear and tinted versions from them. The mono version is the drop and
triangle in one colour. The prototype draws the icon as SwiftUI shapes in `Components.swift`
(`AppIcon`, `DropShape`, `PlayTriangle`), and `screenshots/appicon-1024.png` is a 1024 pt render
for the first export. Missing info: the icon was not built in Icon Composer, because only the
Command Line Tools are installed on this Mac.

## Accessibility

- Contrast. Every text and background pair in `tokens-tables.md` is at least 4.5:1 in light
  and dark, the HIG level for text up to 17 pt. This includes status text on the badge fill.
  White cover text on generated covers was not measured, because the gradient differs per game.
- Colour is never the only signal. Status has a symbol and a word, and errors have a symbol and
  a title.
- Keyboard. The shortcuts are in the menu bar table of `screens.md`. Every control can be reached
  with Tab when Keyboard navigation is on in System Settings. Focus is drawn as a
  `Stroke.focus` ring in `accent` around covers and cards.
- VoiceOver. The labels are the `ax.*` keys of `copy.md`, and `screens.md` lists which element
  uses which label.
- Reduce Motion, Increase Contrast and the text size are described in the accessibility section of
  `screens.md`.
