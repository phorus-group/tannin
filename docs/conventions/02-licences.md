# Licences

Each folder has its own `LICENSE`, listed in [01-repositories.md](01-repositories.md).

## Rules

- Code moves from one folder to another only when the licences of both folders allow it. GPL 3.0
  code never moves into `engine-build`, `compatdb` or `compat-data`.
- A copied file keeps its copyright and licence notice, and is marked as changed when Phorus Group
  changes it. The zlib licence of Mach9's code says "Altered source versions must be plainly marked
  as such".
- Each changed LGPL file has a notice with the date of the change.
- Code from a repository without a licence is read for facts only and never copied. winecx-gptk,
  Sikarugir, the Gcenx Wine builds, Bottles `programs` and Lutris installers are such repositories.
- Files from `highball-db/db/derived/` stay out, because they are ODbL 1.0.
- Microsoft runtimes and fonts, D3DMetal and the Metal Shader Converter stay out of the repository
  and out of every release. The application downloads Microsoft files on the user's Mac, as
  winetricks does, and imports D3DMetal only from the user's own download.
- Files of the CrossOver application, its tools, its install recipes and its per-game settings
  database are never copied. The CodeWeavers changes to Wine come from CodeWeavers' public source
  archive, which is LGPL.
- Every engine release puts the exact source of every LGPL binary, the licence texts and the list
  of changed files with their dates on the same release page as the binary.
- The product name and the folder names use no Apple mark. They also leave out the words Mac,
  Rosetta, Metal, CrossOver, Wine, Whisky, Steam and Proton, which Tannin uses only to say what it
  works with.
