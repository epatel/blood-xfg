# xfg

[![Code health by aihealth](docs/img/aihealth.svg)](https://github.com/epatel/ai-health)
[![Made with Claude](docs/img/claude.svg)](https://claude.com/claude-code)

![One point of light at a glass prism spreads into many rays, each ending in a point of its own.](docs/img/hero.jpg)

## TL;DR

xfg keeps the description of a system in one SQLite file. It makes source code and configuration files from that
description. You write each fact one time, although many files use it. When you change a fact, xfg shows each line that
changes before you save.

## One fact, many files

A program has a name and a port, and more than one file needs them. In xfg, you write each of them one time. A template
makes the files. You must have Blood. Do these commands in this folder:

```sh
blood build xfg.main -o xfg
./xfg init                                   # makes xfg.db, or $XFG_DB
./xfg set app.name Shop
./xfg set app.port 8080
./xfg template put --entry app /dev/stdin <<'END'
%file:server.py%
NAME = "$(app.name)"
PORT = $(app.port)
%endfile%
%file:nginx.conf%
proxy_pass http://localhost:$(app.port);
%endfile%
%file:index.html%
<h1>Welcome to $(app.name)</h1>
%endfile%
END
./xfg try set app.port 9000                  # what would change?
```

```
This was only a test. xfg saved nothing.
2 of 3 files will change.

server.py
  NAME = "Shop"
- PORT = 8080
+ PORT = 9000

nginx.conf
- proxy_pass http://localhost:8080;
+ proxy_pass http://localhost:9000;
```

```mermaid
flowchart LR
  name["app.name = Shop"] --> server["server.py"]
  name --> index["index.html"]
  port["app.port = 8080"] --> server
  port --> nginx["nginx.conf"]
```

Without `try`, xfg saves the change. Then `./xfg gen` writes the files to `out`. You can
[change the facts of this example in your browser](https://epatel.github.io/blood-xfg/#minimal), and see the files change.
There is also an [editor for the browser](#in-the-browser).

## Try what xfg made

These three examples operate in your browser:

| [Drum machine](https://epatel.github.io/blood-xfg/demo/drums/) | [Recipes, in Swedish](https://epatel.github.io/blood-xfg/demo/recept/) | [Who is in space](https://epatel.github.io/blood-xfg/demo/astros/) |
|---|---|---|
| [<img src="docs/img/demo-drums-light.png" width="250" alt="A drum machine with a Play button and a grid of coloured steps.">](https://epatel.github.io/blood-xfg/demo/drums/) | [<img src="docs/img/demo-recept-light.png" width="250" alt="A recipe app in Swedish, with a drawing of cinnamon buns on a plate.">](https://epatel.github.io/blood-xfg/demo/recept/) | [<img src="docs/img/demo-astros-light.png" width="250" alt="An app with a drawing of a space station above a list of spacecraft.">](https://epatel.github.io/blood-xfg/demo/astros/) |

The names of the people in space are from December 2026, and can be out of date.

## Places and kinds

Many things in a system are of the same type. Describe the type one time, as a kind. These commands use the same database.
They make two sites of one kind, and a file for each site:

```sh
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
./xfg try set kinds.web.port 8080            # the two sites get the new port
```

```
This was only a test. xfg saved nothing.
2 of 5 files will change.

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

A node in the tree can answer two questions at the same time:

| | Is-a | Has-a |
|---|---|---|
| Question | What is it? | Where is it, and what is in it? |
| Name | Taxonomy | Topology |
| In xfg | **Explicit.** You write it with `isa` | **Implicit.** The position in the tree shows it |

A node inherits values from its kind, and can refer to the nodes around it:

```sh
./xfg set kinds.service.port 80
./xfg isa kinds.api kinds.service            # a kind can be of a kind too
./xfg set kinds.service.url 'http://$(^.^.host):$(port)/'
./xfg set site.sthlm.host sthlm1
./xfg isa site.sthlm.comp.shop kinds.api
./xfg get site.sthlm.comp.shop.url           # http://sthlm1:80/
./xfg explain site.sthlm.comp.shop.port      # which node it comes from, and what that hides
```

The kind `service` contains the URL one time. The port comes from the kind, and the host comes from the place.

## More information

- [The guide](https://epatel.github.io/blood-xfg/) explains all the subjects with examples and pictures. Its source is
  `docs/index.html`.
- [The reference](docs/reference.md) gives all the details: references, templates, rules, the browser, history and text.
- [The card](cards/xfg.md) is one page for agents, and a quick start for all users. `xfg card` prints it.
- `xfg --help` shows the commands. `xfg COMMAND --help` tells you about one command.

## Examples

`make check` runs all the examples as tests. Each example also has a `test.sh` that runs only that example, such as
`sh examples/codegen/test.sh`. `sh examples/complete_demo/tour.sh` uses all the commands.
`sh examples/astros/generate.sh` writes the `lib/` folder of the app. `sh docs/demo.sh` builds the three pages that you
can try in a browser.

| Example | Contents |
|---|---|
| [`examples/complete_demo`](examples/complete_demo) | A drum machine that uses each command, tag, function, rule and page setting. It makes a page that plays, the same sound in C and Python, a database and a cover |
| [`examples/servers`](examples/servers) | Three servers. One changed fact has an effect on more than one host: nginx, systemd, firewalls, PostgreSQL and deploy scripts |
| [`examples/astros`](examples/astros) | A Flutter app that shows who is in space. The model describes its data, provider and screens, and writes `lib/`. The other files are a usual Flutter project |
| [`examples/recept`](examples/recept) | A Flutter app for phones and the web. It has Swedish recipes, pages with instructions, and a shopping list. The model contains the text, the kinds and a full design system |
| [`examples/codegen`](examples/codegen) | Types and objects that you describe one time. The result is a C program, the same program in Python, and a script that builds and compares them |
| [`examples/depends`](examples/depends) | A list of services in the sequence in which they must start. The template includes itself, to write each service after the services that it needs |
| [`self`](self) | The commands of xfg. If you build xfg from the result, that xfg makes the same file again |

## Learn a model

Use these commands if you, or an agent, do not know a model. Each command gives a small quantity of information, and
shows the next commands. You do not have to know the paths:

| Command | Information |
|---|---|
| `xfg` or `xfg show` | The purpose of the model, its contents, its kinds, and the files that it makes |
| `xfg show PATH` | One node: its note, its values, where they come from, the permitted values, and how to make a node of the same type |
| `xfg uses PATH` | The lines of the files that use the node, and the lines of the templates that wrote them |
| `xfg from FILE:LINE` | The opposite: the values and the template line that made a line of a file. This also operates after a formatter changed the file |
| `xfg try COMMAND` | The effect of a change on the files and on the rules, such as `xfg try set site.sthlm.host sthlm2`. xfg saves nothing |

You can also give this information to an agent at the start. `xfg card` prints a page with the idea, a procedure, all
the commands, and the syntax of references and templates. It does not need a database. Put the page where the agents of
your project read it. For example, use `xfg card > cards/xfg.md` and add a line to `CARDS.md`, or add the page to
`AGENTS.md`. Also write there which folders xfg makes, for agents that only change a file. In this repository, the page
is [`cards/xfg.md`](cards/xfg.md).

The information comes from the model: from the [notes](docs/reference.md#notes), and from
[rules](docs/reference.md#rules-for-values) such as `form-help`. If a necessary note is missing, the commands tell you.

## In the browser

```sh
blood build xfg.web.main -o xfg-web
./xfg-web                                    # http://localhost:8391/, with $XFG_DB or xfg.db
```

<picture>
  <source srcset="docs/img/file-dark.png" media="(prefers-color-scheme: dark)">
  <img src="docs/img/file-light.png" width="810" alt="The file nginx/shop.conf in the editor. The port 80 is chosen, and beside it stands that it comes from site.shop.port, inherited from kinds.web.port, with a field to change it.">
</picture>

Click text in a file to see what made it. You can change it there, for this node only or for all the nodes that inherit
it. The editor shows each line that changes, in all files, before you save. It shows Markdown files with their format,
and draws SVG files.

There are also forms for the values with their rules, and an editor for the templates. The model can describe its own
pages, for users who do not have to know the model. The [reference](docs/reference.md#in-the-browser) gives all the
details.

The editor accepts connections only from this computer, and has no login.

On a Mac, you can also have the editor as an app with its own windows. [Download the app](https://github.com/epatel/blood-xfg/releases/latest), or build
it with `make mac`. You must have Apple silicon and macOS 15 or later. See [`wrappers/macos`](wrappers/macos/README.md).

## Work on xfg

xfg is written in [Blood](https://github.com/anomalyco/blood) 0.0.25. The two are early versions, before 1.0. `make`
shows the available tasks, and `make check` runs all the checks. `src` contains the library and the command. `web`
contains the editor.

The model in [`self`](self) makes `src/commands.blood`, which is the definition of the commands of xfg. To change a
command:

1. Edit `self/model.xfg`.
2. Run `sh self/test.sh --write`.
3. Write the code for the command in `src/main.blood`. Blood refuses a `match` that does not include all the commands.

Without `--write`, the script does three checks. The file must be up to date. [`cards/xfg.md`](cards/xfg.md) must be the
same as the output of `xfg card`. An xfg that you build from the file must make the same file again.

`sh docs/pictures.sh` makes the pictures of the editor and the examples. `python3 docs/check.py` runs the commands in
this page, the guide and the reference, and compares the results with the text. `make badges` calculates the score for
the badge at the top again.

## License

[PolyForm Noncommercial 1.0.0](LICENSE.md). You can use, change and share xfg for all purposes that are not commercial.
For commercial use, ask first. The editor contains [highlight.js](https://highlightjs.org), which has its own [BSD
license](web/highlight-LICENSE).
