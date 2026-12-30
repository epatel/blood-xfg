# xfg

A program, `xfg`, that keeps a description of a system in one SQLite file and generates its source code and
setup files. One value can end up in many files, so change the description, not the files.

## The idea

- A model is a tree of nodes. A path such as `screens.people.title` names one, and it can have a value.
- A node can be a kind of another (`isa`). It then has everything that one has, until it sets its own.
- Values can refer to other values: `$(host):$(port)`.
- `PATH#NAME` is another attribute than the value. `#note` says why something is as it is, and `#form-…`
  are rules for what a value can be.
- Templates, in the same database, write the files.

## How to work

1. `xfg show`: what this model is for, what is in it, and which files it makes. Don't begin with `tree` or `export`.
2. `xfg show PATH`: one node, what its values can be, and how to make another like it.
3. `xfg uses PATH`: the lines of the files that it ends up in. Look before you change something.
   `xfg from FILE:LINE` goes the other way: what made that line of a generated file, and how to change it.
4. Put `try` before a command that changes something, `xfg try set PATH VALUE`, to see how the files would differ. It
   saves nothing. Then change it with `set`, `isa`, `rename`, `rm` or `template put`. Each is one change, and `xfg undo` takes back the last.
5. `xfg check` lists the values that break their rules or can't be worked out, why the files can't be made if so, and names that are perhaps written wrong. `xfg gen DIR` makes
   the files, unless a value breaks its rule, and tells the same on stderr. It replaces all of DIR,
   but only if xfg made it. If the project has a script for this, use that.
6. When you find out why something is as it is, write it: `xfg set 'PATH#note' '…'`, or a `%note%` line at the
   top of a template.

The database is `$XFG_DB`, or `xfg.db` in the current folder. Use the commands, not SQL: they keep the history.
Quote what has `$(` or `#` in it with `'…'`, or the shell changes it.

To add one more of something, make it a kind of what the others are a kind of, not of one of them:
`xfg isa screens.crew kinds.list_screen`.

What takes several commands can be one change, which is made in full or not at all. Write them in a file, one on each
line, without `xfg` and quoted as in a shell. See what they do with `xfg try do FILE`, and make it so with `xfg do FILE`.
A `template put NAME FILE` can be one of them, with FILE from the folder you are in. They can also be piped in:

```sh
xfg try do <<'END'
isa screens.crew kinds.list_screen
set screens.crew.title Crew
set 'screens.crew#note' 'Only those on duty.'
END
```

Every command ends with 0 when it did what it says, 1 when it failed, and 2 when it was written wrong. `check` ends with 1
when there is something to fix, and `try` when the files couldn't be made or something new would break a rule, so
`xfg try do FILE && xfg do FILE` only saves what does well. `set` and the others also tell what they break elsewhere, but end with 0.

To add a new sort of something, find the kind that is closest. Make the new one a kind of it if it is a special case of
it, and otherwise a kind of what the closest is a kind of: `xfg isa kinds.NEW BASE`. Set what those of it have in common, and give what is new a rule. `xfg set 'kinds.NEW.columns#form-help'
'…'` is enough to say that there is a `columns`. See with `xfg template show NAME` how templates use such kinds.

## From nothing

```sh
xfg init
xfg do <<'END'
set 'kinds.site.port#form-type' int
set kinds.site.port 80
isa sites.shop kinds.site
isa sites.blog kinds.site
set sites.blog.port 8080
END
cat > ports.txt <<'END'
%block:sites%
%file:$(this#name)/port.conf%
listen $(port);
%endfile%
%endblock%
END
xfg template put ports ports.txt --entry
xfg gen out
```

This makes `out/shop/port.conf` with `listen 80;`, and one for the blog with 8080.

## Lists

`xfg set services.api.on '["hosts.web1", "hosts.web2"]' --type list` makes a list. Without `--type list` it is text, unless
the value is a list already, also in its kind: an empty one there, `[]`, saves everyone from saying it. Commas alone don't
make a list. `--type` can also be `text`, `number` or `bool`. A rule such as `#form-kind` goes for each of the items. In a list, a reference to another list, as in `'["$(ssh_port)", "$(all:port,runs)"]'`, stands for all that is in it: there are no lists in lists.

## Commands

| Command | Does |
|---|---|
| `xfg init` | Make a new database |
| `xfg set <path> <value> [--type …]` | Set PATH or PATH#ATTR |
| `xfg unset <path>` | Remove a stored value, so the inherited one shows |
| `xfg isa <path> [base]` | Make PATH a kind of BASE; without BASE, of nothing, and a new PATH is then an empty node |
| `xfg card` | Print what an agent, or anyone new, needs to know of xfg; it needs no database |
| `xfg show [path]` | Tell what the model is and makes; with PATH, what is known of one node |
| `xfg uses <path>` | Tell which lines of the files PATH ends up in |
| `xfg from <line>` | Tell what made a line of a generated file, such as lib/app.dart:56 |
| `xfg get <path>` | Print an expanded value |
| `xfg explain <path>` | Say where a value comes from |
| `xfg tree [path]` | Show the stored nodes |
| `xfg rm <path>` | Remove a node and everything below it |
| `xfg rename <path> <name>` | Give PATH another NAME, and change what refers to it |
| `xfg move <path> [before]` | Move PATH before its sibling BEFORE; without BEFORE, last |
| `xfg do [file]` | Run the commands in FILE, one on each line, or those piped in, as one change: all or none |
| `xfg try <command…>` | Tell what COMMAND would do to the files, and save nothing: xfg try set PATH VALUE |
| `xfg undo` | Take back the latest change |
| `xfg redo` | Make the change that was undone last again |
| `xfg log [path]` | List the changes, newest first; with PATH, those at or below it |
| `xfg check` | List the values that break their form- rules, and names that are perhaps wrong |
| `xfg gen [dir]` | Generate files into DIR |
| `xfg export <dir>` | Write the database as text files |
| `xfg import <dir>` | Fill an empty database from text files |
| `xfg template list` | List the templates; * marks the ones that gen runs |
| `xfg template show <name>` | Print a template |
| `xfg template put <name> <file> [--entry] [--part]` | Store a file as a template; one that is there already stays run by gen, or only included, as it was |
| `xfg template edit <name>` | Edit a template with $EDITOR |
| `xfg template rm <name>` | Remove a template |

`<…>` has to be there, and `[…]` can be left out.

## Rules

| Rule | Says |
|---|---|
| `#form-help` `#form-label` | what it is for, and what to call it |
| `#form-type` | `int`, `number` (so `$(json:..)` of it has no quotes), `node` (a path), `lines`, `color` or `file` |
| `#form-min` `#form-max` `#form-step` | the limits of a number, and how far a slider moves |
| `#form-choices` | a list, or separated by commas; `$(databases#subitems)` is the names in a node |
| `#form-pattern` | what all of a text has to look like, as a regular expression: `[a-z][a-z0-9-]*` |
| `#form-names` | on a node: what those in it can be called, given like `#form-choices` |
| `#form-each` | on a node: the path of a kind that all in it are, without `isa`. With `#form-names` they are all there from the start: 16 steps in two lines |
| `#form-kind` | it names a node of this kind |
| `#form-unique` `#form-max-items` | `yes`: no two items of the list are the same; how many items it can have, such as `1` |
| `#form-unique-in` | the path of a node: no two of those in it have the same value here, as for the domains in `sites` |
| `#form-required` | `yes`: it has to be set. A list then has an item, so with `#form-max-items` `1` it has exactly one |
| `#form-readonly` | `yes`: it stays as its kind has it, as for what is worked out |
| `#form-look` | `slider` or `knob`, in the browser |

A reference in a rule is seen from the value, so what is beside that starts with `^.`: `#form-max` can be `$(^.memory)`.

`xfg set` saves what breaks a rule too, and says so. `xfg check` lists all that does, where it is written. What a kind only lacks
is not listed, since that is for those of the kind to say. A name that the kind doesn't have, and that nothing reads, is listed
as "perhaps a mistake", and so is a rule that is written wrong, such as `form-mni`, since it does nothing. That alone doesn't make `check` fail, so read what it says.

## References

| | |
|---|---|
| `$(path)` `$(path#attr)` | a value; tried from the current node, then from the top. They nest: `$($(c).port)` |
| `this` `^` | the current node, and the one it is in: `$(this#name)`, `$(^.host)` |
| `#name` `#path` `#isa` `#num` `#subitems` | worked out for every node |
| `$(dart:path)` | quoted for that language; also `c`, `json`, `blood`, `sh`, `sql` and `xml` |
| `$(where:services,on=this)` | a list of the nodes in `services` whose `on` is or lists this node, or a kind of it |
| `$(all:port,runs)` `$(sum:memory,runs)` | the `port` of each node that `runs` lists, or that is in it; their `memory` added up. `$(all:#name,runs)` is their names |
| `$(if:$(a)<$(b),X,Y)` | X or Y. Also `>` `<=` `>=`, and as text `=` `!=`; or `$(if:$(on),X,Y)` if `on` is true or false |
| `$(join:runs)` `$(join:runs, and )` | the items of a list as text, with `, ` or what is after the comma between them |
| `$(max:0,$(n))` `$(min:$(all:port,runs))` | the largest or smallest of numbers, also of those in lists |
| `$(calc:$(n)+1)` `$(format:04d,$(n))` `$(substr:0,2,$(s))` | work on text, see below |

`calc` has whole numbers only: `+ - *`, `/` which drops the rest, and `!` for that rest, so 7!4 is 3. Parentheses work as
usual: `$(calc:($(n)+1)*2)`. Two sums with `<`, `>`, `<=` or `>=` between them give `true` or `false`: `$(calc:$(port)<1024)`. A value that is only a `$(calc:..)` is a number or true or false, so `$(json:..)` of it has no quotes. `$(substr:FIRST,LAST,TEXT)` has the characters from FIRST to LAST, both included and counted from 0: `$(substr:0,1,E#2)` is `E#`. `$(format:04d,7)` is `0007`; also `x` for hexadecimal, and `s`. In `if`, `min` and `max` a value is always `$(..)` and anything else is plain text; a sum needs `calc`. What `if` gives stays a number or a list, `[]` is an empty list, and only the side that is chosen is worked out. X can have a comma only in a `$(..)` or in parentheses. `$(join:$(all:#name,runs))` names what runs here, and `$(if:$(runs)=,-,$(join:runs))` is `-` for an empty list.
`$(item:N,PATH)` is what is at N in the list at PATH, and `$(index:TEXT,PATH)` where TEXT is in it, both counted from 0. If PATH has nodes and no list, it is their names: `$(index:$(this#name),sites)` is the place of a site. What isn't there is an error. To read a value of a node that a list names, and to keep a number between two limits: `$(max:128,$(min:4096,$(calc:$($(item:0,on).memory)/4)))` is a quarter of the `memory` of the first host in `on`, from 128 to 4096.
With `where`, `all` and `sum` a host can say what services say of it, and have a rule about it: `needed` is `$(sum:memory,runs)`, with
`#form-max` `$(^.memory)`. A node without the value is left out, and `$(runs#num)` counts the nodes in `runs`. In a template `%block:this.runs%` goes through the paths, so put `%local:$(this)%` inside it to read what each node has.
A name is tried from the current node first: a value of your own called `hosts` hides the `hosts` at the top, which often ends in "refers to itself". Call it something else, such as `runs_on`.

`\$(` is a plain `$(`, as a shell script needs: `cd "\$(dirname "$0")"`. A `$` without `(` is only that.

In a value, `this` is the node that the value is in: `$(port)` in `shop.url` is the port of the shop, also when `url` is
inherited from a kind.

## Templates

A tag has a line to itself. `gen` runs the templates that are stored with `--entry`; the others are included.

| Tag | Does |
|---|---|
| `%note% TEXT` | says something to who reads the template, and writes nothing |
| `%file:NAME%` … `%endfile%` | writes a file; `%file+:` adds to it |
| `%block:PATH%` … `%endblock%` | once for each node in PATH, or each item of a list, as `this` |
| `%include:TEMPLATE%` | runs another template here |
| `%local:PATH%` … `%endlocal%` | makes another node `this` |
| `%set:NAME=VALUE%` | a variable, read as `$(NAME)`. It holds from there on, also after the loop that it is set in |
| `%answers:NAME,NAME%` | at the top of a template that others include: only these variables are still set when it is done |
| `%fail:TEXT%` | stops everything with this message, for what no rule can say |
| `%ifdef:PATH%` `%ifndef:PATH%` `%ifeq:PATH=VALUE%` `%ifneq:PATH=VALUE%` `%iflast%` `%ifnlast%` | chooses, with `%else%` and `%endif%` |
| `%ifreal:PATH%` `%ifnreal:PATH%` | if PATH is stored right there, and not only inherited |
| `%ifin:PATH=LIST%` `%ifnin:PATH=LIST%` | if the value at PATH is one of those in the list at LIST |
| `%if:A<B%` | if A is below B; also with `>`, `<=` and `>=`. Each is a number, a path or a `$(..)` |
| `%ifisa:NODE=KIND%` `%ifnisa:NODE=KIND%` | if NODE is KIND, or a kind of it at any distance. KIND can be the path of a list of nodes: then if it is of one of them |

`%include:TEMPLATE|A=VALUE|B=VALUE%` sets variables that are put back as they were when that template is done.
Begin each template that others include with `%answers:NAME%`, or `%answers%` if it only writes text. Then nothing else that it
sets can disturb who includes it. Without that line all that it sets stays set. It can read what was set before it either way.

In `%ifeq:PATH=VALUE%` the left side is a path and the right side is text, so to compare with another value it is
`%ifeq:this=$(other)%`. It fails if there is nothing at PATH; ask that with `%ifdef:PATH#value%` around it.
In `%if:A<B%` both sides are numbers, with decimals or not: `%if:this.port<=site.limit%`. A sum needs `calc`: `%if:$(calc:$(port)+1)<1024%`.
`%ifdef:this.icon#value%` asks if `icon` has a value. Without `#value`, a rule for `icon` in its kind is enough.
A `\` at the end of a line joins it to the next. In a tag `\%` is a plain `%`: `%set:SIZE=50\%%`. After the last `%` of a tag there can be nothing.
