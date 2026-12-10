import argparse
import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent
parser = argparse.ArgumentParser()
parser.add_argument("source", nargs="?", type=pathlib.Path, default=root.parent / "design" / "copy.md")
parser.add_argument("--copyright", action="store_true")
args = parser.parse_args()
source = args.source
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
    elif screen and line.strip() and not line.startswith("|"):
        notes[screen] = notes[screen] + "\n\n" + line.strip() if screen in notes else line.strip()

if not entries:
    sys.exit("no copy entries in " + str(source))

if args.copyright:
    copyright_text = next((text for key, _, text in entries if key == "about.copyright"), "")
    if not copyright_text:
        sys.exit("missing about.copyright in " + str(source))
    print(copyright_text)
    sys.exit(0)


def swift(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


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
