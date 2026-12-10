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

### Create the repository

Tannin is kept in the organisation `phorus-group`. From this Mac, with `gh` signed in as an owner
of the organisation:

```bash
cd "$PROJECTS"/tannin
gh repo create phorus-group/tannin --public --source=. --remote=origin --push
gh api -X PUT repos/phorus-group/tannin/environments/production
```

### Slack channels, variables and secrets

Create three Slack channels for Tannin, for failures, releases and vulnerabilities, invite the
Phorus Group bot, and set their ids:

```bash
gh variable set SLACK_FAILURE_CHANNEL --repo phorus-group/tannin --body "<failures channel id>"
gh variable set SLACK_RELEASES_CHANNEL --repo phorus-group/tannin --body "<releases channel id>"
gh variable set SLACK_VULNERABILITIES_CHANNEL --repo phorus-group/tannin --body "<vulnerabilities channel id>"
gh variable set CI_ASSISTANT_ADMIN_USERS --org phorus-group --visibility all --body "<github logins>"
gh variable set CI_ASSISTANT_BANNED_USERS --org phorus-group --visibility all --body ""
gh secret set SLACK_BOT_TOKEN --org phorus-group --visibility all
gh secret set CLAUDE_CODE_OAUTH_TOKEN --org phorus-group --visibility all
gh secret set CI_ASSISTANT_PRIVATE_KEY --org phorus-group --visibility all < <path to the App's .pem>
```

`gh secret set` without `--body` asks for the value, so the value is not written to the shell
history.

### Installed applications

- Install the CI assistant GitHub App, id `3210197`, on `phorus-group`.
- Install Renovate on `tannin`.
- Connect Codecov to `tannin`, then `gh secret set CODECOV_TOKEN --repo phorus-group/tannin`.

### Organisation settings

In the organisation's Actions settings, set "Require approval for all external contributors".

### Branch protection and the first green check

The required status has to exist once before it can be required, so a pull request runs first:

```bash
cd "$PROJECTS"/tannin
git switch -c feat/first-check
git commit --allow-empty -m "Run the default workflow once"
git push -u origin feat/first-check
gh pr create --repo phorus-group/tannin --title "Run the default workflow once" --body ""
gh pr checks --watch
```

When "Enforce all checks" is green, close the pull request without merging and protect `main`:

```bash
gh pr close feat/first-check --delete-branch
gh api -X PUT repos/phorus-group/tannin/branches/main/protection --input - <<'EOF'
{
  "required_status_checks": { "strict": false, "checks": [{ "context": "Enforce all checks" }] },
  "enforce_admins": false,
  "required_pull_request_reviews": null,
  "restrictions": null
}
EOF
```

This green run is the check of milestone 1.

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

Create the public repository `phorus-group/wine` on GitHub, empty, then push every branch from this
Mac:

```bash
cd "$PROJECTS"/tannin-forks/wine
git remote add origin git@github.com:phorus-group/wine.git
git push origin main upstream codeweavers/26.3.0
gh repo edit phorus-group/wine --default-branch main
```

Set the Slack and CI assistant variables and secrets of milestone 1 on `wine` as well, or as
organisation values.

### Workflows of Phorus Group

Push the branch with `mac.c.make.yml` and `mac.engine.make.yml` and open its pull request:

```bash
cd "$PROJECTS"/tannin-forks/phorus-workflows
git push -u origin tannin-mac-workflows
gh pr create --repo phorus-group/workflows --base main --head tannin-mac-workflows --title "Add macOS workflows for C builds and the Wine engine" --body ""
```

The callers use `@main`. The tannin and wine workflows run only after this pull request is merged.

### Action repositories

```bash
for name in make-build-action mac-sign-action; do
  cd "$PROJECTS"/tannin-forks/$name
  gh repo create phorus-group/$name --public --source=. --remote=origin --push
done
```

### Signing certificate

The certificate "Tannin Code Signing" was made on 2026-12-09 and its SHA-1,
`E4A3BD8BEB15FB0AF94C9D413C88A1198D1B0B01`, is in the "Installing" section of `README.md`. The `.p12`
is base64 in the login keychain, service `tannin-github-actions`, account `MAC_SIGNING_CERTIFICATE`,
and its password under account `MAC_SIGNING_PASSWORD`. These commands pipe the values from the
keychain into GitHub, without a file or the shell history in between:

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

### Second Mac account check

On a second macOS account of a Mac with macOS 27, download the engine of the release, open it once,
allow it with Open Anyway, and write down each prompt. Then install the Windows Steam client in it
by the steps of `tests/products.md` and sign in with a test account.

## Milestone 4

### Workflows and action repositories

The branch `tannin-mac-workflows` of `tannin-forks/phorus-workflows` now also has
`mac.lib.cargo.yml`, `mac.data.swift.yml`, `mac.app.swift.yml`, `mac.tap.brew.yml` and
`vulnerability.fs.yml`. The push and pull request of milestone 3 carry them.

```bash
for name in cargo-test-action swift-build-action swift-test-action sparkle-appcast-action homebrew-cask-bump-action; do
  cd "$PROJECTS"/tannin-forks/$name
  gh repo create phorus-group/$name --public --source=. --remote=origin --push
done
```

### Repository homebrew-tap

```bash
cd "$PROJECTS"/tannin-forks/homebrew-tap
gh repo create phorus-group/homebrew-tap --public --source=. --remote=origin --push
gh api -X PATCH repos/phorus-group/homebrew-tap -f allow_auto_merge=true
```

Protect `main` with the required status "Enforce all checks" in the same way as `tannin`. The
install test of the tap fails until the first release, because the cask has zeros as version and
SHA-256 until then.

Make a fine-grained token that can write contents and pull requests of `phorus-group/homebrew-tap`
only, and set it:

```bash
gh secret set HOMEBREW_TAP_TOKEN --repo phorus-group/tannin --env production
```

### Sparkle keys

The key pair was made on 2026-12-09 with Sparkle's `generate_keys --account tannin`. Sparkle's
`sign_update --account tannin` reads the private key from the login keychain. For GitHub the private
key is also under service `tannin-github-actions`, account `SPARKLE_PRIVATE_KEY`, and the public key
under account `SPARKLE_PUBLIC_KEY`:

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

On a release, the `app` job of `default.yml` waits for `engine-build` and writes the engine manifest
of `Tannin.app` from the engine archive of the release and its line in `SHA256SUMS`.
`app/spike/engine-manifest.json`, with zeros as its SHA-256, is only for builds outside a release,
and `make-app.sh` refuses it on a release.

### Check with a friend

After the first release, a friend with a Mac and without Terminal knowledge installs Tannin with
`brew install --cask tannin` or from the disk image, signs in to Steam and joins a session with the
owner on Windows. Write down each step that needed help.

## Milestone 5

### Workflows

The branch `tannin-mac-workflows` of `tannin-forks/phorus-workflows` also has `mac.e2e.wine.yml`,
`upstream-watch.yml` and the `runs-on` input of `ci-assistant.yml`. The push and pull request of
milestone 3 carry them.

### Daily run on a test Mac

On the test Mac, with a test account of
[tests/docs/conventions/02-test-accounts.md](../tests/docs/conventions/02-test-accounts.md):

```bash
git clone https://github.com/phorus-group/tannin.git ~/tannin-daily
gh auth login --with-token < <fine-grained token file>
gh label create daily-failure --repo phorus-group/tannin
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

`phorus-group/dxmt` and `phorus-group/mesa` are Phorus Group's own forks, and nothing from them is sent
upstream. Their commits have no AI attribution trailer. Code changes in the forks are allowed,
because the ban in DXMT's `AGENTS.md` is on code for contributions to upstream DXMT. A change sent
to DXMT or Mesa upstream follows that project's own `AGENTS.md`.

```bash
for name in dxmt mesa; do
  cd "$PROJECTS"/tannin-forks/$name
  gh repo create phorus-group/$name --public --source=. --remote=origin
  git push origin main upstream
  gh repo edit phorus-group/$name --default-branch main
done
cd "$PROJECTS"/tannin-forks/dxmt
git push origin mullion
```

The `main` of the `wine` fork has one more commit since milestone 3, the compatdb hooks copied from
Mach9. The push of milestone 3 carries it.

### Meson action and workflow

```bash
cd "$PROJECTS"/tannin-forks/meson-build-action
gh repo create phorus-group/meson-build-action --public --source=. --remote=origin --push
```

The branch `tannin-mac-workflows` of `tannin-forks/phorus-workflows` also has `mac.c.meson.yml`,
which the `dxmt` and `mesa` forks call. The push and pull request of milestone 3 carry it.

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

### Repository wine, arm64 branch

```bash
cd "$PROJECTS"/tannin-forks/wine
git push origin arm64
```

### Decision on the arm64 entitlement

The project will stay on free Apple developer access.
