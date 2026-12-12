# CI and releases

## Workflows

The jobs of `default.yml`, `vulnerability.yml`, `upstream-watch.yml` and `player-reports.yml` have
their own steps. GitHub lists every file of `.github/workflows` in the Actions tab, a reusable
workflow included, so this repository has no reusable workflow file of its own. The other files call
reusable workflows of `phorus-group/workflows` at `@main`, as in every Phorus Group repository.

| File | Trigger | What it does |
|---|---|---|
| `default.yml` | Pull request to `main`, push to `main`, published release, by hand | Lists the changed folders, runs the job of each changed folder, then one "Enforce all checks" |
| `ci-assistant.yml` | `/ci-assistant` comments, Mondays at 06:00 for cleanup, by hand with a run id | The CI assistant |
| `draft-release.yml` | By hand | Makes a draft release with a CalVer tag |
| `release-reminder.yml` | Mondays at 09:00 | Posts to Slack when unreleased commits wait |
| `vulnerability.yml` | Daily at 12:00 | Runs Trivy over the Swift and Cargo manifests |
| `upstream-watch.yml` | Mondays at 07:00 | Opens an issue for each new upstream release |
| `player-reports.yml` | Daily at 05:00, by hand | Adds the open game reports and the highball-db changes to `compat-data` in the pull request of branch `feat/player-reports`, then closes the issues whose reports are on `main` |

`default.yml` runs a folder job when its folder changed, or when a folder it depends on changed.

| Folder job | Also runs when this changes |
|---|---|
| `engine-build` | `compatdb` |
| `compatdb` | |
| `compat-data` | `app` |
| `app` | `compat-data` |
| `tests` | |

A pull request or push that changes only Markdown files, `docs/`, `design/`, `.claude/`, the
workflows, `.github/ISSUE_TEMPLATE/`, `.github/actionlint.yaml`, `CODEOWNERS`, `LICENSE` or
`renovate.json` does not start `default.yml`, through its `paths-ignore`, and an admin merges it
without "Enforce all checks". When other files change too, a change under `.github/` runs every
folder job except `engine-build`, which runs only when `engine-build` or `compatdb` changed, on a
run by hand and on a release. On a published release every folder job runs, with its `publish` job.

## Rules

- "Enforce all checks" is the one required status of `main`.
- Every job that builds, tests, signs or packages runs on a macOS runner. Jobs that only talk to
  GitHub or Slack run on `ubuntu-latest`.
- Shell steps use only options that BSD and GNU tools share, because the macOS runners have the BSD
  tools. `grep -P` and `sed 's/^./\U&/'` are GNU only.
- A folder job is named `<folder> / <job>`, such as `app / Unit tests`, and has no "Enforce all
  checks" of its own, because `default.yml` has one.
- Slack channel ids are written in the workflows as in the other `phorus-group` repositories: failures
  `C0AMP6VM0EB`, releases `C0AM8AEGJG7`, vulnerabilities `C0ANYU4RCTS`. Every workflow that runs on
  its own has `notify-start` and `notify-end` jobs, and a `ci-assistant` job that runs on failure with
  the thread of the failure message.

## Releases

One release covers the whole repository. A person runs "Draft Release", which makes a tag such as
`v2026.12.1-<short sha>`. Publishing the draft runs every folder job with its `publish` job, in the
environment `production`.

The application version is the tag without the `v` and the `-<short sha>`, such as `2026.12.1`.

The `engine-build` folder has its jobs twice, for x86_64 on `macos-26-intel` and for arm64 on
`xcode-27`. The publish jobs upload both engine archives, and the `app` publish job writes both
engine manifests from them. "Write the release checksums" runs last and uploads one `SHA256SUMS`
of every file of the release.

The engine job builds from the release files that `engine-build/pins.json` names: the release of
`phorus-group/wine-macos-toolchain`, and the Wine and DXMT releases of the forks. Each of those
repositories makes its release with its "Draft Release", and publishing it runs its "Release Build",
which uploads the files and `SHA256SUMS`. A fork release is named by the upstream version and the
CalVer, such as `11.23-2026.12.1-<short sha>`, and a toolchain release by the CalVer alone. Renovate
opens a pull request in this repository for each new toolchain or fork release.

## Secrets

| Name | Where | What it is |
|---|---|---|
| `SLACK_BOT_TOKEN` | Organisation | Slack bot token |
| `CLAUDE_CODE_OAUTH_TOKEN` | Organisation | Token of the CI assistant |
| `CI_ASSISTANT_PRIVATE_KEY` | Organisation | Private key of the CI assistant GitHub App, also used by the release for the tap pull request |
| `CODECOV_TOKEN` | Organisation | Codecov upload token |
| `MAC_SIGNING_CERTIFICATE`, `MAC_SIGNING_PASSWORD` | `tannin`, environment `production` | The self-signed certificate as a base64 `.p12`, and its password |
| `SPARKLE_PRIVATE_KEY` | `tannin`, environment `production` | The EdDSA private key of the update feed |

Signing uses no Apple Developer ID. The application and the engine are signed ad hoc or with the
self-signed certificate, with the Hardened Runtime off and without notarisation. Two people keep an
offline copy of the Sparkle private key, because without a Developer ID a lost key cannot be
replaced and users would install the next version by hand.

## Test computers

GitHub's pages recommend self-hosted runners for private repositories only, so Tannin registers
none. A Phorus Group test Mac runs `tests/daily.sh` from `launchd`, from a checkout of the newest
release tag, and opens a pull request with its results.
