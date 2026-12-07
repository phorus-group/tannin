# Owner steps

Steps that need a person with owner rights, an account, a password or full Xcode. Each one has the
exact command where a command exists. They are in the order of the milestones of the
implementation plan.

## Milestone 1

### Check the name

Run the USPTO and EUIPO searches for "tannin" in classes 9 and 41 before the organisation is
created. The two name searches of the plan disagreed on live US marks, and neither could read an
official register.

- https://tmsearch.uspto.gov/search/search-information
- https://euipo.europa.eu/eSearch/

### Create the organisation and the repository

GitHub creates an organisation only on the web, at https://github.com/account/organizations/new.
Name it `tannin-app`, on the free plan.

Then, from this Mac, with `gh` signed in as an owner of the organisation:

```bash
cd /Users/irios/Documents/projects/tannin
gh repo create tannin-app/tannin --public --source=. --remote=origin --push
gh api -X PUT repos/tannin-app/tannin/environments/production
```

### Slack channels, variables and secrets

Create three Slack channels for tannin, for failures, releases and vulnerabilities, invite the
phorus group bot, and set their ids:

```bash
gh variable set SLACK_FAILURE_CHANNEL --repo tannin-app/tannin --body "<failures channel id>"
gh variable set SLACK_RELEASES_CHANNEL --repo tannin-app/tannin --body "<releases channel id>"
gh variable set SLACK_VULNERABILITIES_CHANNEL --repo tannin-app/tannin --body "<vulnerabilities channel id>"
gh variable set CI_ASSISTANT_ADMIN_USERS --org tannin-app --visibility all --body "<github logins>"
gh variable set CI_ASSISTANT_BANNED_USERS --org tannin-app --visibility all --body ""
gh secret set SLACK_BOT_TOKEN --org tannin-app --visibility all
gh secret set CLAUDE_CODE_OAUTH_TOKEN --org tannin-app --visibility all
gh secret set CI_ASSISTANT_PRIVATE_KEY --org tannin-app --visibility all < <path to the App's .pem>
```

`gh secret set` without `--body` asks for the value, so the value is not written to the shell
history.

### Installed applications

- Install the CI assistant GitHub App, id `3210197`, on `tannin-app`.
- Install Renovate on `tannin`.
- Connect Codecov to `tannin`, then `gh secret set CODECOV_TOKEN --repo tannin-app/tannin`.

### Organisation settings

In the organisation's Actions settings, set "Require approval for all external contributors".

### Branch protection and the first green check

The required status has to exist once before it can be required, so a pull request runs first:

```bash
cd /Users/irios/Documents/projects/tannin
git switch -c feat/first-check
git commit --allow-empty -m "Run the default workflow once"
git push -u origin feat/first-check
gh pr create --repo tannin-app/tannin --title "Run the default workflow once" --body ""
gh pr checks --watch
```

When "Enforce all checks" is green, close the pull request without merging and protect `main`:

```bash
gh pr close feat/first-check --delete-branch
gh api -X PUT repos/tannin-app/tannin/branches/main/protection --input - <<'EOF'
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
