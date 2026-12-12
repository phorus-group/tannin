# Owner steps

Steps that need a person with owner rights, an account or a password. Each one has the
exact command where a command exists. They are in the order of the milestones of the
implementation plan.

`PROJECTS` in the commands is the folder with the `tannin` repository and the `tannin-forks`
folder side by side. From the `tannin` repository, `export PROJECTS="$(cd .. && pwd)"` sets it.

## Milestone 1

### Check the name

Run the USPTO and EUIPO searches for "Tannin" in classes 9 and 41 before the organisation is
created. The two name searches of the plan disagreed on live US marks, and neither could read an
official register.

- https://tmsearch.uspto.gov/search/search-information
- https://euipo.europa.eu/eSearch/

### Repository and its settings

`phorus-group/tannin` is public, with the environment `production`. It has the repository settings,
labels and organisation ruleset of the other `phorus-group` repositories, the labels `report` and
`daily-failure`, and the repository ruleset "Enforced Check" that requires the status "Enforce all
checks" on `main`, as `kt-platform` has.

Tannin posts to the Slack channels of the other Phorus Group projects, whose ids the workflows
name as the other `phorus-group` repositories do. `SLACK_BOT_TOKEN`, `CLAUDE_CODE_OAUTH_TOKEN`,
`CI_ASSISTANT_PRIVATE_KEY`, `CODECOV_TOKEN`, `CI_ASSISTANT_ADMIN_USERS` and
`CI_ASSISTANT_BANNED_USERS` are organisation values of `phorus-group` that every repository sees.

### Installed applications

In the organisation settings under GitHub Apps, check that the CI assistant App, id `3210197`,
Renovate and Codecov have access to `tannin`, `wine`, `dxmt`, `mesa` and `homebrew-tap`, and add
the repositories where they are missing.

### Lists of games and computers

Send the game list of the owner and the friends, and each friend's Mac. For each game, its name and
the store it is bought in. For each Mac, the model, the chip, the macOS version, and whether an
employer manages it. The lists leave out the names of people. The builder adds the Direct3D version
and the anti-cheat system of each game, and writes both lists into `compat-data/lists/`.

### CrossOver reference results

Stopped by the owner on 2026-12-07: "srop trying to run crossover, i dont have a license". The
CrossOver 26.3 record per game is not made.

## Milestone 2

### Steam client runs that need a person

The frankea Whisky fork and Highball bring no Wine inside the application, and Hadron runs games
through the Mac Steam client. For each, first install the application from its disk image in
`tannin-forks/products` into `~/Applications/tannin-tests/`, as `tests/products.md` shows, then open
it, let it set up its engine, install the Windows Steam client through it, and write down whether the
sign-in window appears. Hadron needs a Steam sign-in with an account the tester agrees to risk.
Add each result to `compat-data/records/free-products/steam-2026-12-07.json`.

The game list runs of each product wait for the game list of milestone 1.

## Milestone 3

### Repository wine

`phorus-group/wine` has the branches `main`, `upstream`, `codeweavers/26.3.0` and `arm64`.

### Workflows and actions of Phorus Group

The macOS workflows are in `.github/workflows/` of the repositories that use them, and the
actions they call are repositories of `phorus-group`: `make-build-action`, `meson-build-action`, `swift-build-action`,
`swift-test-action`, `cargo-test-action`, `mac-sign-action`, `sparkle-appcast-action` and
`homebrew-cask-bump-action`.

### Signing certificate

The certificate "Tannin Code Signing" was made on 2026-12-09 and its SHA-1,
`E4A3BD8BEB15FB0AF94C9D413C88A1198D1B0B01`, is in the "Installing" section of `README.md`. The `.p12`
is base64 in the login keychain, service `tannin-github-actions`, account `MAC_SIGNING_CERTIFICATE`,
and its password under account `MAC_SIGNING_PASSWORD`. Both are secrets of the environment
`production` of `tannin`. These commands set them again from the keychain, without a file or the
shell history in between:

```bash
security find-generic-password -s tannin-github-actions -a MAC_SIGNING_CERTIFICATE -w \
  | gh secret set MAC_SIGNING_CERTIFICATE --repo phorus-group/tannin --env production
security find-generic-password -s tannin-github-actions -a MAC_SIGNING_PASSWORD -w \
  | gh secret set MAC_SIGNING_PASSWORD --repo phorus-group/tannin --env production
```

A new certificate would change every release's designated requirement. Keep a backup of both values
outside the Mac.

### First release

Run "Draft Release" in the Actions tab of `tannin`, check the draft, and publish it. Publishing runs
the `engine-build` job with its publish step. The run settles whether one Intel runner builds the
engine in its disk and time limits, and whether `wineboot` runs on a hosted runner.

### Release files of the engine parts

The engine job downloads the toolchain, Wine and DXMT from release files. A new release of a part
goes in this order, because Wine is built against the toolchain release and DXMT against the
toolchain and Wine releases that the fork names in `.github/build-inputs.json`.

- Toolchain: run "Draft Release" in the Actions tab of `phorus-group/wine-macos-toolchain`, check the
  draft and publish it. Publishing runs "Release Build", which builds for x86_64 and arm64 the
  pieces whose inputs changed since the previous release, copies the other pieces from it, and
  uploads the pieces, the manifests `toolchain-<arch>.json` and `SHA256SUMS`.
- Wine: the same two steps in `phorus-group/wine` on `main`. One release has both files, x86_64
  from `main` and arm64 from the `arm64` commit in the fork's `.github/build-inputs.json`.
- DXMT: the same two steps in `phorus-group/dxmt`.
- Renovate opens a pull request in `tannin` for each new release. The `tag` and `commit` of
  `wine-arm64` in `engine-build/pins.json` are set by hand to the Wine release tag and the arm64
  commit in the release's `release.json`.

```bash
gh workflow run draft-release.yml --repo phorus-group/wine-macos-toolchain --ref main
gh release list --repo phorus-group/wine-macos-toolchain
gh release edit <tag> --repo phorus-group/wine-macos-toolchain --draft=false
```

### Second Mac account check

On a second macOS account of a Mac with macOS 27, download the engine of the release, open it once,
allow it with Open Anyway, and write down each prompt. Then install the Windows Steam client in it
by the steps of `tests/products.md` and sign in with a test account.

## Milestone 4

### Repository homebrew-tap

`phorus-group/homebrew-tap` allows auto-merge and has the same ruleset "Enforced Check" as
`tannin`, with its status "tap / Enforce all checks". The
install test of the tap fails until the first release, because the cask has zeros as version and
SHA-256 until then.

The release opens the tap's pull request with a token of the CI assistant GitHub App, made from
`CI_ASSISTANT_PRIVATE_KEY` for `homebrew-tap` only. The App needs write access to contents and pull
requests of `phorus-group/homebrew-tap` in the organisation's GitHub App settings.

### Sparkle keys

The key pair was made on 2026-12-09 with Sparkle's `generate_keys --account tannin`. Sparkle's
`sign_update --account tannin` reads the private key from the login keychain. For GitHub the private
key is also under service `tannin-github-actions`, account `SPARKLE_PRIVATE_KEY`, and the public key
under account `SPARKLE_PUBLIC_KEY`. The private key is a secret of the environment `production` of
`tannin` and the public key a repository variable. These commands set them again:

```bash
security find-generic-password -s tannin-github-actions -a SPARKLE_PRIVATE_KEY -w \
  | gh secret set SPARKLE_PRIVATE_KEY --repo phorus-group/tannin --env production
gh variable set SPARKLE_PUBLIC_KEY --repo phorus-group/tannin \
  --body "$(security find-generic-password -s tannin-github-actions -a SPARKLE_PUBLIC_KEY -w)"
```

Keep a backup of the private key outside the Mac. Without it no update can be signed, and installed
copies stop updating. Without `SPARKLE_PUBLIC_KEY` in the application, `generate_appcast` writes no
signature and Sparkle refuses every update.

### Engine manifest of the application

On a release, the `app` job of `default.yml` waits for the publish jobs of both engines and writes
the x86_64 and arm64 engine manifests of `Tannin.app` from the URL and SHA-256 of each engine archive
of the release.
`app/spike/engine-manifest.json`, with zeros as its SHA-256, is only for builds outside a release,
and `make-app.sh` refuses it on a release.

### Check with a friend

After the first release, a friend with a Mac and without Terminal knowledge installs Tannin with
`brew install --cask tannin` or from the disk image, signs in to Steam and joins a session with the
owner on Windows. Write down each step that needed help.

## Milestone 5

### Daily run on a test Mac

On the test Mac, with a test account of
[tests/docs/conventions/02-test-accounts.md](../tests/docs/conventions/02-test-accounts.md):

```bash
git clone https://github.com/phorus-group/tannin.git ~/tannin-daily
gh auth login --with-token < <fine-grained token file>
cp ~/tannin-daily/tests/app.tannin.daily.plist ~/Library/LaunchAgents/
launchctl bootstrap "gui/$(id -u)" ~/Library/LaunchAgents/app.tannin.daily.plist
```

The token can write contents, pull requests and issues of `phorus-group/tannin` only. The job needs a
published release with an engine archive.

### First merge of a Wine release

```bash
cd "$PROJECTS"/tannin-forks/wine
git fetch winehq tag <newest wine tag>
git switch -c merge/<newest wine tag> main
git merge --no-ff <newest wine tag>
git push origin merge/<newest wine tag>
gh pr create --repo phorus-group/wine --base main --head merge/<newest wine tag> --title "Merge <newest wine tag>"
```

The merge commit lists its conflicts and fixes.

### Checks after a week

- The Monday job of `upstream-watch.yml` opened one issue per upstream, and a second run opened none.
- The daily job wrote a pull request with records in `compat-data/records/daily/`.
- An installed older release of Tannin updated itself through Sparkle.

## Milestone 6

### Command Line Tools for brew audit

`brew audit --cask` refuses to run on this Mac with "Your Command Line Tools (CLT) does not support
macOS 27". Installing them needs an administrator password:

```bash
sudo rm -rf /Library/Developer/CommandLineTools
sudo xcode-select --install
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
brew audit --cask --strict "$PROJECTS"/tannin-forks/homebrew-tap/Casks/tannin.rb
```

### Repositories dxmt and mesa

`phorus-group/dxmt` and `phorus-group/mesa` are Phorus Group's own forks, with the branches `main`
and `upstream`, and `mullion` for `dxmt`. Nothing from them is sent upstream. Phorus Group's commits in
them have no AI attribution trailer. Code changes in the forks are allowed, because the ban in DXMT's
`AGENTS.md` is on code for contributions to upstream DXMT. A change sent to DXMT or Mesa upstream
follows that project's own `AGENTS.md`. DXMT's own `ci.yml` workflow is disabled in the fork,
because it uses an action outside the organisation's allowed actions.

### D3DMetal comparison

`tests/layers.sh` measures wined3d and DXMT. The D3DMetal row needs the owner's own copy of
D3DMetal on a test Mac.

## Milestone 7

### Game check in the arm64 engine

The milestone check needs a 64-bit game of the list in the arm64 engine, and the games need a
store account. Install a 64-bit game of the list with a test account, start it in the arm64
engine, and check that `ps -o flags= -p <pid>` of its Wine process does not have `0x20000`
set. The Windows Steam installer, `SteamSetup.exe`, is 32-bit and uses the x86_64 engine through
Rosetta.

### Decision on the arm64 entitlement

The project will stay on free Apple developer access.
