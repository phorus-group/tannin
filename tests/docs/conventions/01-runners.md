# Runners

- Scripts that start Wine run on Phorus Group's own Macs through `launchd`, from a checkout of the
  newest release tag. No GitHub Actions runner runs on these Macs, because a pull request to a
  public repository could run its code there.
- Hosted runners run each script with `--dry-run` only, in the `tests` job of `.github/workflows/default.yml`.
- Every script has a `--dry-run` that checks its arguments and the recipes without starting Wine.
- Wine runs with `winedbg.exe=d` and with a limit on the number of processes, and the script stops
  the prefix with `wineserver -k` when the limit is reached.
