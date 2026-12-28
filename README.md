# xfg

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
Values come from both.

[`docs/index.html`](docs/index.html) is a guide with pictures; open it in a browser.

This goes on in the same database:

```sh
./xfg set kinds.service.port 80
./xfg set kinds.service.url 'http://$(^.^.host):$(port)/'
./xfg isa kinds.web kinds.service
./xfg set site.sthlm.host sthlm1
./xfg isa site.sthlm.comp.shop kinds.web
./xfg get site.sthlm.comp.shop.url           # http://sthlm1:80/
./xfg show                                       # what the model is, and what it makes
./xfg uses site.sthlm.comp.shop.port         # which lines of the files it ends up in
./xfg explain site.sthlm.comp.shop.port      # which node it comes from, and what that hides
```

`xfg --help` lists the rest: `unset`, `tree`, `rm`, `rename`, `move`, `template`, `undo`, `redo`, `log`,
`gen`, `export`, `import`.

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

Several commands can be one change, which is made in full or not at all, and which one `xfg undo` takes back. They are
in a file, one on each line, or piped in:

```sh
xfg try do <<'END'                               # the same without try saves it
isa site.sthlm.comp.blog kinds.web
set site.sthlm.comp.blog.port 8080
set 'site.sthlm.comp.blog#note' "Until the shop has one."
END
```

They are quoted as in a shell, with `#` for comments, but nothing is expanded: `$(host)` needs no quotes to stay as it
is. If one fails, xfg tells its line and saves nothing.

For scripts, every command ends with 0 when it did what it says, 1 when it failed, and 2 when it was written wrong.
`xfg check` ends with 1 when there is something to fix, and `xfg try` when the files couldn't be made or something new
would break a rule. `xfg try do FILE && xfg do FILE` therefore only saves what does well.

What they say is taken from the model: [notes](#notes), and the [rules](#rules-for-values) such as `form-help`. Where a
note is missing that would have helped, they say so.

## Text, numbers, true and false, lists

A value in quotes is text. Without quotes it is a number, or `true` or `false`:

```
port  { value = 8080 }
debug { value = true }
title { value = "Who is in space" }
```

That shows when a value is written for a language: `$(json:port)` gives `8080`, and `"8080"` if it is text.
`$(port)` is the same for both. A value that is one reference and nothing else is what it refers to; with
anything around it, it is text. A number is kept as it was written, such as `-5` or `0.50`; one like `007` needs quotes.

A list has any number of those in it:

```
hosts { value = ["a.example.org", "$(backup.host)", 8080] }
more  { value = ["$(hosts)", "z.example.org"] }
```

An item that is a reference to another list stands for all that is in it, so `more` has four. Each language gets a
list as it writes one:

| Reference | Gives |
|---|---|
| `$(json:l)`, `$(dart:l)`, `$(blood:l)` | `["a", 80]` |
| `$(c:l)` | `{"a", 80}` |
| `$(sh:l)` | `'a' 80`, words for a command or a `for` |
| `$(sql:l)` | `'a', 80`, to put in `IN (..)` |
| `$(l)`, `$(xml:l)` | `a,80` |

`%block:hosts%` repeats for each item, with `$(this)` as the item and `^` as what has the list, and `$(hosts#num)`
is how many there are. A list can't have a list in it.

`xfg set port 8081` keeps what `port` is, or follows its `form-type`, and is text for a new value. Say it with
`--type text`, `number`, `bool` or `list`: `xfg set port 8080 --type number`, or
`xfg set hosts '["a", "b"]' --type list`. A list can also be given with an item on each line.

## References

`$(path)` is the value at a path and `$(path#attr)` another attribute. They nest: `$($(c).port)`.
Paths are tried from the current node, then from the root. `this` is the current node and `^` its
parent. `#name`, `#path`, `#isa`, `#num` and `#subitems` are worked out. Write `\$(` for a plain `$(`.

`$(c:path)` writes the value for C: text as a quoted string, numbers and `true` or `false` as they are. `json`, `dart`, `blood`, `sh` and `sql` do the same for those, and
`xml` escapes without adding quotes. `$(json:..)` also suits JavaScript, and Python except for `true` and `false`.

`$(calc:$(n)+1)` calculates with `+ - * /` and `!` for the remainder, and with parentheses as in `$(calc:($(n)+1)*2)`. `$(format:04d,$(n))` pads like
printf (`d`, `x`, `s`), and `$(substr:0,2,$(name))` cuts out characters. These three take text, not a path.

`$(item:2,colours)` is what is at 2 in a list, and `$(index:red,colours)` is where `red` is, both counted from 0. For a place with nodes in it instead of a
list, it is about their names: `$(index:$(this#name),sites)` is the place of a site among the others. What isn't there is an error.

In a parameter's value, `this` is the node that has the parameter, even when the value is
inherited: `$(port)` in `shop.url` is the shop's port.

## Notes

A node can have a note that says why it is the way it is. It is an attribute, so it is in the history, and undo
takes back a change of it:

```sh
xfg set screens#note "Tabs come in this order."
```

In a model file it is a comment right above the node:

```
# Tabs come in this order.
screens {
```

Comments elsewhere aren't lost when a file is imported. They become part of the note of the node that they are
in, and those at the top, with an empty line after them, of the note of the whole model. Only what is said inside
of a list is left out. What is of a kind has the kind's note, unless it has its own.

In the browser, notes are written on the page of a node, shown beside the values they are about, and found by
searching. Next to a file, they tell about the part that is chosen.

## Renaming

`xfg rename PATH NAME` gives a node another name and changes what refers to it: nodes that override it, `$(..)` in
values and templates, tags, and values that hold its path or were chosen by its name. A reference is only changed
if it means that node wherever it is read, so another `port` stays as it is. What can't be decided, such as a name
that is put together or that picks a template, is left and listed as `look at:`. `xfg undo` takes all of it back.

## Order

Children keep the order they were made in, after any inherited ones. An overridden child stays where it
was inherited. `xfg move PATH BEFORE` puts a node before its sibling `BEFORE`, and `xfg move PATH` puts
it last.

## Templates

A tag has a line to itself.

| Tag | Does |
|---|---|
| `%note% TEXT` | Says something to who reads the template, and writes nothing. Those that it begins with are shown with it, by `xfg show`, `xfg template list` and in the browser |
| `%file:NAME%` … `%endfile%` | Writes a file; `%file+:` appends |
| `%block:PATH%` … `%endblock%` | Repeats for each child, inherited ones too, or each item of a list, with `this` set to it |
| `%include:TEMPLATE%` | Runs another template here |
| `%local:PATH%` … `%endlocal%` | Sets `this` to another node |
| `%fail:TEXT%` | Stops everything, so nothing is written, with this message |
| `%set:NAME=VALUE%` | Sets a variable, read as `$(NAME)` |
| `%answers:NAME,NAME%` | At the top of a template that others include: of what it sets, only these variables are still set when it is done |
| `%set:PATH#ATTR=VALUE%` | Sets an attribute for that place, for the rest of this template; the model stays as it is, and so do nodes that inherit from there |
| `%ifin:PATH=LIST%` `%ifnin:PATH=LIST%` | If the value at PATH is one of those in the list at LIST |
| `%ifisa:NODE=KIND%` `%ifnisa:NODE=KIND%` | If NODE is KIND, or a kind of it at any distance. If KIND is the path of a list of nodes, it is enough to be of one of them |
| `%ifdef:PATH%` `%ifndef:PATH%` `%ifeq:PATH=VALUE%` `%ifneq:PATH=VALUE%` `%iflast%` `%ifnlast%` `%ifreal:PATH%` `%ifnreal:PATH%` | Chooses, with `%else%` and `%endif%` |

`%include:TEMPLATE|A=VALUE|B=VALUE%` sets variables that are put back as they were when that template is done.

What an included template sets itself stays set, unless it begins with `%answers:NAME%`. Then only the variables that are
named there do, and `%answers%` names none. So it can use any name inside, such as `SEP`, without disturbing who includes
it, and its first lines tell what it gives back. What it sets on a node, as `PATH#ATTR`, stays in any case.

`%ifreal:` is true for what is stored at that place, and not for what is inherited there.

A `\` at the end of a line joins it to the next. In a tag `\%` is a plain `%`, as in `%set:SIZE=50\%%`, and after its last `%`
there can be nothing. `gen` runs the templates stored with `--entry`.
It writes nothing if any of them fails, and only replaces a directory that it made itself.

## In the browser

```sh
blood build xfg.web.main -o xfg-web
./xfg-web                                    # http://localhost:8391/, with $XFG_DB or xfg.db
```

`xfg-web` is a program of its own, in [`web`](web), on top of the same code. It shows each value with where it
comes from, set here or inherited, and what it works out to. Editing an inherited value sets it here, and "Use
inherited" takes that away again. Every edit is a change that `undo` can take back, here or with `xfg`. Both
can be used at the same time: a save is refused if the value was changed after the page was loaded. All that was
changed on a page is saved together, as one change, and the page asks before it is left with something unsaved.

It answers only to this computer and has no login. A value that depends on what a template sets can't always be
worked out on a page.

"Files" lists what `gen` would write and which templates each file comes from. Templates are edited there too,
and what the files become is shown while you type. "Preview" next to a value does the same for a value: it
makes the change, generates everything, shows the lines that differ, and takes the change back. Nothing is
saved until "Save", and the browser never writes the files themselves; that is for `xfg gen`.

Click anything in a file to see what made it: the value it comes from and where that is set, the node it was
made for, the conditions it depends on, and the line of the template. What is underlined comes from the model.
Everything else in the file from the same place is marked too. The other way around, "Where it ends up" on the
page of a node lists every line, in all files, that is made of what is in it or is there because of it. For a
kind, that includes what others inherit from it.

The value can be changed right there, beside the file. While you do, every line that changes is shown, in all
files, and nothing is stored until "Save". An inherited value can be changed only here, or where it is
inherited from, for all that inherit it. A name can be changed too, and then what refers to it is shown as
well, with what you have to look at yourself.

So can the line of the template that wrote it, which may become several lines or be removed. Empty lines can be clicked too. It says how many times that line
is written, since a change to it reaches all of them. A line that the files can't be made with is refused.

"Why it is here" has the loops, conditions and includes that the text is inside of, the outermost first. Open one
to change it, or to take it away with the line that ends it.

What a text is made for can be removed there too, and so can a value that is set at that place. First it shows what
goes away in every file, and what still refers to it. If the files need it, it can be removed all the same, and
"To fix" then lists what is wrong. Each value there has its field, and those that are changed are saved together.

"Show lines that are left out", above a file, puts in what conditions and empty loops leave out, in grey and as the
template has it. Click one to see what left it out, and to set the value that it waits for.

A loop can be given another node to go through: open it, name the new one and say what kind it is. It asks for what
that kind requires, and shows what the new one adds to every file. Choices start as they are in the one beside it.

`src/origin.blood` works out where each part of a file comes from, only when that is asked for.

Files, the lines a preview shows, and templates in the editor have colours when the name of the file ends with
something [highlight.js](https://highlightjs.org) knows. In a template, tags and references have their own.
That script is part of `xfg-web`; `sh web/highlight.sh VERSION` fetches another version of it.

The model can also describe pages for those who shouldn't have to know it, in a node called `ui`. The front
page then shows those, and the model itself is under "Model". Each node in `ui` is a list of what is in a place:

```
ui {
  title { value = "Astros app" }
  screens {
    title { value = "Screens" }
    of { value = "screens" }                    # the place
    new { value = "kinds.screen" }              # its variants are what Add offers
    show { value = "title, source, icon" }      # columns
  }
}
```

Each node in the list has a page with a form for its values, where the `form-` rules say what they are called and
what there is to choose from. `form-kind = "kinds.source"` gives a choice of the nodes of that kind. Lists within
each one go in `inside`. A list can also be boxes to tick: `pick` offers the nodes in a place, such as a list of
tags, and `pick_level` those of another list. Values and boxes on a page are saved
together, as one change, and the page asks before it is left with something unsaved. Choices that depend on
another value follow it while the page is filled in. `web/src/ui.blood` starts with all that can be said, and `examples/astros` uses most of it.

"Browse", at the top of a page, has the way to it as lists side by side, each with what is inside the one chosen
before it. It stays open or closed as it was left; `ui.columns = "yes"` has it open to begin with on the pages
that the model describes.

"Change this node" on a node's page renames it, sets its kind, moves it among the nodes beside it, or
deletes it with all that is in it. Renaming and deleting always show first what follows and which files change.

### Rules for values

A value can say how it is to be filled in, with attributes that are inherited like everything else, so one
rule on a kind covers every node of that kind:

| attribute | says |
|---|---|
| `form-help` | what the value is for |
| `form-type` | `int`, `number` (which can have decimals), `node` (the path of a node), `lines` (text of several lines), `color` (`#2f5d8c` or `0xFF2F5D8C`, with a picker beside it) or `file` (see [Files that values point at](#files-that-values-point-at)) |
| `form-min`, `form-max` | limits for an `int` or a `number` |
| `form-step` | how far a slider or knob moves at a time, such as `0.05`; it doesn't limit what is typed |
| `form-look` | `slider` or `knob`, beside an `int` or a `number` with both limits. Drag a knob up or down, with Shift for small steps; double-click for what it was |
| `form-choices` | what it can be, as a list, or separated by commas or lines; `$(databases#subitems)` offers the names below a node |
| `form-pattern` | what all of a text has to look like, as a regular expression, such as `[a-z][a-z0-9-]*`. Say in `form-help` what that means. An empty value has to match too, but one that isn't set doesn't |
| `form-names` | on a node and not on a value: what the nodes in it can be called, given like `form-choices` |
| `form-each` | on a node: the path of the kind that everything in it is, so that none of them needs an `isa`. What has another kind has to be a kind of that one. If the node has `form-names` too, there is something by each of those names from the start, and nothing of that is stored |
| `form-kind` | the path of a kind: it has to name a node of that kind, and forms offer those there are |
| `form-label` | what to call it, instead of its name |
| `form-required` | `yes` or `true`: it has to be set |
| `form-readonly` | `yes` or `true`: it can't be changed in the browser |

```sh
xfg set 'kinds.web.port#form-type' int
xfg set 'kinds.web.port#form-required' yes
xfg check                                    # lists what breaks its rules, and fails if anything does
```

A value that is a number has to stay one, and `true` or `false` is a choice of the two, without a rule. In a list each item
has to follow the rule, and a form has an item on each line, or boxes to tick when there are choices.

The browser makes a fitting field of it, refuses a value that breaks its rule, and lists what is left under
"To fix". `xfg set` says so when the value breaks its rule or can't be worked out, but saves it all the same, and `xfg gen`
doesn't look at rules; run `xfg check` first to have a script stop. What a
kind itself lacks is not listed, since that is for the nodes of the kind to fill in. A value that can't be
worked out without a template is not listed there.

### Writing the files from the browser

```sh
./xfg-web --out DIR                          # the folder that "Generate" writes
./xfg-web --out DIR --script FILE            # a shell script writes it: sh FILE DIR
```

"Generate" shows how the files in DIR would change, and writes them when you say so. It waits until "To fix" is
empty: values that break their rules, and whatever keeps the files from being made. A script is for when there
is more to do than `xfg gen` does. It is given the folder, with `XFG_DB` and `XFG` set, and is run on a temporary
one first to see what it would write.

```sh
./xfg-web --out DIR --text DIR               # and the model and templates as text, for Git
```

With `--text`, which also works alone, "Generate" writes `model.xfg`, `entry/` and `include/` to that folder, and
shows how they would change first. Other things in it, such as pictures, are left alone. The database remembers what
it wrote. When someone else has changed the text since, as after a `git pull`, the page lists what they changed, and
"Take their changes" puts that in the database, as one change that can be undone. Values, notes, kinds, the order of
nodes and whole templates are compared one by one with what is in the database, so it only asks about what was changed
in both. A node that got another name in the text is one that went away and one that is new. The text isn't replaced
without asking while there is something in it to take.

All of these are chosen when `xfg-web` starts, and no page can change them.

## Files that values point at

A value with `form-type` `file` holds the path of a file, from the folder that the database is in. In the
browser, "Choose…" beside it lists what is there. A template can use the path, and the text of the file:

```sh
xfg set 'page.body#form-type' file
xfg set page.body texts/welcome.html
```

`$(page.body)` is `texts/welcome.html`, and `$(page.body#content)` is what is in it, without the last end of line.
References in the file are not followed. `$(json:page.body#content)` writes it for a language, as with any
other value. A list can have files too, and `%block:page.parts%` then gives `$(this#content)` of each.

Only files that such a value points at are read, up to 1 MB each, and never any outside the folder by way of `..` or a full
path. `xfg check` and "To fix" list those that aren't there. The files are not part of the database: an
export doesn't have them, and undo doesn't bring back what was in them.

## History

Each command that changes something is one change in the database. `xfg log` lists them, newest first, and
`xfg log PATH` those at or below a path. `xfg undo` takes back the latest one and `xfg redo` makes it again,
until something else is changed. Both say what they did and how things are after it. Undo refuses if the same rows were changed with another SQLite tool since.
An export has no history.

## Upgrades

A database made by any earlier xfg is upgraded when a newer one first opens it: completely, or not at all.
An older xfg refuses it from then on; to go back, `export` with the new one and `import` with the old, which can't read what it
doesn't know: numbers, `true` and `false` without quotes came with version 3, and lists with 4. Version 5 remembers the text that was last written. The
steps are in `src/migrate.blood`, which says how to add one. New databases go through the same steps, and
the tests start from every version there has been.

## Text

`export` writes `model.xfg`, `entry/` and `include/` for Git or bulk edits, with a folder for each `/` in the
name of a template; `import` reads them into an
empty database. The database is the original, and the text a copy. `import` also reads the model
files of the original xfg, once they are UTF-8 (`iconv -f ISO-8859-1 -t UTF-8`).

`xfg-web --text DIR` writes the same text to a folder that can have other things in it, see [above](#writing-the-files-from-the-browser).

Comments in a model file become [notes](#notes), and notes are written as comments.

## Generating xfg

`src/commands.blood`, the definition of xfg's own commands, is generated from [`self`](self). To change a
command, edit `self/model.xfg` and run `sh self/test.sh --write`, then handle it in `src/main.blood`: Blood
refuses a `match` that leaves a command out. Without `--write`, the script checks that the file is up to
date, that [`cards/xfg.md`](cards/xfg.md) is what `xfg card` prints, and that an xfg built from the generated file generates the same file again.

## Dependency order

[`examples/depends`](examples/depends) lists services in the order to start them: a template that includes itself
to print each node after the ones it depends on, marking them with `%set:` as it goes. Run it with
`sh examples/depends/test.sh`.

## Generating code

[`examples/codegen`](examples/codegen) describes some types and objects once, and generates a C program,
the same program in Python, and the `build.sh` that compiles, runs and compares them. Try it with
`sh examples/codegen/test.sh`, which also changes the model and builds again.

A field can be of another type. `include/ordered` then writes every type after the types in its fields,
and every object after the objects in it, whatever their order in the model. Types that contain each
other have no such order, and the C compiler refuses what comes out.

## The complete demo

[`examples/complete_demo`](examples/complete_demo) is a drum machine that uses every command, tag, function, rule and page setting there is, and
a test that says so when something is missing. `sh examples/complete_demo/tour.sh` goes through all commands. It makes a page that
plays, the same sound in C and Python, a database and a cover.

## Servers

[`examples/servers`](examples/servers) is the setup of three servers, where one changed fact has to be followed on several
hosts: nginx, systemd, firewalls, PostgreSQL and deploy scripts.

## A Flutter app

[`examples/astros`](examples/astros) is an app that shows who is in space. Its data, provider and screens are
described in `xfg/model.xfg`, and `sh examples/astros/generate.sh` writes `lib/` from that. The rest of the
folder is an ordinary Flutter project.
