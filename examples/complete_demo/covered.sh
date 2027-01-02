#!/bin/sh
# Is anything in xfg missing from this demo? The lists of what there is are asked of xfg itself, or read in its source, so
# something new in xfg is missed here until the demo shows it. XFG is an xfg that is already built.
# With LIST=yes it prints the lists.
set -e
here=$(cd "$(dirname "$0")" && pwd)
src=$here/../../src
page=$here/../../web/src/ui.blood
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
: > "$work/seen"
: > "$work/missing"
cat "$here"/entry/* "$here"/include/* "$here"/include/*/* 2>/dev/null > "$work/templates" || true
cat "$here/model.xfg" "$work/templates" > "$work/all"

# look WHAT IN PATTERN...: each word on stdin has to be in the file; @ in the pattern is the word.
look() {
    cat > "$work/words"
    # In a pipe, so what it finds is kept in files.
    [ -s "$work/words" ] || echo "found no list of each $1" >> "$work/missing"
    while read -r word; do
        echo "$1 $word" >> "$work/seen"
        # A + in a tag is only a +.
        if ! grep -q -E -e "$(printf '%s' "$3" | sed "s/@/$(printf '%s' "$word" | sed 's/+/\\\\+/')/")" "$2"; then
            echo "not shown: $1 $word" >> "$work/missing"
        fi
    done < "$work/words"
    if [ "$LIST" ]; then echo "$1: $(paste -s -d " " - < "$work/words")"; fi
}
commands() { "$XFG" "$@" --help | sed -n '/^Commands:/,/^Options:/s/^  \([a-z][a-z]*\)  *.*/\1/p'; }
quoted() { grep -o '"[a-z_+-]*"' | tr -d '"'; }

commands | grep -v -e '^template$' -e '^module$' | look command "$here/tour.sh" '^\(?([A-Z]+=[0-9]+; )?xfg @( |$)'
commands template | look 'command template' "$here/tour.sh" 'xfg template @( |$)'
commands module | look 'command module' "$here/tour.sh" 'xfg module @( |$)'
for c in set "template put"; do "$XFG" $c --help; done | grep -o '^ *--[a-z]*' | tr -d ' ' | look option "$here/tour.sh" '^xfg .* @'
printf '%s\n' text number bool list | look 'kind of value' "$here/tour.sh" '--type @'
sed -n '/^fn with_arg/,/^}/p;/^fn without_arg/,/^}/p' "$src/template.blood" | quoted | look tag "$work/templates" '^%@[:%]'
sed -n 's/.* is not one of \(.*\)")$/\1/p' "$src/quote.blood" | tr -d ' ' | tr , '\n' | look function "$work/all" '\$\(@:'
sed -n '/^pub fn is_builtin/,/^}/p' "$src/expand.blood" | quoted | look 'attribute that is worked out' "$work/all" '#@[)=%]'
echo content | look 'attribute that is worked out' "$work/all" '#@\)'
sed -n '/^pub fn rule_names/,/^}/p;/^const NAMES/p;/^const EACH/p' "$src/rules.blood" "$src/each.blood" | quoted | look rule "$here/model.xfg" '@ = '
"$XFG" card | sed -n 's/^| `#form-type` | \(.*\)/\1/p' | grep -o '`[a-z]*`' | tr -d '`' | look form-type "$here/model.xfg" 'form-type = "@"'
printf '%s\n' slider knob | look form-look "$here/model.xfg" 'form-look = "@"'
{ grep -o 'ui_\(text\|list\)(t, [a-zA-Z]*, "[a-z_]*")' "$page" | quoted; echo tab; echo inside; } | sort -u > "$work/ui"
sed -n '/^ui {/,/^}/p' "$here/model.xfg" > "$work/uimodel"
look 'setting of a page' "$work/uimodel" '(^| )@ \{' < "$work/ui"
printf '%s\n' letters letter kind | look 'way of naming' "$work/uimodel" 'naming \{ value = "@"'
echo plain | look 'sort of new' "$work/uimodel" 'new \{ value = "@"'

if [ -s "$work/missing" ]; then cat "$work/missing"; exit 1; fi
echo "ok: the demo shows each of the $(($(wc -l < "$work/seen"))) commands, options, tags, functions, rules and page settings"
