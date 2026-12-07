# Anti-cheat

tannin runs games that have no anti-cheat, and games whose anti-cheat runs in the game process
without a kernel driver, as Wine runs them.

## Rules

- No change hides Wine from an anti-cheat system, changes an anti-cheat file or fakes the reply of
  an anti-cheat system.
- No setting, switch or per-game entry turns on such a change.
- No anti-cheat driver is loaded, and no code tries to load one.
- Windows games with kernel-level anti-cheat are not supported, because Vanguard and Easy Anti-Cheat
  cannot run on the Mac without a bypass or the vendor's yes. The application marks them as not
  supported before a download, and `compat-data` carries no recipe, setting or test for them.
- Tests of online games use store accounts that the testers accept to risk, because Valve's support
  page says "VAC bans are permanent".

A pull request that breaks one of these rules is closed, whatever else it fixes.
