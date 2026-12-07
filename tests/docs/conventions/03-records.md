# Records

- `daily.sh` writes one record per store client to `compat-data/records/daily/<recipe>-<date>.json`,
  in the format of `compat-data/docs/conventions/03-records.md`.
- The log in a record is the end of the Wine log, with the home folder written as `~`.
- With `--publish`, the records go to `tannin` in a pull request, and a failed check also opens an
  issue with the label `daily-failure`.
