import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent
source = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else root.parent / "design" / "copy.md"
target = root / "Sources" / "TanninApp" / "Copy.swift"

screen = ""
entries = []
for line in source.read_text().splitlines():
    if line.startswith("## "):
        screen = line[3:].strip()
        continue
    m = re.match(r"^\| `([^`]+)` \| (.*) \|$", line)
    if m:
        entries.append((m.group(1), screen, m.group(2)))

entries += [
    ("menu.checkUpdates", "Menu bar", "Check for updates"),
    ("menu.game", "Menu bar", "Game"),
    ("settings.general.iconFrame", "Settings, General", "Show a tannin frame around the icons of Windows programs"),
    ("settings.general.iconFrame.hint", "Settings, General", "The frame shows in the Dock and the app switcher, so you can tell a Windows program from a Mac app. It applies the next time a program starts."),
]

if not entries:
    sys.exit("no copy entries in " + str(source))


def swift(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


out = ["import Foundation", "", "let copyCatalog: [String: String] = ["]
for key, _, text in entries:
    out.append(f"    {swift(key)}: {swift(text)},")
out += [
    "]",
    "",
    "func T(_ key: String, _ args: CVarArg...) -> String {",
    "    guard let text = copyCatalog[key] else { fatalError(\"Missing copy key \\(key)\") }",
    "    return args.isEmpty ? text : String(format: text, arguments: args)",
    "}",
    "",
]
target.write_text("\n".join(out))
print(f"{len(entries)} keys written to {target.relative_to(root)}")
