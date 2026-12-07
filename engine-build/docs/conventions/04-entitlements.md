# Entitlements

## Rules

- `bundle.json` has the engine's identifier, `app.tannin.engine`, and its entitlements.
- The entitlements list of the x86_64 engine is empty and the Hardened Runtime is off. The engine is
  not notarised and runs under Rosetta, where Apple's signing rule for arm64 code does not apply.
- An entitlement is added only with the source that requires it, written in the pull request.
- The release publishes `bundle.json` and the SHA-1 of the signing certificate.
