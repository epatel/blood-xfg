#!/bin/sh
# Checks that lib/ is what the model gives, runs the app's tests, then adds a recipe and changes the design, and
# has Dart check the result. Usage: sh examples/recept/test.sh
# Set XFG to an xfg that is already built to skip building one.
set -e
unset XFG_DB
if ! command -v flutter > /dev/null; then echo "skipped: recept needs Flutter"; exit 0; fi
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
if [ -z "$XFG" ]; then
    export XFG="$work/xfg"
    (cd "$here/../.." && blood build xfg.main -o "$XFG" > /dev/null)
fi
run() { # NAME COMMAND...: shows what the command said only if it fails
    name=$1; shift
    if "$@" > "$work/said.txt" 2>&1; then echo "ok: $name"; else cat "$work/said.txt"; echo "FAILED: $name"; exit 1; fi
}
refused() { # NAME: xfg check has to find something wrong
    if "$XFG" check > "$work/said.txt" 2>&1; then echo "FAILED: $1"; exit 1; else echo "ok: $1"; fi
}

sh "$here/generate.sh" "$work/lib" > /dev/null
run "lib/ is what the model gives" diff -r "$work/lib" "$here/lib"

mkdir "$work/app"
cp -R "$here/xfg/assets" "$work/assets"
cp -R "$here/lib" "$here/assets" "$here/test" "$here/pubspec.yaml" "$here/pubspec.lock" "$here/analysis_options.yaml" "$work/app"
cd "$work/app"
run "packages" flutter pub get --enforce-lockfile
run "the app has nothing to remark on" flutter analyze --no-pub
run "the app's tests" flutter test --no-pub
cp -R "$here/web" web
run "the app can be built for the web" flutter build web --no-pub --no-web-resources-cdn
run "with its pictures" test -f build/web/assets/assets/kanelbullar.png

export XFG_DB="$work/changed.db"
"$XFG" init
"$XFG" import "$here/xfg"
"$XFG" set design.components.tag.ink design.colors.sun > /dev/null 2>&1
refused "text can't have a colour that is meant to paint on"
"$XFG" undo > /dev/null

# A recipe with a photo, and text that would break the code if it weren't quoted.
cp "$work/assets/kladdkaka.png" "$work/assets/mormor's kaka.png"
"$XFG" do > /dev/null <<'END'
isa wares.apple kinds.produce
set wares.apple.title äpple
set wares.apple.many äpplen
isa recipes.apple-cake kinds.cake
set recipes.apple-cake.title 'Mormors "äppelkaka" för $5'
set recipes.apple-cake.intro 'Den \ som alltid tar slut.'
set recipes.apple-cake.picture "assets/mormor's kaka.png"
set recipes.apple-cake.ingredients.a.ware wares.apple
set recipes.apple-cake.ingredients.a.amount 4
isa recipes.apple-cake.steps.a kinds.oven_step
set recipes.apple-cake.steps.a.minutes 35
set recipes.apple-cake.steps.a.until 'den är gyllene'
set design.unit 5
END
run "a recipe can be added" sh "$here/generate.sh" lib
run "its oven step has the temperature of cakes" grep -q '175° (varmluft 155°) i ungefär 35 minuter, tills den är gyllene' lib/content/recipes.dart
run "all distances follow the unit" grep -q 'double m = 20;' lib/design/tokens.dart
run "its picture is in the app" cmp "$work/assets/mormor's kaka.png" "assets/mormor's kaka.png"
run "the changed app has nothing to remark on" flutter analyze --no-pub lib
run "and still has room for everything" flutter test --no-pub
