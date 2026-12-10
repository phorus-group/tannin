# Contributing guidelines

There are two main ways to contribute to the project: submitting issues and submitting
fixes/changes/improvements via pull requests.

## Submitting issues

Both bug reports and feature requests are welcome.
Submit issues [here](https://github.com/tannin-app/tannin/issues).

* To say how a game runs, use the `Report a Result` button on the game page in Tannin, or the
  [game report form](https://github.com/tannin-app/tannin/issues/new?template=report.yml).
  A daily workflow adds the report to `compat-data` and closes the issue.
* Search for existing issues to avoid reporting duplicates.
* When submitting a bug report:
    * Test it against the most recently released version. It might have been already fixed.
    * Include the log the application saves, with the engine, recipe and game entry it names.
    * Explain what behavior you expected and what you got.
* When submitting a feature request:
    * Explain why you need the feature: what's your use-case.
    * Explaining the problem you face is more important than suggesting a solution.
      Report your problem even if you don't have any proposed solution.

## Submitting PRs

Submit PRs [here](https://github.com/tannin-app/tannin/pulls).
However, please keep in mind that maintainers will have to support the resulting code of the project,
so do familiarize yourself with the following guidelines.

* All development (both new features and bug fixes) is performed in the `main` branch.
    * Base PRs against the `main` branch.
    * Releases are published via GitHub Releases.
    * Releases use the date as version.
* If you make any code changes:
    * Follow the conventions in [docs/conventions/](docs/conventions/) and the `docs/conventions/`
      folder of each folder the change touches.
    * [Build the project](#building) to make sure it all works and passes the tests.
* If you fix a bug:
    * Write the test that reproduces the bug.
    * Fixes without tests are accepted only in exceptional circumstances if it can be shown that writing the
      corresponding test is too hard or otherwise impractical.
    * Fixes that, in addition to directly solving the bug, add a large piece of new functionality or change the existing one, will be considered as features.
* If you introduce any new features or change the existing behavior:
    * Comment on the existing issue if you want to work on it or create one beforehand.
      Ensure that the issue describes a problem and a solution that has received positive feedback.
      Propose a solution if there isn't any.
      PRs with new features, but without a corresponding issue with positive feedback about the proposed implementation are unlikely to
      be approved.
    * All new or modified features must come with tests.
    * [Contact the maintainers](#contacting-maintainers) to coordinate any big piece of work in advance.
* Drafts are used to demonstrate a prototype solution and discuss it with the community for further implementation.

## Building

Each folder builds on its own, from the root of the repository.

| Folder | Command |
|---|---|
| `app` | The build command of the application base, and `swift test --package-path app/CompatCheck` |
| `engine-build` | `make -C engine-build package` |
| `compatdb` | `cargo test --manifest-path compatdb/Cargo.toml` |
| `compat-data` | `swift run --package-path app/CompatCheck compat-check compat-data` and `python3 -m unittest discover -s compat-data/scripts/tests` |
| `tests` | `tests/<script> --dry-run` for each script |

The workflow files are checked with `actionlint`.

## Contacting maintainers

* If something cannot be done, is not convenient, or does not work: submit an [issue](#submitting-issues).
