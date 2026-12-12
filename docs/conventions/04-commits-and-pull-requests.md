# Commits and pull requests

## Rules

- Work reaches `main` through pull requests from branches named `feat/<topic>` or `fix/<topic>`.
- A pull request merges when "Enforce all checks" passes. A pull request that starts no `default.yml`
  run, as in [05-ci-and-releases.md](05-ci-and-releases.md), is merged by an admin.
- A commit title is a plain imperative sentence under about 70 characters, such as "Add the Steam
  recipe". No prefix such as `feat:`, no ticket number, no version in the title.
- A commit body, when there is one, says why the change was made. It does not list the changed
  files.
- A bug fix comes with the test that reproduces the bug.
- One pull request changes one thing. A change to two folders is one pull request when one folder
  needs the other, such as a new field in `app/CompatCheck` and the data that uses it.
