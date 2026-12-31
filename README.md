# xfg

[![Code health by aihealth](docs/img/aihealth.svg)](https://github.com/epatel/ai-health)
[![Made with Claude](docs/img/claude.svg)](https://claude.com/claude-code)

![One point of light at a glass prism spreads into many rays, each ending in a point of its own.](docs/img/hero.jpg)

## TL;DR

xfg keeps a description of a system in one SQLite file, and generates source code and configuration files from it.
A fact is written in one place, however many files it ends up in. Change it there, and see every line that
follows before anything is saved.

This makes two sites of one kind, and a file for each. It needs Blood, and is run in this folder:

```sh
blood build xfg.main -o xfg
./xfg init                                   # makes xfg.db, or $XFG_DB
./xfg set kinds.web.port 80
./xfg isa sites.shop kinds.web
./xfg isa sites.blog kinds.web
./xfg template put --entry sites /dev/stdin <<'END'
%block:sites%
%file:$(this#name).conf%
server { listen $(port); server_name $(this#name).example.org; }
%endfile%
%endblock%
END
./xfg try set kinds.web.port 8080            # what would change?
```

```
Only tried: nothing is saved.
2 of 2 files would change.

shop.conf
- server { listen 80; server_name shop.example.org; }
+ server { listen 8080; server_name shop.example.org; }

blog.conf
- server { listen 80; server_name blog.example.org; }
+ server { listen 8080; server_name blog.example.org; }
```

```mermaid
flowchart LR
  port["kinds.web.port"] --> shop["sites.shop"] --> shopfile["shop.conf"]
  port --> blog["sites.blog"] --> blogfile["blog.conf"]
```

Without `try` the change is saved, and `./xfg gen` writes the files to `out`. There is an editor for the
[browser](#in-the-browser) too.

## Places and kinds

A node in the tree has a *place* (topology: what it is inside) and may have a *kind* (taxonomy: its `isa`).
Values come from both. This goes on in the same database:

```sh
./xfg set kinds.service.port 80
./xfg isa kinds.api kinds.service            # a kind can be of a kind too
./xfg set kinds.service.url 'http://$(^.^.host):$(port)/'
./xfg set site.sthlm.host sthlm1
./xfg isa site.sthlm.comp.shop kinds.api
./xfg get site.sthlm.comp.shop.url           # http://sthlm1:80/
./xfg explain site.sthlm.comp.shop.port      # which node it comes from, and what that hides
```

## Where to read more

- [The guide](https://epatel.github.io/blood-xfg/) goes through it all with examples and pictures. Its source is `docs/index.html`.
- [The reference](docs/reference.md) has the finer points: references, templates, rules, the browser, history and text.
- [The card](cards/xfg.md) is a page for agents, and a quick one for anyone. `xfg card` prints it.
- `xfg --help` lists the commands, and `xfg COMMAND --help` tells about one.

## Examples

All of them are run as tests by `make check`, and each has a `test.sh` that runs it alone, such as
`sh examples/codegen/test.sh`. `sh examples/complete_demo/tour.sh` goes through all commands, and
`sh examples/astros/generate.sh` writes the app's `lib/`. Try the [drum machine](https://epatel.github.io/blood-xfg/demo/drums/), the
[recipes](https://epatel.github.io/blood-xfg/demo/recept/) and the [astronauts](https://epatel.github.io/blood-xfg/demo/astros/) in a browser; `sh docs/demo.sh` builds those pages.

| | |
|---|---|
| [`examples/complete_demo`](examples/complete_demo) | A drum machine that uses every command, tag, function, rule and page setting. It makes a page that plays, the same sound in C and Python, a database and a cover |
| [`examples/servers`](examples/servers) | Three servers, where one changed fact has to be followed on several hosts: nginx, systemd, firewalls, PostgreSQL and deploy scripts |
| [`examples/astros`](examples/astros) | A Flutter app that shows who is in space. Its data, provider and screens are described in a model, which writes `lib/`. The rest is an ordinary Flutter project |
| [`examples/recept`](examples/recept) | A Flutter app for phones and the web, with Swedish recipes, pages that show how, and a shopping list. Its content, its kinds and a whole design system are in the model |
| [`examples/codegen`](examples/codegen) | Types and objects, described once, as a C program and the same one in Python, with the script that builds and compares them |
| [`examples/depends`](examples/depends) | Services in the order to start them: a template that includes itself to write each after what it needs |
| [`self`](self) | xfg's own commands: an xfg built from what this generates makes the same file again |

## Getting to know a model

For someone, or an agent, who has never seen a model before, these commands tell of it a little at a time. Each
says how to go on, and none needs to know the paths beforehand:

| | |
|---|---|
| `xfg` or `xfg show` | what the model is for, what is in it, which kinds there are, and which files it makes |
| `xfg show PATH` | what is known of one node: its note, its values, where they are from and what they can be, and how to make another |
| `xfg uses PATH` | the lines of the files that it ends up in, and the lines of the templates that wrote them |
| `xfg from FILE:LINE` | the other way: which values and which line of a template made a line of a generated file, also after a formatter has been at it |
| `xfg try COMMAND` | what a change would do to the files and to what breaks a rule, such as `xfg try set site.sthlm.host sthlm2`; nothing is saved |

An agent can know this from the start. `xfg card` prints a page with the idea, a way to work, all commands, and how
references and templates are written. It needs no database. Put it where the agents of a project read, such as
`xfg card > cards/xfg.md` with a line in `CARDS.md`, or add it to `AGENTS.md`. Say there which folders are generated too, for those who
only come to change a file in them. Here it is [`cards/xfg.md`](cards/xfg.md).

What they say is taken from the model: [notes](docs/reference.md#notes), and the [rules](docs/reference.md#rules-for-values) such as `form-help`. Where a
note is missing that would have helped, they say so.

## In the browser

```sh
blood build xfg.web.main -o xfg-web
./xfg-web                                    # http://localhost:8391/, with $XFG_DB or xfg.db
```

<picture>
  <source srcset="docs/img/file-dark.png" media="(prefers-color-scheme: dark)">
  <img src="docs/img/file-light.png" width="810" alt="The file nginx/shop.conf in the editor. The port 80 is chosen, and beside it stands that it comes from site.shop.port, inherited from kinds.web.port, with a field to change it.">
</picture>

Click anything in a generated file to see what made it, and change it there: for this one, or for all that inherit it.
Every line that would change, in all files, is shown before it is saved. Markdown files are shown formatted, and SVG files
are drawn. There are also forms for the values with
their rules, an editor for the templates, and pages that the model itself describes for those who shouldn't have to
know it. The [reference](docs/reference.md#in-the-browser) tells about all of it.

It answers only to this computer and has no login.

## Working on xfg

xfg is written in [Blood](https://github.com/anomalyco/blood) 0.0.25, and both are from before 1.0. `make` lists what there is to do, and `make check` runs all checks.
`src` is the library and the command, and `web` the editor.

`src/commands.blood`, the definition of xfg's own commands, is generated from [`self`](self). To change a
command, edit `self/model.xfg` and run `sh self/test.sh --write`, then handle it in `src/main.blood`: Blood
refuses a `match` that leaves a command out. Without `--write`, the script checks that the file is up to
date, that [`cards/xfg.md`](cards/xfg.md) is what `xfg card` prints, and that an xfg built from the generated file generates the same file again.

The pictures of the editor are taken by `sh docs/pictures.sh`, and `python3 docs/check.py` runs the commands in this page
and in the guide to see that they still give what is shown. `make badges` scores the code again for the badge at the top.

## License

[PolyForm Noncommercial 1.0.0](LICENSE.md): use it, change it and share it for anything that isn't commercial. For commercial use, ask
first. The editor contains [highlight.js](https://highlightjs.org), which has a [BSD license](web/highlight-LICENSE) of its own.
