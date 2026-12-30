#!/usr/bin/env python3
"""Draws the badges at the top of the README: python3 docs/badges.py. They are files here, since shields.io can't read the
score of a private repository. It needs aihealth, and its Blood grammar in ~/blood-grammar or on $PYTHONPATH."""
import json, os, subprocess, sys
from html import escape
from pathlib import Path

root = Path(__file__).resolve().parent.parent
COLOURS = {"brightgreen": "#3c8527", "yellow": "#8f6a00", "red": "#b83a2a"}

# Of letters in Verdana at 11 pixels, where they are far from 6.8.
WIDTHS = {"i": 3, "l": 3, "t": 4.3, " ": 3.9, ".": 4, "w": 9, "m": 10.7}


def scan(*options):
    env = dict(os.environ)
    env.setdefault("PYTHONPATH", str(Path.home() / "blood-grammar"))
    return subprocess.run(["aihealth", "scan", *options], cwd=root, env=env, check=True, stdout=subprocess.PIPE, text=True).stdout


def draw(name, label, message, colour):
    left, right = (round(sum(WIDTHS.get(letter, 6.8) for letter in text)) + 12 for text in (label, message))
    text = "".join(
        f'<text x="{x}" y="14" textLength="{width - 12}">{escape(said)}</text>'
        for x, width, said in ((left / 2, left, label), (left + right / 2, right, message))
    )
    (root / "docs/img" / f"{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{left + right}" height="20" role="img" aria-label="{escape(label)}: {escape(message)}">'
        f'<clipPath id="r"><rect width="{left + right}" height="20" rx="3"/></clipPath>'
        f'<g clip-path="url(#r)"><rect width="{left}" height="20" fill="#444"/><rect x="{left}" width="{right}" height="20" fill="{colour}"/></g>'
        f'<g fill="#fff" text-anchor="middle" font-family="Verdana,DejaVu Sans,sans-serif" font-size="11">{text}</g></svg>\n'
    )


# Without the grammar, the score would silently be that of the few files in other languages.
if ".blood" not in scan("."):
    sys.exit("aihealth didn't score any .blood file: is its Blood grammar there?")
health = json.loads(scan(".", "--format", "badge"))
draw("aihealth", "aihealth", health["message"], COLOURS.get(health["color"], "#666"))
draw("claude", "made with", "Claude", "#b3532f")
print(f"aihealth {health['message']}")
