#!/bin/sh
# Writes lib/ from the model and templates in xfg/. Usage: sh examples/astros/generate.sh [OUT]
# With XFG_DB set, what is in that database is used instead, which is how to try changes made
# with xfg or xfg-web. Set XFG to an xfg that is already built to skip building one.
set -e
here=$(cd "$(dirname "$0")" && pwd)
out=${1:-$here/lib}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
if [ -z "$XFG" ]; then
    XFG=$work/xfg
    (cd "$here/../.." && blood build xfg.main -o "$XFG" > /dev/null)
fi
if [ -z "$XFG_DB" ]; then
    export XFG_DB="$work/astros.db"
    "$XFG" init
    "$XFG" import "$here/xfg"
fi
"$XFG" check
"$XFG" gen "$out"
dart format "$out" > /dev/null
