# Free products as test objects

How each free product was installed and run for the records in
`compat-data/records/free-products/`. Each product was downloaded from its GitHub release and
copied from its disk image to a folder of test applications, here `~/Applications/tannin-tests/`.

| Product | Release | Download | Engine inside |
|---|---|---|---|
| frankea Whisky fork | `app-v3.10.5` | `gh release download app-v3.10.5 -R frankea/Whisky -p 'Whisky-3.10.5.dmg'` | None |
| Highball | `v0.10.29` | `gh release download v0.10.29 -R gauthierpiarrette/highball -p 'Highball.dmg'` | None |
| Corkscrew | `v1.0.4` | `gh release download v1.0.4 -R prateek-srivastav/corkscrew -p 'Corkscrew-1.0.4.dmg*'`, then `shasum -a 256 -c Corkscrew-1.0.4.dmg.sha256` | `Contents/Resources/EnginePack/corkscrew-engine-26.3.0-8.tar.xz`, x86_64 |
| Mach9 | `v0.6.0` | `gh release download v0.6.0 -R athei/mach9 -p 'Mach9.dmg'` | `Contents/Resources/wine`, arm64 |
| hadron | `v0.4.1` | `gh release download v0.4.1 -R Broyojo/hadron -p 'Hadron-0.4.1.dmg'` | `Contents/SharedSupport/runtime` |

Copy the application out of each disk image:

```bash
mp=$(hdiutil attach -nobrowse -readonly -noautoopen Mach9.dmg | tail -1 | awk -F'\t' '{print $NF}')
ditto "$mp/Mach9.app" ~/Applications/tannin-tests/Mach9.app
hdiutil detach "$mp"
```

## Steam client run

The product's own Wine runs the Windows Steam installer in a new prefix, from Terminal:

```bash
export WINEPREFIX="$PWD/prefixes/<product>" WINEDEBUG=-all
"$bindir/wineboot" -i
"$bindir/wine" SteamSetup.exe /S
"$bindir/wine" "$WINEPREFIX/drive_c/Program Files (x86)/Steam/steam.exe"
```

`$bindir` is `Mach9.app/Contents/Resources/wine/bin` for Mach9, and
`corkscrew-engine-26.3.0-8/runtime/winecx-26.3.0/bin` of the unpacked engine pack for Corkscrew.
The run waits for `steamwebhelper.exe` and takes a screenshot. The client's logs are copied from
`Steam/logs/`.

This method starts the engine without the product's own Steam steps. A product that adds steps
around the client, such as Corkscrew's web helper wrapper, is measured without them, and its
record names that as the cause.

The Whisky fork and Highball have no engine inside the application, and hadron runs games through
the Mac Steam client, which needs a sign-in. Their runs need the application opened and used by a
person.

The game list runs and the CrossOver column are not part of these records. The game list is not
written yet, and the CrossOver runs were stopped by the owner on 2026-12-07.
