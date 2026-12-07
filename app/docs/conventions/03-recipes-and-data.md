# Recipes and data

- The application loads a recipe or game file of `compat-data` only when the types of the
  `CompatData` library of `CompatCheck/` decode it and it has a source, `lastVerified` or
  `provenance`. The application's own types then read the fields it uses.
- A field the application needs is added to the schema of `compat-data` and to `CompatData` in the
  same change.
