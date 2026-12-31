#!/bin/sh
# Builds the examples that run in a browser into docs/demo, which GitHub Pages shows: sh docs/demo.sh
# It needs Flutter. Set XFG to an xfg that is already built to skip building one.
set -e
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unset XFG_DB
if [ -z "$XFG" ]; then
    XFG=$work/xfg
    (cd "$root" && blood build xfg.main -o "$XFG" > /dev/null)
fi
export XFG
mkdir "$work/demo"

# app NAME: builds the Flutter app of an example, from the copy of it in $work. CanvasKit comes from Google, as Flutter
# does it by default, so its 37 MB aren't needed here.
app() {
    (cd "$work/$1" && flutter build web --release --base-href "/blood-xfg/demo/$1/" > "$work/$1.log" 2>&1) || { cat "$work/$1.log" >&2; exit 1; }
    cp -R "$work/$1/build/web" "$work/demo/$1"
    rm -r "$work/demo/$1/canvaskit"
    rm -f "$work/demo/$1/.last_build_id"
}

for name in recept astros; do
    mkdir "$work/$name"
    for part in lib web assets xfg pubspec.yaml pubspec.lock generate.sh; do
        cp -R "$root/examples/$name/$part" "$work/$name/"
    done
done

# Who is in space comes from a service without https, which a page with https may not ask. So this one reads a saved answer.
(
    cd "$work/astros"
    export XFG_DB="$work/astros/xfg/astros.db"
    "$XFG" init
    "$XFG" import xfg
    "$XFG" set sources.astros.url astros.json
    sh generate.sh > /dev/null
)
cp "$root/docs/astros.json" "$work/astros/web/"

app recept & recept=$!
app astros & astros=$!
wait $recept
wait $astros

mkdir "$work/drums"
cp -R "$root/examples/complete_demo/files" "$work/drums/"
(cd "$work/drums" && "$XFG" init && "$XFG" import "$root/examples/complete_demo" && "$XFG" gen out > /dev/null)
cp -R "$work/drums/out/web" "$work/demo/drums"

rm -rf "$root/docs/demo"
cp -R "$work/demo" "$root/docs/demo"
echo "ok: docs/demo has drums, recept and astros"
