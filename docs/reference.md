# xfg reference

This reference gives all the details. [The guide](https://epatel.github.io/blood-xfg/) explains the same subjects with
examples and pictures. If xfg is new to you, start with the [README](../README.md).

- [The tree](#the-tree)
- [Text, numbers, true and false, lists](#text-numbers-true-and-false-lists)
- [References](#references)
- [Several nodes at once](#several-nodes-at-once)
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

A model is a tree of nodes. A path, such as `site.shop.port`, gives the name of one node. A node contains attributes.
Each attribute has a name and a value:

| Path | Meaning |
|---|---|
| `site.shop.port` | The node, and its value. The value is the attribute `value` |
| `site.shop.port#unit` | A different attribute of the node. You can use any name. `$(site.shop.port#unit)` reads it |
| `site.shop#isa` | The kind of the node. `xfg isa` sets it |
| `site.shop#note` | Information about the node. See [Notes](#notes) |
| `site.shop.port#form-min` and others | Rules for the value. See [Rules for values](#rules-for-values) |
| `#name` `#path` `#num` `#subitems` | xfg calculates these and does not store them: the last name of the path, the full path, the number of nodes in the node, and their names |
| `#content` | The text of the [file that the value points at](#files-that-values-point-at) |

A name can contain letters of all languages, digits, `-` and `_`. It cannot contain a space or one of these characters:
`. # = $ ( ) { } " % ^ , : \`. The name `this` is not permitted. A node can be without a value. If a path goes through
nodes that do not exist, xfg makes them.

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

### Is-a and has-a

The tree contains two relations at the same time:

- **Is-a** is explicit. You write it with `xfg isa`. It gives the kind of the node, which is its taxonomy.
- **Has-a** is implicit. The position in the tree shows it. `site.books` is in `site`, thus the site has the books. This
  is the topology.

A value can use the two relations. It can inherit from the kind, and refer to the nodes around it with `^`.

### What a node gets from its kind

A node inherits all the contents of its kind, at all levels. A node has only one kind, but a kind can also have a kind.
xfg uses the nearest value:

1. The value that is set at the place itself
2. The value of its kind
3. The value of the kind of that kind

xfg looks for each attribute separately. If you set one value, the node continues to inherit the other values:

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

A node in a different node can have its own kind. That kind has priority over the values that the outer node inherits
there:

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

You cannot remove an inherited node at the place that inherits it. You can only set different values there.

### Commands for the tree

| Command | Function |
|---|---|
| `xfg init` | Makes a new database, `$XFG_DB` or `xfg.db` |
| `xfg set PATH VALUE`, `xfg set PATH#ATTR VALUE` | Sets a value or an attribute. It also makes the nodes of the path that do not exist |
| `xfg unset PATH`, `xfg unset PATH#ATTR` | Removes the value or the attribute at that place. Then the inherited value applies. The node stays |
| `xfg isa PATH KIND` | Sets the kind of the node. If the node does not exist, xfg makes it. Without `KIND`, the command removes the kind |
| `xfg rm PATH` | Removes a node and all the nodes in it. You cannot remove a node that is the kind of a different node |
| `xfg rename PATH NAME`, `xfg move PATH BEFORE` | See [Renaming](#renaming) and [Order](#order) |
| `xfg get PATH` | Shows the calculated value |
| `xfg explain PATH` | Shows the value as you wrote it, the node that it comes from, and the values that it hides |
| `xfg tree PATH` | Shows the stored data, without the inherited data |
| `xfg show PATH` | Tells you about a node. Use it if you do not know the model |
| `xfg card` | Prints a page for agents, with the idea and all the commands |

### As text

`xfg export` writes the tree in this form, and `xfg import` reads it. `isa` and the other attributes are at the same
level as `value`:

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

A value in quotes is text. A value without quotes is a number, `true` or `false`:

```
port  { value = 8080 }
debug { value = true }
title { value = "Who is in space" }
```

You see the difference when a template writes the value for a language. `$(json:port)` gives `8080` for a number, and
`"8080"` for text. `$(port)` is the same for the two types. If a rule needs a number, text that contains a number is
also a number. Such a rule is a limit, or `form-type` with `int` or `number`.

If a value is only one reference, it has the type of the value that it refers to. If there is other text around the
reference, the result is text. xfg keeps a number as you wrote it, for example `-5` or `0.50`. A number such as `007`
must have quotes.

A list can contain items of all these types:

```
hosts { value = ["a.example.org", "$(backup.host)", 8080] }
more  { value = ["$(hosts)", "z.example.org"] }
```

If an item refers to a different list, all the items of that list replace it. Thus `more` has four items. Each language
has its own form of a list:

| Reference | Result |
|---|---|
| `$(json:l)`, `$(dart:l)`, `$(blood:l)` | `["a", 80]` |
| `$(c:l)` | `{"a", 80}` |
| `$(sh:l)` | `'a' 80`, words for a command or for `for` |
| `$(sql:l)` | `'a', 80`, for use in `IN (..)` |
| `$(l)`, `$(xml:l)` | `a,80` |

`%block:hosts%` repeats its lines for each item. There, `$(this)` is the item, and `^` is the node that has the list.
`$(hosts#num)` is the number of items. A list cannot contain a list.

`xfg set port 8081` does not change the type of `port`. If the value is new, its `form-type` gives the type. Without
`form-type`, a new value is text. To give the type, use `--type text`, `number`, `bool` or `list`. Examples are
`xfg set port 8080 --type number` and `xfg set hosts '["a", "b"]' --type list`. You can also write a list with one item
on each line.

## References

`$(path)` gives the value at a path. `$(path#attr)` gives a different attribute. You can put a reference in a reference:
`$($(c).port)`. xfg looks for a path from the current node first, and then from the top of the tree. `this` is the
current node, and `^` is the node that contains it. xfg calculates `#name`, `#path`, `#isa`, `#num` and `#subitems`.
Write `\$(` to get the characters `$(`.

`$(c:path)` writes the value for C. Text becomes a string in quotes. Numbers, `true` and `false` do not change. `json`,
`dart`, `blood`, `sh` and `sql` do the same for those languages. `xml` replaces special characters, but does not add
quotes. You can also use `$(json:..)` for JavaScript. You can use it for Python too, but not for `true` and `false`.

`$(calc:$(n)+1)` calculates a number. The operators are `+ - * /`, and `!` for the remainder. You can use parentheses,
as in `$(calc:($(n)+1)*2)`. If you put `<`, `>`, `<=` or `>=` between two calculations, the result is `true` or `false`,
as in `$(calc:$(port)<1024)`.

If a value or a variable is only a `$(calc:..)`, it is a number, true or false. Thus `$(json:..)` writes it without
quotes. The same applies to `$(index:..)` and `#num`. The results of `format` and `substr` are text.

`$(format:04d,$(n))` adds zeros or spaces in the same way as printf (`d`, `x`, `s`). `$(substr:0,2,$(name))` gives a
part of a text. `calc`, `format` and `substr` use text, not a path.

`$(item:2,colours)` gives the item at position 2 of a list. `$(index:red,colours)` gives the position of `red`. The
first position is 0. For a place that contains nodes, these use the names of the nodes. Thus
`$(index:$(this#name),sites)` is the position of a site in `sites`. If there is no such item, xfg gives an error.

### One of two, a list as text, and the smallest or largest

| Reference | Result |
|---|---|
| `$(if:$(memory)>=2048,big,small)` | The first text if the condition is true. If not, the second text |
| `$(join:tags)` `$(join:tags, and )` | The items of a list with `, ` between them, or with the exact text that is after the comma |
| `$(max:0,$(calc:$(memory)-$(system)))` | The largest number. `min` gives the smallest number |
| `$(max:0,$(all:port,runs))` | The largest of all the numbers. A list gives each number in it |

In `if`, `min` and `max`, always write a value as `$(..)`. All other text is plain text or a number. Use `calc` for a
calculation.

- **The condition** has one of three forms. It can be two numbers with `<`, `>`, `<=` or `>=` between them. It can be
  two texts with `=` or `!=` between them. It can also be one value that is `true` or `false`.
  `$(if:$(tags)=,none,some)` finds out if a value is empty.
- **The result** keeps its type if it is only a number, a list, true or false. `[]` is an empty list. xfg removes the
  spaces around the two texts.
- **xfg calculates only the selected text.** The other text can refer to a node that does not exist. But if no template
  and no part of the model has that name, `xfg check` tells you.
- **A comma** in the result of a `$(..)`, or in parentheses, does not end the first text. The second text can contain
  commas. Parentheses must be in pairs.
- An `if` can contain an `if`: `$(if:$(a),x,$(if:$(b),y,z))`.

`join` uses a path, or one `$(..)` that gives a list, such as `$(join:$(all:#name,runs))`. For a place that contains
nodes, it uses their names. `min` and `max` give an error if there is no number. This occurs in
`$(max:$(all:port,runs))` when `runs` is empty. To prevent this, put a number first. `xfg rename` changes the two sides
of an `if`. If a name without `$(..)` is possibly a reference, it tells you.

In a value, `this` is the node that has the value. This is also true when the node inherits the value. Thus `$(port)` in
`shop.url` is the port of the shop.

## Several nodes at once

A service contains the name of the host that it runs on. With these references, the host can find its services. You do
not write the information two times:

| Reference | Result |
|---|---|
| `$(where:services,on=this)` | A list of the nodes in `services` that have this node in `on`. `on` can be a node, a list of nodes, or a kind of the node, such as `roles.web` |
| `$(all:port,runs)` | A list of the `port` of each node in `runs`. `$(all:#name,runs)` gives their names |
| `$(sum:memory,runs)` | The total of their `memory`. Decimals are exact. The total is 0 if there are no nodes |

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

You can also use this to make a rule for more than one node. Calculate a value from the nodes, and put a rule on that
value. Then `xfg check` shows the values that cause the problem:

```
hosts.web2.needed: '1100' is above 1024: services.api.memory 600 and services.www.memory 500
hosts.web2.ports: '8080' occurs two times: services.api.port and services.www.port
```

If there are more than five values, the message shows the largest ones. If xfg calculated the limit, the message also
explains the limit: `'100' is below 101: 101 is from …`.

If each node must have a different value, you do not need a list. Put `form-unique-in = "services"` on the `domain` of a
kind. The message is then `services.api.domain: 'www.example.org' is also the value of services.www`. For other conditions,
a template can stop with `%fail`. `xfg check` also shows that message.

The nodes are the nodes in a place, or the nodes in a list. The value to read is a path from each node, or an attribute
such as `#name`. If a node does not have the value, xfg ignores that node. `$(runs#num)` is the number of nodes in
`runs`. If the name does not occur in the model, xfg gives an error, because the name is probably incorrect. In `where`,
the text after the first `=` is the value to compare. It can be a node, such as `this`, or a text or number that must be
equal.

A template goes through the nodes with `%block:this.runs%`. There, `$(this)` is the path of one node, and
`%local:$(this)%` makes it the current node. `xfg from`, `xfg uses` and `xfg rename` also follow these references.

xfg looks for a name from the current node first. This can cause a problem if a service has a value with the name
`hosts`. Then `$(where:hosts,runs=this)` in the same node uses that value, and not the `hosts` at the top. The result
can be the error "refers to itself". To correct this, give the value a different name, such as `runs_on`.

## Notes

A note tells the reader the purpose of a node. A note is an attribute. Thus it is in the history, and you can undo a
change to it:

```sh
xfg set screens#note "Tabs come in this order."
```

In a model file, the note is a comment immediately above the node:

```
# Tabs come in this order.
screens {
```

When you import a file, xfg also keeps the comments at other locations. A comment in a node becomes a part of the note
of that node. Comments at the top of the file, with an empty line after them, become the note of the full model. xfg
removes only the comments in a list. A node has the note of its kind, unless it has its own note.

In the browser, you write a note on the page of its node. The editor shows notes together with the values, and the
search finds them. When you select a part of a file, the editor shows the notes about that part.

## Renaming

`xfg rename PATH NAME` gives a node a new name. It also changes everything that refers to the node:

- Nodes that replace its values
- `$(..)` in values and templates
- Tags
- Values that contain its path, or that a user selected by its name

xfg changes a reference only if it means this node at all the places that read it. A different node with the name `port`
does not change. For some names, xfg cannot make the decision. An example is a name that a template makes from parts, or
a name that selects a template. xfg does not change these, and shows them as `look at:`. `xfg undo` removes the full
change.

## Order

Nodes stay in the sequence in which you made them. Inherited nodes come first. If you set a value on an inherited node,
it stays at its inherited position. `xfg move PATH BEFORE` puts a node before the node `BEFORE` in the same place.
`xfg move PATH` puts it last.

## Several changes as one, and scripts

You can make one change from many commands. xfg does all of them or none, and one `xfg undo` removes the full change.
Write the commands in a file, one on each line, or send them through a pipe:

```sh
xfg try do <<'END'                               # the same without try saves it
isa site.sthlm.comp.blog kinds.web
set site.sthlm.comp.blog.port 8080
set 'site.sthlm.comp.blog#note' "Until the shop has one."
END
```

Use quotes as in a shell. `#` starts a comment. xfg does not replace variables: you can write `$(host)` without quotes.
If one command has an error, xfg shows its line and saves nothing.

For scripts, each command gives one of these exit codes:

| Code | Meaning |
|---|---|
| 0 | The command did its work |
| 1 | The command had an error |
| 2 | The command was not written correctly |

`xfg check` and `xfg gen` give 1 if you must correct a value. `xfg try` gives 1 if xfg cannot make the files, or if the
change breaks a rule. Thus `xfg try do FILE && xfg do FILE` saves the change only if it has no errors.

## Templates

Write each tag on its own line.

| Tag | Function |
|---|---|
| `%note% TEXT` | Gives information to the reader of the template. It writes nothing. `xfg show`, `xfg template list` and the browser show the notes at the start of a template |
| `%file:NAME%` … `%endfile%` | Writes a file. `%file+:` adds text to the file |
| `%block:PATH%` … `%endblock%` | Repeats the lines for each node in a place, or for each item of a list. This includes inherited nodes. `this` is the node or the item |
| `%include:TEMPLATE%` | Runs a different template here |
| `%local:PATH%` … `%endlocal%` | Makes a different node the current node, `this` |
| `%fail:TEXT%` | Stops with this message. xfg writes no files |
| `%set:NAME=VALUE%` | Sets a variable. `$(NAME)` reads it |
| `%answers:NAME,NAME%` | Use this at the top of a template that other templates include. Only these variables stay set after the template |
| `%set:PATH#ATTR=VALUE%` | Sets an attribute of that place for the remaining part of this template. The model does not change. Nodes that inherit from that place do not change |
| `%ifin:PATH=LIST%` `%ifnin:PATH=LIST%` | True if the value at PATH is in the list at LIST |
| `%if:A<B%` | True if A is less than B. You can also use `>`, `<=` and `>=`. A and B are numbers, paths or `$(..)` |
| `%ifisa:NODE=KIND%` `%ifnisa:NODE=KIND%` | True if NODE is KIND, or is of that kind. The kind can be indirect, through other kinds. If KIND is the path of a list of nodes, one of them is sufficient |
| `%ifdef:PATH%` `%ifndef:PATH%` `%ifeq:PATH=VALUE%` `%ifneq:PATH=VALUE%` `%iflast%` `%ifnlast%` `%ifreal:PATH%` `%ifnreal:PATH%` | Conditions. Use them with `%else%` and `%endif%` |

`%include:TEMPLATE|A=VALUE|B=VALUE%` sets variables for a template. After that template, the variables have their
previous values again.

If an included template sets a variable, the variable stays set after it. To prevent this, start the template with
`%answers:NAME%`. Then only the variables with those names stay set. `%answers%` without a name keeps none. Thus the
template can use a name such as `SEP`, and has no effect on the template that includes it. The first lines also show the
reader the result of the template. An attribute that the template sets with `PATH#ATTR` always stays set.

In `%if:this.port<1024%`, each side is a number, the path of a number, or a `$(..)`. Thus `%if:this.port<=site.limit%`
compares two values. Use `calc` for a calculation: `%if:this.port>$(calc:$(first)+10)%`. You can use decimals. If a side
is not a number, xfg gives an error. A date is not a number.

`%ifreal:` is true if the data is stored at that place. It is not true for inherited data.

A `\` at the end of a line connects the line to the next line. In a tag, `\%` is the character `%`, as in
`%set:SIZE=50\%%`. Do not put text after the last `%` of a tag. `gen` runs the templates that you stored with `--entry`.
If one of them has an error, `gen` writes nothing. `gen` replaces only a folder that `gen` made.

A template that includes itself can write each item after the items that it needs. It sets a mark on each completed item
with `%set:PATH#ATTR=VALUE%`. For examples, see [`examples/depends`](../examples/depends), and `include/ordered` in
[`examples/codegen`](../examples/codegen). If two items need each other, there is no correct sequence.

If xfg cannot make a file, it writes no files. The error message shows where to look:

- The line of the template
- The incorrect value, if the problem is not in the line
- The current node or list item
- The lines that included the template, with the nearest first

```
xfg: line:1: not found: host, in the value of kinds.web.url (for site.blog; included by part:1, from main:4)
```

### Templates by example

All these examples use this model:

```console
$ xfg init
$ xfg set kinds.web.port 80
$ xfg set site.host example.org
$ xfg isa site.shop kinds.web
$ xfg isa site.blog kinds.web
$ xfg set site.blog.port 8080
```

**One file for each node, and one file with all the nodes.** `site.host` is in the same place as the sites, and
`%ifdef:port%` ignores it. Use `%iflast%` for text between the items:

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

**Conditions** with a number, a text, a kind and a list:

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

**A template that other templates include.** It gets a value and gives a result. Because of `%answers:LINE%`, only
`LINE` stays set:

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

**Add text to a file** that a different template started. Templates run in the sequence of their names. Thus `each` runs
before `more`. `%file:` starts the file again and removes the text that a template added before it:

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

**Stop with a message** for a problem that a rule cannot find:

```console
$ xfg template put stop /dev/stdin --entry <<'END'
%block:site%
%ifdef:port%
%ifeq:port=22%
%fail:$(this#name) cannot use the port of ssh%
%endif%
%endif%
%endblock%
END
$ xfg try set site.shop.port 22
This was only a test. xfg saved nothing.
Then xfg cannot make the files: stop:4: refused: shop cannot use the port of ssh (for site.shop)
xfg: this change gives errors
```

### Commands for templates

| Command | Function |
|---|---|
| `xfg template put NAME FILE` | Stores a file as a template. With `--entry`, `gen` runs the template. With `--part`, it runs only when a template includes it. Without an option, this setting does not change. A new template is a `--part` |
| `xfg template list` | Shows the templates. A `*` shows the templates that `gen` runs |
| `xfg template show NAME` | Prints a template |
| `xfg template edit NAME` | Opens a template in `$EDITOR` |
| `xfg template rm NAME` | Removes a template |

## Rules for values

A rule is an attribute of a value. Nodes inherit rules in the same way as values. Put a rule on a kind one time, and it
applies to all the nodes of that kind:

| Attribute | Function |
|---|---|
| `form-help` | Tells the user the purpose of the value |
| `form-type` | `int`: a whole number. `number`: a number that can have decimals. `node`: the path of a node. `lines`: text with more than one line. `color`: `#2f5d8c` or `0xFF2F5D8C`, with a colour picker. `file`: see [Files that values point at](#files-that-values-point-at) |
| `form-min`, `form-max` | The limits of a number. With a limit, the value must be a number, also without `form-type` |
| `form-step` | The size of one step of a slider or knob, such as `0.05`. It does not limit the numbers that you can write |
| `form-look` | `slider` or `knob`, for a number that has the two limits. Drag a knob up or down. Hold Shift for small steps. Double-click to get the initial value again |
| `form-choices` | The permitted values, as a list, or with commas or line ends between them. `$(databases#subitems)` gives the names of the nodes in `databases` |
| `form-pattern` | A regular expression that the full text must match, such as `[a-z][a-z0-9-]*`. Explain it to the user in `form-help`. An empty value must also match. A value that is not set does not have to match |
| `form-names` | On a node, not on a value: the permitted names of the nodes in it. Write them in the same way as `form-choices` |
| `form-each` | On a node: the path of the kind of all the nodes in it. Thus they do not need `isa`. If a node in it has a different kind, that kind must be of the kind in `form-each`. If the node also has `form-names`, a node with each name is there from the start. xfg does not store these nodes |
| `form-kind` | The path of a kind. The value must be a node of that kind. Forms show the available nodes |
| `form-unique` | `yes` or `true`: all the items of the list must be different |
| `form-max-items` | The maximum number of items in the list. `1` together with `form-required` means exactly one item. xfg counts the items that you wrote. A role or a kind is one item, although many nodes can be of it |
| `form-unique-in` | The path of a node, such as `sites`. The value at this place must be different for each node in it. For a list, xfg compares each item. The rule ignores kinds, and values that are not in that node |
| `form-label` | A name to show for the value |
| `form-required` | `yes` or `true`: you must set the value |
| `form-readonly` | `yes` or `true`: the value of the kind applies. You cannot change it in the browser. If you set a different value in another way, xfg shows it as an error |

```sh
xfg set 'kinds.web.port#form-type' int
xfg set 'kinds.web.port#form-required' yes
xfg check                                    # lists what breaks its rules, and fails if anything does
```

Some rules apply automatically. A number must stay a number. For `true` or `false`, those two are the permitted values.
In a list, each item must obey the rule. A form shows one item on each line. If there are permitted values, it shows
checkboxes.

xfg reads a reference in a rule from the value that has the rule. Thus `^` is the node that contains the value:
`form-max = "$(^.memory)"` uses the `memory` in the same node.

### When a value breaks a rule

- **The browser** makes the correct type of field, and refuses a value that breaks its rule. "To fix" shows the values
  that you must correct.
- **`xfg set`** saves the value, and tells you if it breaks its rule or if xfg cannot calculate it. Each command also
  tells you if it causes a problem at a different place. An example is a service that is too large for its host.
- **`xfg gen`** does not write files until you correct the values. It shows all the messages of `xfg check` on stderr.
- **`xfg check`** also tells you if there is a different reason that xfg cannot make the files, such as a `%fail`.

xfg does not show the values that are missing in a kind, because the nodes of the kind must set them. It also does not
show a rule in a kind or a role that needs such a value. The same applies to a calculated value that is empty there.

A role is a node that other nodes are of. Sometimes a calculated value breaks a rule in the role, but not in the nodes
of the role. Then `check` and `gen` show it, but it does not stop them. If the value also breaks the rule in those
nodes, xfg shows it only there. If a value is incorrect only because a different value is not set, xfg does not show it.
After you set the other value, the first value is correct, or xfg shows it.

`xfg check` also shows each value that xfg cannot calculate, and gives exit code 1. `xfg gen` shows it too. But if no
template reads the value, `xfg gen` makes the files and gives exit code 0. If a template sets the necessary data with
`%set` or `%include:..|NAME=..%`, xfg does not show the value.

### Names that are possibly incorrect

A node can contain more nodes than its kind. A template can look for them with `%ifdef:`. But if the kind does not have
the name, and nothing reads it, the name is possibly incorrect. `xfg check`, `xfg gen` and "To fix" show these names:

```
site.shop.prot: possibly incorrect: kinds.web has no 'prot', and nothing reads it. Did you mean 'port'?
```

The same applies to a rule with an incorrect name, because that rule has no effect:

```
kinds.web.port#form-mni: possibly incorrect: there is no rule 'form-mni', and nothing reads it. Did you mean 'form-min'?
```

`xfg unset 'kinds.web.port#form-mni'` removes it. xfg also tells you about an attribute with the name `min`. It does not
tell you about your own attributes. There are two exceptions: a name that starts with `form-`, and a name that is almost
the same as a rule, if no template or value contains it.

These names do not break a rule. Thus they do not cause an error in `xfg check`. If the name is almost the same as a
name in the kind or a rule, `xfg set`, `isa`, `do` and `try` tell you immediately. "Nothing reads it" means that no
template and no value contains the name, and that no file uses it. To permit only some names, use `form-names`. Then
other names are errors.

## In the browser

```sh
blood build xfg.web.main -o xfg-web
./xfg-web                                    # http://localhost:8391/, with $XFG_DB or xfg.db
```

On a Mac, [`wrappers/macos`](../wrappers/macos/README.md) puts this editor in an app. The app can also
[import text](#text).

`xfg-web` is a different program, in [`web`](../web), that uses the same code. It shows each value, its result, and
where it comes from. A value is set at this place, or it is inherited. If you edit an inherited value, you set the value
only here. "Use inherited" removes your value. You can undo each change in the browser or with `xfg`.

You can use the two programs at the same time. If a value changed after you opened the page, the editor does not save
your value. The editor saves all the changes on a page together, as one change. If there are changes that you did not
save, the page asks before you leave it.

The editor accepts connections only from this computer, and has no login. If a value uses data that a template sets, a
page cannot always calculate the value.

### Files, templates and previews

"Files" shows the files that `gen` writes, and the templates of each file. You can also edit the templates there. The
editor shows the new files while you write. "Preview" does the same for a value. It makes the change, makes all the
files, shows the lines that are different, and removes the change. The editor saves nothing until you click "Save". Only
`xfg gen` and ["Generate"](#writing-the-files-from-the-browser) write the files to the disk.

"Download all as a zip" gives all the files in one zip file. They are the same files that `xfg gen` writes. The zip file
has the name of the database. As for `gen`, you must first correct all the values. If you use `--script`, the zip file
does not contain the changes that the script makes to the files.

- **Markdown.** The editor shows a file with a name that ends with `.md` with its headings, lists and tables. It shows
  HTML in the file as text. When you point at a link, you see its address.
- **SVG.** The editor draws a file with a name that ends with `.svg`. It does not run scripts in the file, and does not
  get data from other addresses.
- "Show as text" shows the text of these files. You can click that text.

The editor shows colours in files, previews and templates if [highlight.js](https://highlightjs.org) knows the language.
The end of the file name gives the language. In a template, tags and references have their own colours. That script is a
part of `xfg-web`. `sh web/highlight.sh VERSION` gets a different version of it.

### Click text in a file

Click text in a file to see what made it:

- The value that it comes from, and where that value is set
- The node that the text is for
- The conditions that have an effect on the text
- The line of the template

Text with a line below it comes from the model. The editor also marks the other text that comes from the same location.
"Where it is used", on the page of a node, gives the opposite information. It shows each line, in all files, that comes
from the node or is there because of the node. For a kind, this includes the nodes that inherit from it.

**Change the value.** You can do this adjacent to the file. The editor shows each line that changes, in all files, and
saves nothing until you click "Save". You can change an inherited value only here, or at its source for all the nodes
that inherit it. You can also change a name. Then the editor shows everything that refers to the name, and the items
that you must examine.

**Change the template.** You can change the line of the template that wrote the text. You can replace it with more than
one line, or remove it. You can also click an empty line. The editor shows how many times the template writes that line,
because a change has an effect on all of them. If xfg cannot make the files with the new line, the editor refuses it.

**See why the text is there.** "Why it is here" shows the loops, conditions and includes that contain the text, with the
outermost first. Open one to change it. You can also remove it together with its end tag.

**Remove a node.** You can remove the node that a text is for, or a value that is set at that place. The editor first
shows what it removes from each file, and what refers to the node. You can remove the node although the files need it.
Then "To fix" shows the errors. Each value there has a field, and you can save all the changed values together.

**See the lines that are not in the file.** "Show lines that are not in the file" is above the file. It shows, in grey, the
lines that conditions and empty loops removed. Click a line to see what removed it, and to set the value that it needs.

**Add a node to a loop.** Open the loop, give the name of the new node, and select its kind. The editor asks for the
values that the kind requires. It shows what the new node adds to each file. The initial selections are the same as in
the adjacent node.

`src/origin.blood` finds where each part of a file comes from. It does this only when it is necessary.

### Find your way

The tabs are at the top of each page. The current tab has a mark. "To fix" shows the number of errors. "Add a value", on
the page of a node, puts a new value in the node.

On the left of the page of a node is the full model as a tree. It shows the stored data. On the left of a file or a
template are all the files or templates in their folders. The current item is open and has a mark. Folders that you open
stay open.

The [pages that the model describes](#pages-that-the-model-describes) have their own tabs, before the other tabs. Lists
with the same `tab` are together in one tab. Lists without `tab` are in the first tab, and `ui.title` gives the name of
that tab. On the left of these pages are the lists of the tab, with their nodes. The current node has a mark. `+` adds a
node. Click the name of a list to see the full list as a table.

"Change this node" is on the page of a node. Use it to give the node a new name, set its kind, move it or delete it. The
editor also deletes all the nodes in it. Before you give a new name or delete, the editor always shows the effect on the
model and the files.

### Pages that the model describes

Some users do not have to know the model. The model can describe pages for them, in a node with the name `ui`. The first
tabs show those pages, and the model is in the tab "Model". Each node in `ui` is a list of the nodes in a place, or a
page about one place. This is the shortest description:

```
ui {
  screens {
    of { value = "screens" }
  }
}
```

Each node in the list has a page with a form for its values. The [`form-` rules](#rules-for-values) give the names of
the values and the permitted values. For example, `form-kind = "kinds.source"` lets the user select one of the nodes of
that kind.

These settings are for `ui`:

| In `ui` | Function |
|---|---|
| `title` | The name of the first tab. Without it, the name is `Overview` |
| `intro` | A text at the top of that tab |

These settings are for each list in `ui`:

| Setting | Function |
|---|---|
| `of` | The place that contains the nodes of the list |
| `at` | An alternative to `of`: one place, which gets its own page |
| `title`, `help` | The name of the list, and a line of text about it. Without `title`, the list uses the name of its node: `list_screen` becomes "List screen" |
| `tab` | The tab of the list. Lists with the same tab are together. Lists without it are in the first tab |
| `heading` | The value to show as the name of each node, such as `title` |
| `show` | The values that are columns in the list, with commas between them |
| `fields` | The values on the page of each node, in that sequence. Without it, the page shows all the values that are not `form-readonly` |
| `skip` | The names that the list does not show |
| `order` | `yes`: on each page, the user can select the node that comes after this node |
| `new` | The kind that "Add" makes. If there are other kinds of that kind in the same place, the user selects one of those. `plain` makes a node without a kind. Without `new` or `new_from`, the user cannot add a node |
| `new_from`, `new_inside` | An alternative to `new`: a place where each node is a kind that the user can select, or has a kind at the path `new_inside` |
| `naming` | How a new node gets its name. `letters`: its kind and a letter, `bandA`, `bandB`. `letter`: only the letter. `kind`: the name of its kind, thus there can be only one node of each kind. Without it, the page asks for the name |
| `name_help` | The help text for the name, when the page asks for it |
| `inside` | Lists in each node, with the same settings. The paths in their `of` and `at` start at that node, and `this` is the node |
| `for` | In `inside`: shows the list only for nodes of these kinds, with commas between them |
| `pick` | An alternative to `new`: checkboxes, one for each node in that place. If the user selects one, xfg makes a node in `of` with the same name |
| `pick_level` | Also checkboxes, for the nodes of a different list. Give the path of that list in `ui`. If the user selects one, xfg makes a value in `of` with a letter as its name |
| `pick_within` | With `pick_level`: a list that contains the two lists. The checkboxes show only the nodes that are in the same node of that list |

This model of a festival uses all the settings. `xfg import DIR` reads it from `DIR/model.xfg`:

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

The page of a concert then shows its values, and the checkboxes of `genres` and `clashes`. It shows the list of
`guests`, because this concert is a band. It also shows the concert that comes after it:

<picture>
  <source srcset="img/festival-dark.png" media="(prefers-color-scheme: dark)">
  <img src="img/festival-light.png" width="810" alt="The page of the concert The Reeds, in the tab Festival, with a tab Places beside it. It has fields for title, start and stage, boxes for genres and for what is at the same time, a list of guests, and a choice of what it comes before.">
</picture>

The page saves its values and checkboxes together, as one change. If there are changes that you did not save, the page
asks before you leave it. If the permitted values of a field use a different value, they change while the user fills in
the form. [`examples/astros`](../examples/astros) and [`examples/complete_demo`](../examples/complete_demo) also have
pages of this type.

### Writing the files from the browser

```sh
./xfg-web --out DIR                          # the folder that "Generate" writes
./xfg-web --out DIR --script FILE            # a shell script writes it: sh FILE DIR
```

"Generate" shows how the files in DIR will change. It writes them after you confirm. First, "To fix" must be empty. It
shows the values that break their rules, and other problems that prevent the files.

Use a script if `xfg gen` is not sufficient. The script gets the folder as its argument, and `XFG_DB` and `XFG` are set.
`xfg-web` first runs the script on a temporary folder, to see which files it writes.

```sh
./xfg-web --out DIR --text DIR               # and the model and templates as text, for Git
```

With `--text`, "Generate" writes `model.xfg`, `entry/` and `include/` to that folder, and the files of the
[modules](#more-than-one-file). It first shows how they will change. It does not change other files in the folder, such
as pictures. You can use `--text` with or without `--out`. If the folder contains a `.xfg` file that did not come from
this database, the editor stops. It accepts new files in `modules/`.

The database keeps a record of the text that it wrote. If a different person changed the text after that, the page shows
those changes. This can occur after a `git pull`. "Take these changes" puts them in the database as one change, which
you can undo. The editor compares each value, note, kind, position and template with the database. Thus it asks you only
about the items that changed on the two sides. If a node has a new name in the text, the editor sees one removed node
and one new node. If the text contains changes that are not in the database, the editor asks before it replaces the
text.

You set all these options when you start `xfg-web`. A page cannot change them.

## Files that values point at

If the `form-type` of a value is `file`, the value is the path of a file. The path starts at the folder of the database.
In the browser, "Choose…" shows the available files. A template can use the path, and the text of the file:

```sh
xfg set 'page.body#form-type' file
xfg set page.body texts/welcome.html
```

`$(page.body)` is `texts/welcome.html`. `$(page.body#content)` is the text of the file, without the last line end. xfg
does not replace references in that text. `$(json:page.body#content)` writes the text for a language, the same as for
other values. A list can also contain files. Then `%block:page.parts%` gives `$(this#content)` for each file.

xfg reads only the files that such a value points at. The maximum size is 1 MB for each file. xfg does not read files
outside the folder: it refuses `..` and full paths. `xfg check` and "To fix" show the files that do not exist. The files
are not a part of the database. Thus an export does not contain them, and undo does not change their contents.

## History

Each command that changes data is one change in the database. `xfg log` shows the changes, with the newest first.
`xfg log PATH` shows the changes at a path and below it. `xfg undo` removes the last change. `xfg redo` makes it again,
until you make a different change. The two commands tell you what they did, and show the new condition. If a different
SQLite tool changed the same rows, undo stops and does not change them. An export does not contain the history.

## Upgrades

A new version of xfg upgrades an old database when it opens it. It does the full upgrade or no upgrade. After that, the
old version of xfg cannot open the database.

To go back to an old version, `export` with the new version and `import` with the old version. The old version cannot
read the data types that it does not know:

- Version 3 of the database added numbers, `true` and `false` without quotes.
- Version 4 added lists.
- Version 5 added the record of the text that xfg wrote last.
- Version 6 added the [file that each part came from](#more-than-one-file).
- Version 7 added the text of each [module](#modules) as it was installed.

The steps are in [`src/migrate.blood`](../src/migrate.blood). That file also tells you how to add a step. New databases
go through the same steps. The tests start from each version.

## Text

`export` writes `model.xfg`, `entry/` and `include/`. Use them with Git, or to make many changes. If the name of a
template contains `/`, `export` makes a folder. `import` reads the files into an empty database. The database is the
primary data, and the text is a copy.

`import` also reads the model files of the original xfg. First change their encoding to UTF-8
(`iconv -f ISO-8859-1 -t UTF-8`).

### More than one file

The text of a model can be in more than one file. `import` reads all the `.xfg` files in the folder and in the folders in
it, and makes one tree from them. It reads `model.xfg` first, and then the other files in the order of their names. It
does not read files and folders with a name that starts with a dot.

For each node, kind, value, comment and template, xfg remembers the file that it came from. `export` writes each part to
that file again. Thus a folder can contain modules:

```text
model.xfg                      your own model
entry/page
modules/blog/model.xfg         the parts that the blog adds, at any location in the tree
modules/blog/entry/blog/list   the templates of the blog
modules/blog/include/blog/post
```

- Two files can add different things to the same node. If they set the same value in different ways, `import` stops and
  tells you the names of the two files. If the two values are the same, the value stays in the first file.
- A template can be in one location only.
- New nodes, values and templates are a part of your own model, also if you put them in a node of a module.
- A value that you change stays in its file. If you remove a value and set it again, the value is new.
- If nodes from different files are mixed in one place, `import` puts them in the order in which it reads the files.
- The name of the file is not an attribute. Thus you can use the name `filename` for your own data. The original xfg
  kept the name of the file in this attribute, and `import` keeps the attribute as a usual value.

### Modules

A module is a part of a model that you can add and remove. It is a folder with `.xfg` files, and with templates in
`entry` and `include`. Its nodes can be at any location in the tree. This module adds a blog to a site:

```console
$ xfg init
$ xfg set 'kinds.page#title' Page
$ xfg isa site.home kinds.page
$ mkdir -p parts/blog/entry/blog
$ cat > parts/blog/model.xfg <<'END'
# A blog, version 1.

site {
  blog {
    isa = "kinds.page"
    posts = 10
  }
}
END
$ printf '%%file:blog.txt%%\n$(site.blog#posts) posts\n%%endfile%%\n' > parts/blog/entry/blog/page
$ xfg module add parts/blog
added the module blog
$ xfg module list
blog  # A blog, version 1.
```

| Command | Function |
|---|---|
| `xfg module add DIR` | Adds the module in the folder DIR. The module gets the name of the folder, or the name after `--name` |
| `xfg module list` | Shows the modules, and the first comment of each module |
| `xfg module rm NAME` | Removes the module |

Each command is one change, and `xfg undo` removes it. Write `try` before the command to see its effect on the files:

```console
$ xfg set 'site.blog#posts' 20
$ xfg try module rm blog
This was only a test. xfg saved nothing.
this removes your changes in the module: site.blog#posts
1 of 1 file will change.

blog.txt, not made any more
- 20 posts
```

- `module add` does not replace data. If the module sets a value that the model has already, and the two values are
  different, xfg stops and tells you the names of the two files. It also stops if a template has a name that is in use.
- `module rm` removes only the parts that came from the module. If you put your own values in a node of the module, the
  node stays, with only your values.
- If a different part of the model needs the module, `module rm` stops and tells you which part.

To update a module, use `module add` again with the new version. xfg compares the new version with the version that you
installed, and keeps your changes. If an item changed on the two sides, xfg stops and shows the item. Then use `--mine`
to keep your version of all these items, or `--theirs` to take the new version.

A module that came from `import`, or from the text folder of the editor, has no installed version. Thus the first update
asks about all the items that are different. It does not remove the items that are not in the new version.

`xfg-web --text DIR` writes the same text to a folder that can contain other files. See [Writing the files from the
browser](#writing-the-files-from-the-browser).

Comments in a model file become [notes](#notes), and `export` writes notes as comments.
