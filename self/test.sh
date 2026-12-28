#!/bin/sh
# Generates src/commands.blood with xfg and checks it the way a self-hosting compiler is checked: the
# xfg built from the generated file has to generate the same file. --write updates it, and cards/xfg.md, which
# is what `xfg card` prints.
# To start without a working commands.blood, set XFG to an xfg that is already built.
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unset XFG_DB

generate() { # XFG DIR
    mkdir "$2"
    (cd "$2" && "$1" init && "$1" import "$here" && "$1" gen out > /dev/null)
}

if [ -z "$XFG" ]; then
    (cd "$root" && blood build xfg.main -o "$work/xfg1" > /dev/null)
    XFG=$work/xfg1
fi
generate "$XFG" "$work/one"
new=$work/one/out/commands.blood

if [ "$1" = --write ]; then
    cp "$new" "$root/src/commands.blood"
    echo "wrote src/commands.blood"
elif ! diff "$root/src/commands.blood" "$new"; then
    echo "FAILED: commands.blood is out of date; run sh self/test.sh --write"
    exit 1
else
    echo "ok: commands.blood is up to date"
fi

mkdir "$work/pkg"
cp -R "$root/src" "$root/web" "$root/package.blood" "$root/package.lock" "$root/workspace.blood" "$work/pkg"
cp "$new" "$work/pkg/src/commands.blood"
(cd "$work/pkg" && blood build xfg.main -o "$work/xfg2" > /dev/null)
generate "$work/xfg2" "$work/two"
cmp "$new" "$work/two/out/commands.blood"
echo "ok: the generated xfg generates itself"

"$work/xfg2" card > "$work/card.md"
if [ "$1" = --write ]; then
    cp "$work/card.md" "$root/cards/xfg.md"
    echo "wrote cards/xfg.md"
elif ! diff "$root/cards/xfg.md" "$work/card.md"; then
    echo "FAILED: cards/xfg.md is out of date; run sh self/test.sh --write"
    exit 1
else
    echo "ok: cards/xfg.md is up to date"
fi

# What the card says to do from nothing has to work as it says.
mkdir "$work/nothing"
sed -n '/^## From nothing/,/^This makes/p' "$work/card.md" | sed -n '/^```sh/,/^```$/p' | sed '1d;$d' > "$work/nothing/do.sh"
(cd "$work/nothing" && PATH="$work/bin:$PATH" && mkdir "$work/bin" && cp "$work/xfg2" "$work/bin/xfg" && sh do.sh > /dev/null)
[ "$(cat "$work/nothing/out/shop/port.conf" "$work/nothing/out/blog/port.conf" | paste -s -d ' ' -)" = "listen 80; listen 8080;" ]
echo "ok: the card's start from nothing works"

# What is only tried is told, and leaves everything as it was, the changes and what can be redone too.
cd "$work/two"
everything() { # DIR
    "$work/xfg2" log
    "$work/xfg2" export "$1"
    cat "$1"/*.xfg
}
"$work/xfg2" set 'enums.Xfg#note' 'One'
"$work/xfg2" undo > /dev/null
everything "$work/text1" > "$work/before.txt"
"$work/xfg2" try set 'enums.Xfg.commands.Fly#help' 'Not handled anywhere' > "$work/try.txt"
"$work/xfg2" try redo >> "$work/try.txt"
if "$work/xfg2" try unset 'enums.Xfg#about' >> "$work/try.txt" 2>&1; then
    echo "FAILED: xfg try has to fail when the files can't be made"
    exit 1
fi
if "$work/xfg2" try gen "$work/not-made" 2> /dev/null || [ -e "$work/not-made" ]; then
    echo "FAILED: xfg try gen did something"
    exit 1
fi
everything "$work/text2" > "$work/after.txt"
if ! grep -q '^+     Fly$' "$work/try.txt" || ! cmp "$work/before.txt" "$work/after.txt" || ! "$work/xfg2" redo > /dev/null; then
    cat "$work/try.txt"
    echo "FAILED: xfg try has to tell what would change, and change nothing"
    exit 1
fi
echo "ok: xfg try tells what would change, and changes nothing"

# A template that is stored again stays an entry, unless it is said not to be.
echo x > "$work/x.txt"
"$work/xfg2" template put x "$work/x.txt" --entry
"$work/xfg2" template put x "$work/x.txt"
"$work/xfg2" template list | grep -q '^\* x$'
"$work/xfg2" template put x "$work/x.txt" --part
"$work/xfg2" template list | grep -q '^  x$'
"$work/xfg2" template rm x
echo "ok: a template stays an entry when it is stored again"

# Several commands are one change, made in full or not at all.
everything "$work/text3" > "$work/before.txt"
printf '%s\n' "set 'enums.Xfg#about' Other" "unset 'enums.Nope#about'" > "$work/bad.txt"
if "$work/xfg2" do "$work/bad.txt" 2> "$work/said.txt" || ! grep -q '^xfg: line 2: ' "$work/said.txt"; then
    cat "$work/said.txt"
    echo "FAILED: xfg do has to say which command fails"
    exit 1
fi
everything "$work/text4" > "$work/after.txt"
cmp "$work/before.txt" "$work/after.txt"
printf '%s\n' "set 'enums.Xfg#about' Other" "set enums.More.x '\$(y)'" "rename enums.More Most" "set enums.Gone.x 1" "isa enums.Gone" | "$work/xfg2" do > "$work/said.txt"
grep -q '^5 commands, saved as one change$' "$work/said.txt"
"$work/xfg2" undo > /dev/null
"$work/xfg2" export "$work/text5"
diff -r "$work/text4" "$work/text5"
"$work/xfg2" redo > /dev/null
"$work/xfg2" tree enums.Most | grep -qF '$(y)'
"$work/xfg2" undo > /dev/null
echo "ok: xfg do makes one change of several commands, or none"

# A command in the model but not in main.blood has to be refused.
"$work/xfg2" set 'enums.Xfg.commands.Fly#help' 'Not handled anywhere'
"$work/xfg2" gen out > /dev/null
cp out/commands.blood "$work/pkg/src/commands.blood"
if (cd "$work/pkg" && blood check > "$work/check.txt" 2>&1); then
    echo "FAILED: a command without a handler was accepted"
    exit 1
fi
grep -q Fly "$work/check.txt" || { cat "$work/check.txt"; exit 1; }
echo "ok: Blood refuses a command that nothing handles"
