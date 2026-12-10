#!/usr/bin/env python3
"""Write the tables of web/shortcuts.html from ShortcutMap.swift.

    python3 scripts/shortcuts-page.py          rewrite the page (make site runs this)
    python3 scripts/shortcuts-page.py --check  exit 1 if the page is stale

Only the part between the two `shortcuts:` comments is generated; the rest of
the page is edited by hand. ShortcutMapPageTests in DootCore checks the result
against the map itself, so a change this parser misses still fails `make test`.
"""
import html
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MAP = ROOT / "packages/DootCore/Sources/DootCore/ShortcutMap.swift"
PAGE = ROOT / "web/shortcuts.html"
START, END = "<!-- shortcuts:start -->", "<!-- shortcuts:end -->"
CAPTURE = "⌥Space"  # the default hotkey (apps/Doot/Sources/Doot/Settings.swift)
RENAME = {"This window": "The shortcuts window"}  # the app's wording is about its own window
STR = r'"((?:[^"\\]|\\.)*)"'


def groups(src):
    anywhere = re.search(r"\(\$0, " + STR + r"\)", src).group(1)
    out = [("Anywhere", [(CAPTURE, anywhere)])]
    for line in src[src.index("static let rest"):].splitlines():
        if m := re.search(r"g\(" + STR + r", \[", line):
            out.append((m.group(1), []))
        elif m := re.search(r"\(" + STR + ", " + STR + r"\)", line):
            out[-1][1].append((m.group(1), m.group(2)))
    return out


def keys(spec):
    """'⌘}  ⌘{' is two chords; in a chord, '↑ ↓' are two keys, and lowercase
    words or a dash are plain text ('⌫ at the start', '⌘1 – ⌘5')."""
    chords = []
    for chord in re.split(r" {2,}", spec):
        parts, words = [], []
        for tok in chord.split(" "):
            if tok == "–" or re.fullmatch(r"[a-z]+", tok):
                words.append(tok)
                continue
            if words:
                parts.append(f'<span class="note">{" ".join(words)}</span>')
                words = []
            parts.append(f"<kbd>{html.escape(tok, quote=False)}</kbd>")
        if words:
            parts.append(f'<span class="note">{" ".join(words)}</span>')
        chords.append(f'<span class="keys">{"".join(parts)}</span>')
    return f'<div class="chords">{"".join(chords)}</div>'


def render(gs):
    out = [START]
    for title, items in gs:
        out.append(f'<section>\n<h2 id="{re.sub(r"[^a-z]+", "-", title.lower()).strip("-")}">{html.escape(title)}</h2>')
        out.append(f'<table aria-labelledby="{re.sub(r"[^a-z]+", "-", title.lower()).strip("-")}">')
        for spec, action in items:
            action = RENAME.get(action, action)
            out.append(f'<tr><td>{keys(spec)}</td><th scope="row">{html.escape(action, quote=False)}</th></tr>')
        out.append("</table>\n</section>")
    out.append(END)
    return "\n".join(out)


def main():
    page = PAGE.read_text()
    head, rest = page.split(START, 1)
    _, tail = rest.split(END, 1)
    new = head + render(groups(MAP.read_text())) + tail
    if "--check" in sys.argv:
        if new != page:
            sys.exit("web/shortcuts.html is stale: run python3 scripts/shortcuts-page.py")
        print("web/shortcuts.html matches ShortcutMap.swift")
    elif new != page:
        PAGE.write_text(new)
        print("wrote web/shortcuts.html")


if __name__ == "__main__":
    main()
