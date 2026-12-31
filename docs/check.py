#!/usr/bin/env python3
"""Runs the commands in the README, the guide and the reference, and compares what they give with what is shown there. Also looks if
links lead somewhere, and if the reference has every tag, rule and page setting: python3 docs/check.py, with ./xfg or $XFG."""
import html, os, re, subprocess, sys, tempfile
from pathlib import Path

root = Path(__file__).resolve().parent.parent
xfg = Path(os.environ.get("XFG", root / "xfg")).resolve()
wrong = []


def run(command, folder):
    env = dict(os.environ, XFG_DB="xfg.db", PATH=f"{folder}:{os.environ['PATH']}")
    out = subprocess.run(command, shell=True, cwd=folder, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    return [re.sub(r"^\d+  \d{4}-\d\d-\d\d \d\d:\d\d", "NUMBER DATE", line) for line in out.stdout.rstrip("\n").split("\n")] if out.stdout.strip() else []


def compare(where, command, shown, got):
    shown = [re.sub(r"^\d+  \d{4}-\d\d-\d\d \d\d:\d\d", "NUMBER DATE", line) for line in shown]
    if shown != got:
        wrong.append("\n    ".join([f"{where}: {command}", "shown:", *shown, "now:", *got]))


def place():
    folder = tempfile.TemporaryDirectory()
    os.symlink(xfg, Path(folder.name) / "xfg")
    return folder


readme = (root / "README.md").read_text()
with place() as folder:
    blocks = re.findall(r"^```(\w*)\n(.*?)^```$", readme, re.S | re.M)
    scripts = [at for at, (kind, _) in enumerate(blocks) if kind == "sh"][:3]
    for name, at in zip(["the first example", "the example with kinds"], scripts):
        compare("README", name, blocks[at + 1][1].rstrip("\n").split("\n"), run(blocks[at][1].replace("blood build xfg.main -o xfg\n", ""), folder))
    for line in blocks[scripts[2]][1].splitlines():
        got = run(line, folder)
        says = re.search(r"# (http\S+)$", line)
        if says or "xfg set" in line or "xfg isa" in line:
            compare("README", line, [says[1]] if says else [], got)

guide = (root / "docs/index.html").read_text()
plain = lambda text: html.unescape(re.sub(r"<[^>]+>", "", text))
templates = dict(re.findall(r'<pre data-file="(\w+)"><code>(.*?)</code>', guide, re.S))
templates["sites"] = re.search(r">The template</h3><pre[^>]*><code>(.*?)</code>", guide, re.S)[1]
# The first example, and the part about is-a and has-a, have models of their own.
minimal, both = (re.search(rf'<section id="{name}">.*?</section>', guide, re.S)[0] for name in ["minimal", "both"])
for part in [minimal, both, guide.replace(minimal, "").replace(both, "")]:
    folder = place()
    for name, text in templates.items():
        Path(folder.name, name).write_text(plain(text).rstrip("\n") + "\n")
    for block in re.findall(r'<pre class="term"><code>(.*?)</code></pre>', part, re.S):
        steps = []
        for tag, text in re.findall(r"<(b|i)>(.*?)</\1>", block, re.S):
            if tag == "b":
                steps.append((plain(text), []))
            else:
                steps[-1][1].extend(plain(text).split("\n"))
        for command, shown in steps:
            compare("the guide", command, shown, run(command, folder.name))
    # The files in the page have to be those that xfg makes from the template beside them.
    for name, made in re.findall(r'<pre data-made="(.*?)"><code>(.*?)</code>', part, re.S):
        compare("the guide", f"the file {name}", plain(made).split("\n"), run(f"xfg gen made > /dev/null && cat made/{name}", folder.name))
for shown, given in re.findall(r"<tr><td><code>(\$\((?:calc|format|substr|index|item|if|join|min|max):.*?)</code>.*?</td><td><code>(.*?)</code>", guide):
    run(["xfg set answer '%s'" % plain(shown)][0], folder.name)
    compare("the guide", plain(shown), [plain(given)], run("xfg get answer", folder.name))


def anchors(text):
    return {re.sub(r"[^a-z0-9 -]", "", name.lower()).replace(" ", "-") for name in re.findall(r"^#+ (.*)$", text, re.M)} | set(re.findall(r'id="([^"]+)"', text))


reference = (root / "docs/reference.md").read_text()
for name, text in [("README.md", readme), ("docs/reference.md", reference), ("docs/index.html", guide)]:
    for link in re.findall(r'\]\(([^)\s]+)\)|(?:href|src|srcset)="([^"]+)"', text):
        link = html.unescape(link[0] or link[1])
        # The guide is a web page of its own, so it links to the repository. Those files have to be here.
        ours = re.match(r"https://github\.com/epatel/blood-xfg/(?:tree|blob)/main/(.*)", link)
        if not ours and re.match(r"https?:|data:", link):
            continue
        path, _, anchor = (ours[1] if ours else link).partition("#")
        there = root / path if ours else (root / name).parent / path if path else root / name
        if not there.exists() or (anchor and anchor not in anchors(there.read_text())):
            wrong.append(f"{name}: the link {link} leads nowhere")

# Examples in the reference: each `xfg init` begins a new folder.
folder = None
for block in re.findall(r"^```console\n(.*?)\n```$", reference, re.S | re.M):
    for step in re.split(r"^\$ ", block, flags=re.M)[1:]:
        command, _, shown = step.partition("\n")
        if "<<'END'" in command:
            text, _, shown = shown.partition("\nEND")
            command, shown = f"{command}\n{text}\nEND", shown.lstrip("\n")
        if command == "xfg init":
            folder = place()
        compare("the reference", command.split("\n")[0], shown.rstrip("\n").split("\n") if shown.strip() else [], run(command, folder.name))
with place() as folder:
    Path(folder, "text").mkdir()
    Path(folder, "text/model.xfg").write_text(re.search(r"^```xfg\n(.*?)^```$", reference, re.S | re.M)[1])
    compare("the reference", "the model with pages", [], run("xfg init && xfg import text && xfg check", folder))
pages = reference[reference.index("### Pages that the model describes"):]
settings = set(re.findall(r'ui_(?:text|list)\(t, \w+, "(\w+)"\)', "".join(p.read_text() for p in (root / "web/src").glob("*.blood"))))
for word in sorted(settings | {"inside"}):
    if not re.search(rf"^\|.*`{word}`.*\|.*\|$", pages, re.M):
        wrong.append(f"docs/reference.md doesn't tell of {word} in ui")

card = subprocess.run([xfg, "card"], capture_output=True, text=True).stdout
for word in sorted(set(re.findall(r"`#(form-[a-z]+)`", card)) | set(re.findall(r"`(%[a-z]+)[:%]", card))):
    if word not in reference:
        wrong.append(f"docs/reference.md doesn't tell of {word}")
usage = subprocess.run([xfg, "--help"], capture_output=True, text=True).stdout
commands = re.findall(r"^  ([a-z]+)  ", usage[usage.lower().index("commands"):], re.M)
for word in commands:
    if not re.search(rf"<code>{word}</code>", guide):
        wrong.append(f"the guide doesn't tell of the command {word}")

if wrong or not commands or not settings:
    sys.exit("\n".join(wrong or ["found no commands"]))
print(f"ok: the README, the guide and the reference show what xfg does, and leave none of the {len(commands)} commands out")
