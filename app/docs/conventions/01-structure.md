# Structure

- `Sources/TanninKit` is the library with the bottles, engines, recipes, stores and reports. New
  logic goes here, with its test in `Tests/TanninKitTests`.
- `Sources/TanninApp` is the SwiftUI application, built to `../design/`. It calls `TanninKit` and
  has no logic of its own beyond the views and the state they show.
- `Sources/TanninApp/Copy.swift` has every word the application shows. `Scripts/copy-from-design.py`
  writes it from `../design/copy.md`, and the file is never edited by hand.
- `Sources/tannin` is the command line tool over the same library.
- `CompatCheck/` is the Swift package that reads `compat-data`. The application reads that data
  only through it.
