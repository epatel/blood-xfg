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

# A command in the model but not in main.blood has to be refused.
cd "$work/two"
"$work/xfg2" set 'enums.Xfg.commands.Fly#help' 'Not handled anywhere'
"$work/xfg2" gen out > /dev/null
cp out/commands.blood "$work/pkg/src/commands.blood"
if (cd "$work/pkg" && blood check > "$work/check.txt" 2>&1); then
    echo "FAILED: a command without a handler was accepted"
    exit 1
fi
grep -q Fly "$work/check.txt" || { cat "$work/check.txt"; exit 1; }
echo "ok: Blood refuses a command that nothing handles"
