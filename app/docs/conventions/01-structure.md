# Structure

- `Sources/HighballKit` is the library with the bottles, engines, recipes, stores and reports. New
  logic goes here, with its test in `Tests/HighballKitTests`.
- `Sources/HighballApp` is the SwiftUI application. It calls `HighballKit` and has no logic of its
  own beyond the views.
- `Sources/highball` is the command line tool over the same library.
- `CompatCheck/` is the Swift package that reads `compat-data`. The application reads that data
  only through it.
- The module and folder names keep Highball's names, so a change from Highball still applies.
  Only the names a person sees, the bundle ids and the data folder are Tannin's.
