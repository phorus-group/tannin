# Format

- Recipes and game files follow `schema/recipe.schema.json` and `schema/game.schema.json`, and the
  `CompatData` library of `app/CompatCheck` reads them with the same rules.
- A change to the format changes the schema, `CompatData` and a fixture of
  `app/CompatCheck/Tests/fixtures` in the same commit.
- `id` is the file name without `.json`.
