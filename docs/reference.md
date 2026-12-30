# xfg reference

The finer points, each in its place. [The guide](https://epatel.github.io/blood-xfg/) explains the same things with examples and pictures, and the
[README](../README.md) is where to begin.

- [The tree](#the-tree)
- [Text, numbers, true and false, lists](#text-numbers-true-and-false-lists)
- [References](#references)
- [Notes](#notes)
- [Renaming](#renaming)
- [Order](#order)
- [Several changes as one, and scripts](#several-changes-as-one-and-scripts)
- [Templates](#templates)
- [Rules for values](#rules-for-values)
- [In the browser](#in-the-browser)
- [Files that values point at](#files-that-values-point-at)
- [History](#history)
- [Upgrades](#upgrades)
- [Text](#text)

## The tree

A model is a tree of nodes. A path, such as `site.shop.port`, names one of them. What is stored in a node is attributes, each a name and a
value:

| Written | Is |
|---|---|
| `site.shop.port` | the node, and its value, which is the attribute `value` |
| `site.shop.port#unit` | another attribute of it. Any name will do, and `$(site.shop.port#unit)` reads it |
| `site.shop#isa` | the kind of the node, set with `xfg isa` |
| `site.shop#note` | why it is as it is, see [Notes](#notes) |
| `site.shop.port#form-min` and others | rules for the value, see [Rules for values](#rules-for-values) |
| `#name` `#path` `#num` `#subitems` | worked out, and not stored: the last name of the path, all of it, how many nodes are in it, and their names |
| `#content` | the text of the [file that the value points at](#files-that-values-point-at) |

A name can have letters of any language, digits, `-` and `_`. It can't have a space or any of `. # = $ ( ) { } " % ^ , : \`, and not be `this`. A
node needs no value, and what a path goes through is made when it is needed.

```console
$ xfg init
$ xfg set kinds.web.port 80
$ xfg set 'kinds.web.port#unit' tcp
$ xfg set kinds.web.log.level info
$ xfg set kinds.web.log.days 30
$ xfg isa kinds.shop kinds.web
$ xfg set kinds.shop.log.days 90
$ xfg isa site.books kinds.shop
$ xfg set site.books.log.level debug
$ xfg tree
kinds
  web
    port = 80
    log
      level = info
      days = 30
  shop  (isa kinds.web)
    log
      days = 90
site
  books  (isa kinds.shop)
    log
      level = debug
$ xfg get 'site.books#subitems'
port,log
$ xfg get 'site.books.port#unit'
tcp
```

### What a node gets from its kind

A node has all that its kind has, at any depth, and a kind can be a kind of another. A node is of one kind. What is nearest is used: first what is set at the place
itself, then what its kind has, then the kind of that. Each attribute is looked up by itself, so setting one value leaves the others
inherited:

```console
$ xfg get site.books.log.level
debug
$ xfg get site.books.log.days
90
$ xfg explain site.books.log.days
site.books.log.days#value = 90
  from kinds.shop.log.days = 90
  hides kinds.web.log.days = 30
```

A node inside can have a kind of its own. That then goes before what the node around it inherits there:

```console
$ xfg set kinds.quiet.level error
$ xfg isa site.books.log kinds.quiet
$ xfg unset site.books.log.level
$ xfg explain site.books.log.level
site.books.log.level#value = error
  from kinds.quiet.level = error
  hides kinds.web.log.level = info
$ xfg get site.books.log.days
90
```

An inherited node can't be removed at the place that inherits it, only given other values there.

### Commands for the tree

| Command | Does |
|---|---|
| `xfg init` | makes a new database, `$XFG_DB` or `xfg.db` |
| `xfg set PATH VALUE`, `xfg set PATH#ATTR VALUE` | sets a value or an attribute, and makes the nodes on the way |
| `xfg unset PATH`, `xfg unset PATH#ATTR` | takes away what is set there, so that the inherited one shows. The node stays |
| `xfg isa PATH KIND` | makes the node one of that kind; a new node if there is none. Without `KIND` it is of none |
| `xfg rm PATH` | removes a node and all in it, unless it is the kind of something |
| `xfg rename PATH NAME`, `xfg move PATH BEFORE` | see [Renaming](#renaming) and [Order](#order) |
| `xfg get PATH` | the value, worked out |
| `xfg explain PATH` | the value as it is written, the node it comes from, and what that hides |
| `xfg tree PATH` | what is stored, without what is inherited |
| `xfg show PATH` | what is known of a node, for someone who hasn't seen the model |
| `xfg card` | a page for agents: the idea and all commands |

### As text

`xfg export` writes the tree like this, and `xfg import` reads it. `isa` and other attributes are written beside `value`:

```
kinds {
  web {
    port { value = 80 unit = "tcp" }
  }
}
site {
  # Sold out until May.
  books {
    isa = "kinds.web"
    port { value = 8080 }
  }
}
```

## Text, numbers, true and false, lists

A value in quotes is text. Without quotes it is a number, or `true` or `false`:

```
port  { value = 8080 }
debug { value = true }
title { value = "Who is in space" }
```

That shows when a value is written for a language: `$(json:port)` gives `8080`, and `"8080"` if it is text. A number that is stored as
text counts as one if its rule asks for that, with `form-type` `int` or `number` or with a limit.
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

`$(calc:$(n)+1)` calculates with `+ - * /` and `!` for the remainder, and with parentheses as in `$(calc:($(n)+1)*2)`. With `<`, `>`, `<=` or `>=` between two
sums it gives `true` or `false`, as in `$(calc:$(port)<1024)`. A value or variable that is only a `$(calc:..)` is a number, or
true or false, so `$(json:..)` of it has no quotes. So are `$(index:..)` and `#num`; what `format` and `substr` give is text. `$(format:04d,$(n))` pads like
printf (`d`, `x`, `s`), and `$(substr:0,2,$(name))` cuts out characters. These three take text, not a path.

`$(item:2,colours)` is what is at 2 in a list, and `$(index:red,colours)` is where `red` is, both counted from 0. For a place with nodes in it instead of a
list, it is about their names: `$(index:$(this#name),sites)` is the place of a site among the others. What isn't there is an error.

### One of two, a list as text, and the smallest or largest

| Reference | Gives |
|---|---|
| `$(if:$(memory)>=2048,big,small)` | the first text if the condition holds, and else the second |
| `$(join:tags)` `$(join:tags, and )` | the items of a list with `, ` between them, or with exactly what is after the comma |
| `$(max:0,$(calc:$(memory)-$(system)))` | the largest number; `min` gives the smallest |
| `$(max:0,$(all:port,runs))` | a list counts as all the numbers in it |

In `if`, `min` and `max` a value is always written `$(..)`, and anything else is plain text or a number. A sum needs `calc`.

- **The condition** is two numbers with `<`, `>`, `<=` or `>=` between them, two texts with `=` or `!=`, or one value that is `true` or `false`. `$(if:$(tags)=,none,some)`
  asks if something is empty.
- **What it gives** stays a number, a list, or true or false if it is one by itself. `[]` is an empty list. Blanks around the two texts are left out.
- **Only the one that is chosen is worked out**, so the other can refer to what isn't there. `xfg check` still says so when it refers to a name that nothing in the model or the
  templates has.
- **A comma** in what a `$(..)` gives, or in parentheses, is not one that ends the first text. The second text can have commas anywhere. Parentheses have to come in pairs.
- One `if` can be in another: `$(if:$(a),x,$(if:$(b),y,z))`.

`join` takes a path, or one `$(..)` that gives a list, such as `$(join:$(all:#name,runs))`. For a place with nodes in it, it is about their names.
Without any number, as in `$(max:$(all:port,runs))` when nothing runs, `min` and `max` fail; a number in front is used then.
`xfg rename` changes both sides of an `if`, and says when a bare name in one may have been meant.

In a parameter's value, `this` is the node that has the parameter, even when the value is
inherited: `$(port)` in `shop.url` is the shop's port.

## Several nodes at once

A service says which hosts it runs on. These let the host say what runs on it, so that nobody has to write it twice:

| Reference | Gives |
|---|---|
| `$(where:services,on=this)` | a list of the nodes in `services` whose `on` is this node or names it in a list, or names a kind of it such as `roles.web` |
| `$(all:port,runs)` | a list of the `port` of each node that `runs` lists; `$(all:#name,runs)` has their names |
| `$(sum:memory,runs)` | their `memory` added up, exactly also with decimals; 0 if there are none |

```
kinds {
  host {
    memory { value = 1024 }
    runs   { value = "$(where:services,on=this)" }
    needed { value = "$(sum:memory,runs)" form-max = "$(^.memory)" }
    ports  { value = ["$(ssh_port)", "$(all:port,runs)"] form-unique = "yes" }
  }
}
```

That is also how a rule goes for several nodes: work out a value from them, and give that a rule. `xfg check` then says
which values it is because of:

```
hosts.web2.needed: '1100' is above 1024: services.api.memory 600 and services.www.memory 500
hosts.web2.ports: '8080' is there twice: services.api.port and services.www.port
```

Of more than five it names the largest. A limit that is worked out is told of in the same way: `'100' is below 101: 101 is from …`.

When no two may have the same, no list is needed: with `form-unique-in = "services"` on the `domain` of a kind, it says
`services.api.domain: 'www.example.org' is also what services.www has`. For what none of this can say, a template can
stop with `%fail`, which `xfg check` tells of as well.

The nodes are those in a place, or those that a list names. What to read of each is a path from there, or `#name` and the like. A node
that doesn't have it is left out, and `$(runs#num)` counts those in `runs`. If nothing in the whole model has the name, that is an error, since it is then written wrong. In `where`, the
value is what is after the first `=`: a node, such as `this`, or a text or number that has to be the same.

A template goes through them with `%block:this.runs%`, where `$(this)` is the path of one, and `%local:$(this)%` in it makes that the
current node. `xfg from`, `xfg uses` and `xfg rename` follow all of these.

A name is tried from the current node first. So if a service has a value called `hosts`, `$(where:hosts,runs=this)` beside it is about that
value and not about the `hosts` at the top, and it can end in "refers to itself". Give the value another name, such as `runs_on`.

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

## Several changes as one, and scripts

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
`xfg check` ends with 1 when there is something to fix, `xfg gen` too, and `xfg try` when the files couldn't be made or something new
would break a rule. `xfg try do FILE && xfg do FILE` therefore only saves what does well.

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
| `%if:A<B%` | If A is below B; also with `>`, `<=` and `>=`. Each is a number, a path or a `$(..)` |
| `%ifisa:NODE=KIND%` `%ifnisa:NODE=KIND%` | If NODE is KIND, or a kind of it at any distance. If KIND is the path of a list of nodes, it is enough to be of one of them |
| `%ifdef:PATH%` `%ifndef:PATH%` `%ifeq:PATH=VALUE%` `%ifneq:PATH=VALUE%` `%iflast%` `%ifnlast%` `%ifreal:PATH%` `%ifnreal:PATH%` | Chooses, with `%else%` and `%endif%` |

`%include:TEMPLATE|A=VALUE|B=VALUE%` sets variables that are put back as they were when that template is done.

What an included template sets itself stays set, unless it begins with `%answers:NAME%`. Then only the variables that are
named there do, and `%answers%` names none. So it can use any name inside, such as `SEP`, without disturbing who includes
it, and its first lines tell what it gives back. What it sets on a node, as `PATH#ATTR`, stays in any case.

In `%if:this.port<1024%` each side is a number, the path of one or a `$(..)`, so `%if:this.port<=site.limit%` compares two values. A sum is
written with `calc`: `%if:this.port>$(calc:$(first)+10)%`. Decimals are fine. What isn't a number is an error, also a date.

`%ifreal:` is true for what is stored at that place, and not for what is inherited there.

A `\` at the end of a line joins it to the next. In a tag `\%` is a plain `%`, as in `%set:SIZE=50\%%`, and after its last `%`
there can be nothing. `gen` runs the templates stored with `--entry`.
It writes nothing if any of them fails, and only replaces a directory that it made itself.

A template that includes itself can write things after those they depend on, marking what is done with `%set:PATH#ATTR=VALUE%`:
see [`examples/depends`](../examples/depends), and `include/ordered` in [`examples/codegen`](../examples/codegen). Things that
depend on each other have no such order.

When a file can't be made, nothing is written, and the error says where to look: the line of the template, which value
is wrong if it isn't the line itself, the node or list item it was at, and the lines that included the template, the nearest first:

```
xfg: line:1: not found: host, in the value of kinds.web.url (for site.blog; included by part:1, from main:4)
```

### Templates by example

These all go with this model:

```console
$ xfg init
$ xfg set kinds.web.port 80
$ xfg set site.host example.org
$ xfg isa site.shop kinds.web
$ xfg isa site.blog kinds.web
$ xfg set site.blog.port 8080
```

**A file for each node, and one with all of them.** `%ifdef:port%` leaves out `site.host`, which is in the same place. `%iflast%` is for what goes
between:

```console
$ xfg template put each /dev/stdin --entry <<'END'
%block:site%
%ifdef:port%
%file:$(this#name).conf%
listen $(port);
server_name $(this#name).$(^.host);
%endfile%
%endif%
%endblock%
%file:ports.txt%
%block:site%
%ifdef:port%
$(port)\
%ifnlast%
, \
%endif%
%endif%
%endblock%

%endfile%
END
$ xfg gen out
3 files in out
$ cat out/blog.conf
listen 8080;
server_name blog.example.org;
$ cat out/ports.txt
80, 8080
```

**Conditions**, with a number, a text, a kind and a list:

```console
$ xfg template put conditions /dev/stdin --entry <<'END'
%file:conditions.txt%
%block:site%
%ifisa:this=kinds.web%
$(this#name): \
%if:port<1024%
needs root, \
%else%
needs no root, \
%endif%
%ifreal:this.port%
has its own port, \
%endif%
%ifdef:tags%
is about $(join:tags, and )
%else%
is about nothing
%endif%
%endif%
%endblock%
%endfile%
END
$ xfg set site.blog.tags '["news", "it"]' --type list
$ xfg gen out
4 files in out
$ cat out/conditions.txt
shop: needs root, is about nothing
blog: needs no root, has its own port, is about news and it
```

**A template that others include**, which is given a value and answers with another. `%answers:LINE%` lets out only `LINE`:

```console
$ xfg template put url /dev/stdin <<'END'
%answers:LINE%
%note% Gives LINE: the address of the current node, with SCHEME.
%set:HOST=$(this#name).$(^.host)%
%set:LINE=$(SCHEME)://$(HOST):$(port)/%
END
$ xfg template put addresses /dev/stdin --entry <<'END'
%file:addresses.json%
[
%local:site.shop%
%include:url|SCHEME=https%
  $(json:LINE),
%endlocal%
%local:site.blog%
%include:url|SCHEME=http%
  $(json:LINE)
%endlocal%
]
%endfile%
END
$ xfg gen out
5 files in out
$ cat out/addresses.json
[
  "https://shop.example.org:80/",
  "http://blog.example.org:8080/"
]
```

**Adding to a file** that another template has begun. Templates run in the order of their names, and `each` comes before `more`. `%file:` begins the
file anew, so what is added before that is lost:

```console
$ xfg template put more /dev/stdin --entry <<'END'
%file+:ports.txt%
and that is all
%endfile%
END
$ xfg gen out
5 files in out
$ cat out/ports.txt
80, 8080
and that is all
```

**Stopping with a message**, when something is wrong that no rule can say:

```console
$ xfg template put stop /dev/stdin --entry <<'END'
%block:site%
%ifdef:port%
%ifeq:port=22%
%fail:$(this#name) can't use the port of ssh%
%endif%
%endif%
%endblock%
END
$ xfg try set site.shop.port 22
Only tried: nothing is saved.
The files can't be made then: stop:4: refused: shop can't use the port of ssh (for site.shop)
xfg: with this there is something to fix
```

### Commands for templates

| Command | Does |
|---|---|
| `xfg template put NAME FILE` | stores a file as a template. `--entry` has `gen` run it, and `--part` makes it one that is only included. Without either it stays as it was, and a new one is only included |
| `xfg template list` | lists them, with `*` at those that `gen` runs |
| `xfg template show NAME` | prints one |
| `xfg template edit NAME` | opens one in `$EDITOR` |
| `xfg template rm NAME` | removes one |

## Rules for values

A value can say how it is to be filled in, with attributes that are inherited like everything else, so one
rule on a kind covers every node of that kind:

| attribute | says |
|---|---|
| `form-help` | what the value is for |
| `form-type` | `int`, `number` (which can have decimals), `node` (the path of a node), `lines` (text of several lines), `color` (`#2f5d8c` or `0xFF2F5D8C`, with a picker beside it) or `file` (see [Files that values point at](#files-that-values-point-at)) |
| `form-min`, `form-max` | limits for an `int` or a `number`. It has to be a number then, also without `form-type` |
| `form-step` | how far a slider or knob moves at a time, such as `0.05`; it doesn't limit what is typed |
| `form-look` | `slider` or `knob`, beside an `int` or a `number` with both limits. Drag a knob up or down, with Shift for small steps; double-click for what it was |
| `form-choices` | what it can be, as a list, or separated by commas or lines; `$(databases#subitems)` offers the names below a node |
| `form-pattern` | what all of a text has to look like, as a regular expression, such as `[a-z][a-z0-9-]*`. Say in `form-help` what that means. An empty value has to match too, but one that isn't set doesn't |
| `form-names` | on a node and not on a value: what the nodes in it can be called, given like `form-choices` |
| `form-each` | on a node: the path of the kind that everything in it is, so that none of them needs an `isa`. What has another kind has to be a kind of that one. If the node has `form-names` too, there is something by each of those names from the start, and nothing of that is stored |
| `form-kind` | the path of a kind: it has to name a node of that kind, and forms offer those there are |
| `form-unique` | `yes` or `true`: no two items of the list are the same |
| `form-max-items` | how many items the list can have, such as `1`; with `form-required` that is exactly one. What is written counts, so a role or another kind is one item, however many nodes are of it |
| `form-unique-in` | the path of a node, such as `sites`: no two of the nodes in it have the same value at this place. Of a list each item counts. Kinds, and values that are not in that node, are left out |
| `form-label` | what to call it, instead of its name |
| `form-required` | `yes` or `true`: it has to be set |
| `form-readonly` | `yes` or `true`: it stays as its kind has it. It can't be changed in the browser, and a value that takes its place elsewhere is something to fix |

```sh
xfg set 'kinds.web.port#form-type' int
xfg set 'kinds.web.port#form-required' yes
xfg check                                    # lists what breaks its rules, and fails if anything does
```

A value that is a number has to stay one, and `true` or `false` is a choice of the two, without a rule. In a list each item
has to follow the rule, and a form has an item on each line, or boxes to tick when there are choices.

A reference in a rule is seen from the value that has the rule, so `^` is the node that the value is in: `form-max = "$(^.memory)"` is the
`memory` beside it.

The browser makes a fitting field of it, refuses a value that breaks its rule, and lists what is left under
"To fix". `xfg set` says so when the value breaks its rule or can't be worked out, but saves it all the same, and so does any
command that makes something wrong elsewhere, such as a service that no longer fits on its host. `xfg gen`
writes nothing until it is put right. `xfg check` also tells when the files can't be made for another reason, such as a `%fail`, and
`xfg gen` tells all that `xfg check` does, on stderr. What a
kind itself lacks is not listed, since that is for the nodes of the kind to fill in. The same goes for a rule that can't be worked
out in a kind or a role because of that, and for what is worked out there and is empty.

A role is there for others to be of. When a value that is worked out in it breaks a rule, but none does in what is of the role,
`check` and `gen` tell of it, and it stops nothing. When it breaks the rule there too, it is only listed there.
What is wrong only because another value has to be set isn't listed: it is right, or listed, once that is set.

`xfg check` also lists each value that can't be worked out, and ends with 1 then. `xfg gen` lists it too, but still makes the files and
ends with 0 if no template reads it. When a template sets something that the value refers to, with `%set` or `%include:..|NAME=..%`, it isn't listed.

A node can have more in it than its kind says, for a template to ask for with `%ifdef:`. But when the kind doesn't
have a name, and nothing reads it either, it is often written wrong. `xfg check`, `xfg gen` and "To fix" tell of those too:

```
site.shop.prot: perhaps a mistake: kinds.web has no 'prot', and nothing reads it. Did you mean 'port'?
```

The same goes for a rule that is written wrong, since it would silently do nothing:

```
kinds.web.port#form-mni: perhaps a mistake: there is no rule 'form-mni', and nothing reads it. Did you mean 'form-min'?
```

`xfg unset 'kinds.web.port#form-mni'` takes it away. An attribute called `min` is told of too. One of your own is not, unless it begins with `form-` or looks like a rule, and no
template or value mentions it.

That breaks no rule, so it doesn't make `xfg check` fail. `xfg set`, `isa`, `do` and `try` say it right away about a name that looks
like one that the kind has, or like a rule. "Nothing reads it" means that no template and no value mentions the name, and that it ends up in no
file. To allow only some names, and have others fail, use `form-names`.

## In the browser

```sh
blood build xfg.web.main -o xfg-web
./xfg-web                                    # http://localhost:8391/, with $XFG_DB or xfg.db
```

`xfg-web` is a program of its own, in [`web`](../web), on top of the same code. It shows each value with where it
comes from, set here or inherited, and what it works out to. Editing an inherited value sets it here, and "Use
inherited" takes that away again. Every edit is a change that `undo` can take back, here or with `xfg`. Both
can be used at the same time: a save is refused if the value was changed after the page was loaded. All that was
changed on a page is saved together, as one change, and the page asks before it is left with something unsaved.

It answers only to this computer and has no login. A value that depends on what a template sets can't always be
worked out on a page.

"Files" lists what `gen` would write and which templates each file comes from. Templates are edited there too,
and what the files become is shown while you type. "Preview" next to a value does the same for a value: it
makes the change, generates everything, shows the lines that differ, and takes the change back. Nothing is
saved until "Save", and the files themselves are written only by `xfg gen`, or by ["Generate"](#writing-the-files-from-the-browser).

"Download all as a zip" gives all files in one, the same as `xfg gen` would write, and named as the database. As with `gen`, nothing
can be left to fix. What a script of `--script` does to the files afterwards is not in it.

A file whose name ends with `.md` is shown formatted, with its headings, lists and tables, and "Show as text" has it as it is
written. HTML in it is not used, only shown, and a link tells where it leads when you point at it.
A file whose name ends with `.svg` is drawn, and "Show as text" has the text to click in. Scripts in it are not run, and what it
asks for from elsewhere is not fetched.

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

The tabs are at the top of every page, with the one that a page belongs to marked, and "To fix" has how much there is. "Add a value" on a
node's page puts something in it.

At the left of a node's page is the whole model as a tree, as it is stored, and at the left of a file or a template are all of
them in their folders. What the page is about is marked and open, and what else is open stays so while you go around.

The [pages that the model describes](#pages-that-the-model-describes) have tabs of their own, before the others. Lists with the same `tab` are together in one, and
those without it are in the first, which is called what `ui.title` says. At the left of these pages is what is in the tab: each
list with its nodes, the one that the page is about marked, and `+` to add one. The title of a list leads to all of it as a table.

"Change this node" on a node's page renames it, sets its kind, moves it among the nodes beside it, or
deletes it with all that is in it. Renaming and deleting always show first what follows and which files change.

### Pages that the model describes

The model can also describe pages for those who shouldn't have to know it, in a node called `ui`. The first tabs then show those, and
the model itself is under "Model". Each node in `ui` is a list of what is in a place, or a page about one place. The shortest is this:

```
ui {
  screens {
    of { value = "screens" }
  }
}
```

Each node in the list has a page with a form for its values, where the [`form-` rules](#rules-for-values) say what they are called and
what there is to choose from: `form-kind = "kinds.source"` gives a choice of the nodes of that kind.

These are for `ui` itself:

| In `ui` | Says |
|---|---|
| `title` | what the first tab is called; `Overview` without it |
| `intro` | a text at the top of that tab |

And these for each list in it:

| Setting | Says |
|---|---|
| `of` | the place whose nodes are listed |
| `at` | instead of `of`: one place, which gets a page of its own |
| `title`, `help` | what the list is called, and a line about it. Without `title` its name is used: `list_screen` is "List screen" |
| `tab` | the tab it is in. Lists with the same one are together, and those without it are in the first |
| `heading` | the value that each node is called by, such as `title`, instead of its name |
| `show` | the values that are columns in the list, with commas between them |
| `fields` | the values on the page of each, in that order. Without it, all are there that aren't `form-readonly` |
| `skip` | names to leave out |
| `order` | `yes`: each page has a choice of what it comes before |
| `new` | the kind that "Add" makes. If other kinds beside it are kinds of it, those are offered instead. `plain` makes a node of no kind. Without `new` or `new_from`, nothing can be added |
| `new_from`, `new_inside` | instead of `new`: a place where each node is a kind to offer, or has one at the path `new_inside` |
| `naming` | how something new gets its name. `letters`: its kind and a letter, `bandA`, `bandB`. `letter`: only the letter. `kind`: as its kind, so there can be one of each. Without it, the page asks |
| `name_help` | what to write as the name, where the page asks |
| `inside` | lists within each node, described in the same way. Their `of` and `at` start at that node, and `this` is the node itself |
| `for` | in `inside`: only for nodes of these kinds, with commas between them |
| `pick` | instead of `new`: boxes to tick, one for each node in that place. What is ticked becomes a node in `of` with the same name |
| `pick_level` | boxes too, for the nodes of another list, given as its path in `ui`. What is ticked becomes a value in `of`, with a letter as its name |
| `pick_within` | with `pick_level`: a list that both are inside of. Only what is in the same node of that is offered |

This model of a festival uses all of them. `xfg import DIR` reads it from `DIR/model.xfg`:

```xfg
kinds {
  concert {
    title { form-required = "yes" }
    start { value = "20:00" form-pattern = "[0-2][0-9]:[0-5][0-9]" form-help = "Such as 20:30." }
    stage { form-kind = "kinds.stage" }
  }
  band { isa = "kinds.concert" }
  dj   { isa = "kinds.concert" start { value = "23:00" } }
  stage {
    title    { form-required = "yes" }
    capacity { value = 200 form-min = 1 }
  }
}
festival {
  name { value = "Summer sounds" }
  year { value = 2027 }
  secret { value = "not for the page" }
}
genres { folk { } jazz { } techno { } }
catalogue {
  piano  { item { amount { value = 1 } } }
  lights { item { amount { value = 8 } } }
}
stages {
  meadow { isa = "kinds.stage" title { value = "The meadow" } capacity { value = 900 } gear { lights { isa = "catalogue.lights.item" } } }
  barn   { isa = "kinds.stage" title { value = "The barn" } }
  spare  { isa = "kinds.stage" title { value = "Not in use" } }
}
days {
  friday {
    concerts {
      A { isa = "kinds.band" title { value = "The Reeds" } stage { value = "stages.meadow" } genres { folk { } } guests { A { value = "Ann on fiddle" } } }
      B { isa = "kinds.dj" title { value = "Night shift" } stage { value = "stages.barn" } genres { techno { } } }
    }
  }
  saturday { concerts { A { isa = "kinds.band" title { value = "Trio Blue" } stage { value = "stages.barn" } } } }
}
ui {
  title { value = "Festival" }
  intro { value = "What is played, when and where." }
  about {
    title { value = "About" }
    at { value = "festival" }                              # one place, and not a list
    fields { value = "name, year" }                        # only these, in this order
  }
  days {
    of { value = "days" }
    new { value = "plain" }                                # Add makes a node of no kind
    name_help { value = "a weekday" }
    inside {
      concerts {
        title { value = "Concerts" }
        help { value = "In the order they are played." }
        of { value = "concerts" }                          # days.friday.concerts, and so on
        new { value = "kinds.concert" }                    # Add offers a band or a dj
        naming { value = "letter" }                        # A, B, C ..
        heading { value = "title" }                        # and is called what its title says
        show { value = "start, stage" }
        order { value = "yes" }
        inside {
          genres { of { value = "genres" } pick { value = "genres" } }
          guests { for { value = "kinds.band" } of { value = "guests" } new { value = "plain" } naming { value = "letter" } }
          clashes {
            title { value = "At the same time as" }
            of { value = "clashes" }
            pick_level { value = "ui.days.inside.concerts" }
            pick_within { value = "ui.days" }              # only those of the same day
          }
        }
      }
    }
  }
  stages {
    tab { value = "Places" }                               # a tab of its own
    of { value = "stages" }
    skip { value = "spare" }
    new { value = "kinds.stage" }
    heading { value = "title" }
    show { value = "capacity" }
    inside {
      gear {
        of { value = "gear" }
        new_from { value = "catalogue" }                   # Add offers piano and lights ..
        new_inside { value = "item" }                      # .. and makes a kind of catalogue.piano.item
        naming { value = "kind" }                          # called piano
        show { value = "amount" }
      }
    }
  }
}
```

The page of a concert then has its values, the boxes of `genres` and `clashes`, the list of `guests` since it is a band, and what it
comes before:

<picture>
  <source srcset="img/festival-dark.png" media="(prefers-color-scheme: dark)">
  <img src="img/festival-light.png" width="810" alt="The page of the concert The Reeds, in the tab Festival, with a tab Places beside it. It has fields for title, start and stage, boxes for genres and for what is at the same time, a list of guests, and a choice of what it comes before.">
</picture>

Values and boxes on a page are saved together, as one change, and the page asks before it is left with something unsaved. Choices
that depend on another value follow it while the page is filled in. [`examples/astros`](../examples/astros) and
[`examples/complete_demo`](../examples/complete_demo) have such pages too.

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
steps are in [`src/migrate.blood`](../src/migrate.blood), which says how to add one. New databases go through the same steps, and
the tests start from every version there has been.

## Text

`export` writes `model.xfg`, `entry/` and `include/` for Git or bulk edits, with a folder for each `/` in the
name of a template; `import` reads them into an
empty database. The database is the original, and the text a copy. `import` also reads the model
files of the original xfg, once they are UTF-8 (`iconv -f ISO-8859-1 -t UTF-8`).

`xfg-web --text DIR` writes the same text to a folder that can have other things in it, see [above](#writing-the-files-from-the-browser).

Comments in a model file become [notes](#notes), and notes are written as comments.
