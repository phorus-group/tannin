import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent
source = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else root.parent / "design" / "copy.md"
target = root / "Sources" / "TanninApp" / "Copy.swift"
prototype = root.parent / "design" / "prototype" / "Sources" / "TanninPrototype" / "Copy.swift"

screen = ""
entries = []
notes = {}
for line in source.read_text().splitlines():
    if line.startswith("## "):
        screen = line[3:].strip()
        continue
    m = re.match(r"^\| `([^`]+)` \| (.*) \|$", line)
    if m:
        entries.append((m.group(1), screen, m.group(2).strip().replace("\\|", "|")))
    elif screen and line.strip() and not line.startswith("|") and screen not in notes:
        notes[screen] = line.strip()

if not entries:
    sys.exit("no copy entries in " + str(source))


def swift(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def typographic(text):
    text = text.replace("\\", "\\\\")
    text = re.sub(r'"([^"]*)"', r"\\u{201C}\1\\u{201D}", text)
    text = re.sub(r"(?<=[A-Za-z])'(?=[A-Za-z])", r"\\u{2019}", text)
    return '"' + text.replace('"', '\\"') + '"'


out = ["import Foundation", "", "let copyCatalog: [String: String] = ["]
for key, _, text in entries:
    out.append(f"    {swift(key)}: {typographic(text)},")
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

proto = prototype.read_text()
head = proto[: proto.index("let copyCatalog: [CopyEntry] = [")]
end = "let copyNotes" if "let copyNotes" in proto else "let copyCatalog"
tail = proto[proto.index("\n]\n", proto.index(end)) + 3 :]
body = ["let copyCatalog: [CopyEntry] = ["]
last = None
for key, screen, text in entries:
    if last is not None and screen != last:
        body.append("")
    body.append(f"    e({swift(key)}, {swift(screen)}, {swift(text)}),")
    last = screen
body.append("]")
body.append("")
body.append("let copyNotes: [String: String] = [")
for screen, note in notes.items():
    body.append(f"    {swift(screen)}: {swift(note)},")
body.append("]")
prototype.write_text(head + "\n".join(body) + "\n" + tail)
print(f"{len(entries)} keys written to {target.relative_to(root)}")
