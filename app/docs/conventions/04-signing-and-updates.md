# Signing and updates

| Item | Value |
|---|---|
| Bundle id | `app.tannin.Tannin`, and `app.tannin.WineLoader` for the loader helper |
| Signing | The self-signed certificate of the secret `MAC_SIGNING_CERTIFICATE`, Hardened Runtime off, through `mac-sign-action` |
| Update feed | `https://github.com/phorus-group/tannin/releases/latest/download/appcast.xml` |
| Feed key | The EdDSA public key in `SPARKLE_PUBLIC_KEY` at build time, and the private key in the secret `SPARKLE_PRIVATE_KEY` |
| Who keeps the keys | Two people keep an offline copy of the certificate and of the private Sparkle key |
