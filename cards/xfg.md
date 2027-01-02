# xfg

`xfg` is a program that keeps the description of a system in one SQLite file. It makes source code and configuration files from the description. One value can be in many files. Thus change the description, not the files.

## The idea

- A model is a tree of nodes. A path such as `screens.people.title` gives the name of a node. A node can have a value.
- **Is-a** is explicit. `isa` gives a node a kind, which is a different node. The node inherits all the contents of its kind, until it sets its own values.
- **Has-a** is implicit. The position in the tree shows what contains a node, and what the node contains.
- A value can refer to other values: `$(host):$(port)`.
- `PATH#NAME` is an attribute that is not the value. `#note` tells the purpose of a node. `#form-…` attributes are rules for the value.
- Templates, in the same database, write the files.

## Procedure

1. `xfg show` tells you the purpose of the model, its contents and its files. Do not start with `tree` or `export`.
2. `xfg show PATH` tells you about one node, its permitted values, and how to make a node of the same type.
3. `xfg uses PATH` shows the lines of the files that use the node. Do this before you change a node. `xfg from FILE:LINE` does the opposite. It shows what made a line of a file, and how to change it.
4. Write `try` before a command to see its effect on the files: `xfg try set PATH VALUE`. This saves nothing. Then make the change with `set`, `isa`, `rename`, `rm` or `template put`. Each command is one change, and `xfg undo` removes the last change.
5. `xfg check` shows incorrect values, values that it cannot calculate, problems that prevent the files, and names that are possibly incorrect. `xfg gen DIR` shows the same on stderr and makes the files, unless a value breaks its rule. It replaces all of DIR, but only if xfg made DIR. If the project has a script for this, use the script.
6. When you find the reason for something, write it down. Use `xfg set 'PATH#note' '…'`, or a `%note%` line at the top of a template.

The database is `$XFG_DB`, or `xfg.db` in the current folder. Use the commands, not SQL, because the commands keep the history. If an argument contains `$(` or `#`, put it in `'…'`. If you do not, the shell changes it.

To add a node of the same type, give it the same kind as the other nodes. Do not use one of the other nodes as its kind: `xfg isa screens.crew kinds.list_screen`.

You can make one change from many commands. xfg does all of them or none. Write the commands in a file, one on each line, without `xfg`, and with quotes as in a shell. `xfg try do FILE` shows the effect, and `xfg do FILE` makes the change. You can include `template put NAME FILE`, with a FILE path from the current folder. You can also use a pipe:

```sh
xfg try do <<'END'
isa screens.crew kinds.list_screen
set screens.crew.title Crew
set 'screens.crew#note' 'Only those on duty.'
END
```

The exit code is 0 if the command did its work. It is 1 if the command had an error, and 2 if you did not write it correctly. `check` gives 1 if you must correct a value. `try` gives 1 if xfg cannot make the files, or if the change breaks a rule. Thus `xfg try do FILE && xfg do FILE` saves the change only if it has no errors. `set` and the other commands tell you about problems at other places, but give 0.

To add a new type, find the nearest kind. If the new type is a special case of that kind, use that kind as its kind. If not, use the kind of the nearest kind: `xfg isa kinds.NEW BASE`. Set the values that all its nodes have, and put a rule on each new value. `xfg set 'kinds.NEW.columns#form-help' '…'` is sufficient to declare `columns`. `xfg template show NAME` shows how a template uses such kinds.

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

This makes `out/shop/port.conf` with `listen 80;`, and a file for the blog with 8080.

## Lists

`xfg set services.api.on '["hosts.web1", "hosts.web2"]' --type list` makes a list. Without `--type list`, the value is text, unless it is already a list. The value in the kind also counts. Thus put an empty list, `[]`, in the kind, and you do not have to write the type again. Commas do not make a list. `--type` can also be `text`, `number` or `bool`. A rule such as `#form-kind` applies to each item. If an item refers to a list, as in `'["$(ssh_port)", "$(all:port,runs)"]'`, the items of that list replace it. A list cannot contain a list.

## Commands

| Command | Function |
|---|---|
| `xfg init` | Make a new database |
| `xfg set <path> <value> [--type …]` | Set the value of PATH, or the attribute PATH#ATTR |
| `xfg unset <path>` | Remove a stored value. Then the inherited value applies |
| `xfg isa <path> [base]` | Set BASE as the kind of PATH. Without BASE, remove the kind. If PATH does not exist, make it |
| `xfg card` | Print a page that tells agents and new users how to use xfg. It does not need a database |
| `xfg show [path]` | Tell you about the model and its files. With PATH, tell you about one node |
| `xfg uses <path>` | Show the lines of the files that use PATH |
| `xfg from <line>` | Show what made a line of a file, such as lib/app.dart:56 |
| `xfg get <path>` | Print the calculated value |
| `xfg explain <path>` | Show where a value comes from |
| `xfg tree [path]` | Show the stored nodes |
| `xfg rm <path>` | Remove a node and all the nodes in it |
| `xfg rename <path> <name>` | Give PATH the name NAME, and change all the references to it |
| `xfg move <path> [before]` | Move PATH before the node BEFORE in the same place. Without BEFORE, move it to the end |
| `xfg do [file]` | Run the commands in FILE, or from a pipe, as one change. Write one command on each line. xfg does all of them or none |
| `xfg try <command…>` | Show the effect of COMMAND on the files, and save nothing: xfg try set PATH VALUE |
| `xfg undo` | Remove the last change |
| `xfg redo` | Make the change again that undo removed last |
| `xfg log [path]` | Show the changes, with the newest first. With PATH, show only the changes at PATH and below it |
| `xfg check` | Show the values that break their form- rules, and names that are possibly incorrect |
| `xfg gen [dir]` | Write the files to DIR |
| `xfg export <dir>` | Write the database as text files |
| `xfg import <dir>` | Read text files into an empty database |
| `xfg template list` | Show the templates. A * shows the templates that gen runs |
| `xfg template show <name>` | Print a template |
| `xfg template put <name> <file> [--entry] [--part]` | Store a file as a template. If the template exists, it keeps its --entry or --part setting |
| `xfg template edit <name>` | Edit a template with $EDITOR |
| `xfg template rm <name>` | Remove a template |
| `xfg module list` | Show the modules in the model |
| `xfg module add <dir> [--name …] [--mine] [--theirs]` | Add the module in the folder DIR, or update it to the version in DIR |
| `xfg module rm <name>` | Remove a module, and only the parts that came from it |

`<…>` is necessary. `[…]` is optional.

## Rules

| Rule | Function |
|---|---|
| `#form-help` `#form-label` | The purpose of the value, and a name to show for it |
| `#form-type` | `int`, `number` (thus `$(json:..)` does not add quotes), `node` (a path), `lines`, `color` or `file` |
| `#form-min` `#form-max` `#form-step` | The limits of a number, and the size of one step of a slider |
| `#form-choices` | The permitted values, as a list or with commas between them. `$(databases#subitems)` gives the names in a node |
| `#form-pattern` | A regular expression that the full text must match: `[a-z][a-z0-9-]*` |
| `#form-names` | On a node: the permitted names of the nodes in it. Write them in the same way as `#form-choices` |
| `#form-each` | On a node: the path of the kind of all the nodes in it. They do not need `isa`. With `#form-names`, all the nodes are there from the start: 16 steps in two lines |
| `#form-kind` | The value must be a node of this kind |
| `#form-unique` `#form-max-items` | `yes`: all the items of the list must be different. The maximum number of items, such as `1` |
| `#form-unique-in` | The path of a node. This value must be different for each node in it, for example the domains in `sites` |
| `#form-required` | `yes`: you must set the value. A list must then have an item. With `#form-max-items` `1`, it has exactly one item |
| `#form-readonly` | `yes`: the value of the kind applies. Use it for calculated values |
| `#form-look` | `slider` or `knob`, in the browser |

xfg reads a reference in a rule from the value. Thus the path of an adjacent value starts with `^.`: `#form-max` can be `$(^.memory)`.

`xfg set` saves a value that breaks a rule, and tells you. `xfg check` shows all such values, at the place where they are written. It does not show a value that is only missing in a kind, because the nodes of the kind must set it. If the kind does not have a name, and nothing reads it, xfg shows "possibly incorrect". It shows the same for an incorrect rule name, such as `form-mni`, which has no effect. These messages do not cause an error in `check`. Thus read the output.

## References

| Reference | Result |
|---|---|
| `$(path)` `$(path#attr)` | A value. xfg looks from the current node first, then from the top. You can put a reference in a reference: `$($(c).port)` |
| `this` `^` | The current node, and the node that contains it: `$(this#name)`, `$(^.host)` |
| `#name` `#path` `#isa` `#num` `#subitems` | Attributes that xfg calculates for each node |
| `$(dart:path)` | The value with quotes for that language. Also `c`, `json`, `blood`, `sh`, `sql` and `xml` |
| `$(where:services,on=this)` | A list of the nodes in `services` that have this node, or a kind of it, in `on` |
| `$(all:port,runs)` `$(sum:memory,runs)` | The `port` of each node in `runs`, which is a list or a place. The total of their `memory`. `$(all:#name,runs)` gives their names |
| `$(if:$(a)<$(b),X,Y)` | X or Y. Also `>` `<=` `>=`, and `=` `!=` for text. `$(if:$(on),X,Y)` if `on` is true or false |
| `$(join:runs)` `$(join:runs, and )` | The items of a list as text, with `, ` or the text after the comma between them |
| `$(max:0,$(n))` `$(min:$(all:port,runs))` | The largest or smallest number, also from lists |
| `$(calc:$(n)+1)` `$(format:04d,$(n))` `$(substr:0,2,$(s))` | These use text, not a path. See below |

**`calc`** uses only whole numbers: `+ - *`, `/` without the remainder, and `!` for the remainder. Thus 7!4 is 3. You can use parentheses: `$(calc:($(n)+1)*2)`. With `<`, `>`, `<=` or `>=` between two calculations, the result is `true` or `false`: `$(calc:$(port)<1024)`. If a value is only a `$(calc:..)`, it is a number, true or false, and `$(json:..)` does not add quotes.

**`substr` and `format`**: `$(substr:FIRST,LAST,TEXT)` gives the characters from FIRST to LAST, and includes the two. The first position is 0: `$(substr:0,1,E#2)` is `E#`. `$(format:04d,7)` is `0007`. You can also use `x` for hexadecimal, and `s`.

**`if`, `min` and `max`**: always write a value as `$(..)`. All other text is plain text. Use `calc` for a calculation. The result of `if` keeps its type if it is a number or a list. `[]` is an empty list. xfg calculates only the selected side. X can contain a comma only in a `$(..)` or in parentheses. `$(join:$(all:#name,runs))` gives the names of the services here. `$(if:$(runs)=,-,$(join:runs))` gives `-` for an empty list.

**`item` and `index`**: `$(item:N,PATH)` gives the item at position N of a list. `$(index:TEXT,PATH)` gives the position of TEXT. The first position is 0. If PATH contains nodes and not a list, these use the names of the nodes: `$(index:$(this#name),sites)` is the position of a site. If there is no such item, xfg gives an error. You can read a value of a node in a list, and keep a number between two limits. `$(max:128,$(min:4096,$(calc:$($(item:0,on).memory)/4)))` is a quarter of the `memory` of the first host in `on`, from 128 to 4096.

**`where`, `all` and `sum`**: a host can find its services, and have a rule about them. For example, `needed` is `$(sum:memory,runs)`, with `#form-max` `$(^.memory)`. xfg ignores a node without the value. `$(runs#num)` is the number of nodes in `runs`. In a template, `%block:this.runs%` gives the paths. Put `%local:$(this)%` in it to read the values of each node.

**Names**: xfg looks from the current node first. If a node contains a value with the name `hosts`, that value hides the `hosts` at the top. The result can be the error "refers to itself". Use a different name, such as `runs_on`.

`\$(` gives the characters `$(`, which a shell script needs: `cd "\$(dirname "$0")"`. A `$` without `(` is only that character.

In a value, `this` is the node that contains the value. `$(port)` in `shop.url` is the port of the shop, also when `url` comes from a kind.

## Templates

Write each tag on its own line. `gen` runs the templates that you stored with `--entry`. Other templates run only when a template includes them.

| Tag | Function |
|---|---|
| `%note% TEXT` | Gives information to the reader of the template. It writes nothing |
| `%file:NAME%` … `%endfile%` | Writes a file. `%file+:` adds text to it |
| `%block:PATH%` … `%endblock%` | Repeats the lines for each node in PATH, or for each item of a list. The node or item is `this` |
| `%include:TEMPLATE%` | Runs a different template here |
| `%local:PATH%` … `%endlocal%` | Makes a different node `this` |
| `%set:NAME=VALUE%` | Sets a variable. `$(NAME)` reads it. It stays set, also after the loop that contains the tag |
| `%answers:NAME,NAME%` | At the top of a template that others include: only these variables stay set after the template |
| `%fail:TEXT%` | Stops with this message. Use it for a problem that a rule cannot find |
| `%ifdef:PATH%` `%ifndef:PATH%` `%ifeq:PATH=VALUE%` `%ifneq:PATH=VALUE%` `%iflast%` `%ifnlast%` | Conditions. Use them with `%else%` and `%endif%` |
| `%ifreal:PATH%` `%ifnreal:PATH%` | True if PATH is stored at that place, and not only inherited |
| `%ifin:PATH=LIST%` `%ifnin:PATH=LIST%` | True if the value at PATH is in the list at LIST |
| `%if:A<B%` | True if A is less than B. Also `>`, `<=` and `>=`. A and B are numbers, paths or `$(..)` |
| `%ifisa:NODE=KIND%` `%ifnisa:NODE=KIND%` | True if NODE is KIND, or is of that kind, also through other kinds. If KIND is the path of a list of nodes, one of them is sufficient |

`%include:TEMPLATE|A=VALUE|B=VALUE%` sets variables for a template. After it, they have their previous values again. Start each template that others include with `%answers:NAME%`, or with `%answers%` if it only writes text. Then its other variables have no effect on the template that includes it. Without that line, all its variables stay set. In the two cases, it can read variables that are already set.

In `%ifeq:PATH=VALUE%`, the left side is a path and the right side is text. To compare with a different value, use `%ifeq:this=$(other)%`. If there is no value at PATH, xfg gives an error. To prevent this, put `%ifdef:PATH#value%` around it.

In `%if:A<B%`, the two sides are numbers, and can have decimals: `%if:this.port<=site.limit%`. Use `calc` for a calculation: `%if:$(calc:$(port)+1)<1024%`.

`%ifdef:this.icon#value%` is true if `icon` has a value. Without `#value`, it is also true if the kind has only a rule for `icon`.

A `\` at the end of a line connects it to the next line. In a tag, `\%` is the character `%`: `%set:SIZE=50\%%`. Do not put text after the last `%` of a tag.
