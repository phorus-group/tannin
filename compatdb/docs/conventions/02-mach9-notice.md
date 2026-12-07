# Mach9 notice

The zlib licence of Mach9 says "Altered source versions must be plainly marked as such, and must not
be misrepresented as being the original software" and "This notice may not be removed or altered
from any source distribution".

- `LICENSE.mach9` is Mach9's `LICENSE` and is never changed.
- `LICENSE` is the zlib notice of phorus group for its own changes.
- Every file changed by phorus group is listed below with the date and what changed. A file that is
  not listed is Mach9's file as it was at commit `1081db4`.

| File | Date | Change |
|---|---|---|
| `Cargo.toml` | 2026-12-07 | Mach9's root `Cargo.toml` with only the two `compatdb` crates as members and their dependencies |
| `Cargo.lock` | 2026-12-07 | Mach9's `Cargo.lock` with the packages of the removed members taken out by Cargo |
