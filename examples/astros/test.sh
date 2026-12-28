#!/bin/sh
# Checks that lib/ is what the model gives, runs the app's tests, then changes the model and has
# Dart check the result. Usage: sh examples/astros/test.sh
# Set XFG to an xfg that is already built to skip building one.
set -e
unset XFG_DB
if ! command -v flutter > /dev/null; then echo "skipped: astros needs Flutter"; exit 0; fi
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

sh "$here/generate.sh" "$work/lib" > /dev/null
run "lib/ is what the model gives" diff -r "$work/lib" "$here/lib"

mkdir "$work/app"
cp -R "$here/xfg/assets" "$work/assets"
cp -R "$here/lib" "$here/assets" "$here/test" "$here/pubspec.yaml" "$here/pubspec.lock" "$here/analysis_options.yaml" "$work/app"
cd "$work/app"
run "packages" flutter pub get --enforce-lockfile
run "the app has nothing to remark on" flutter analyze --no-pub
run "the app's tests" flutter test --no-pub

# A field, a second source and a screen for it, with text that would break the code if it weren't quoted.
export XFG_DB="$work/changed.db"
"$XFG" init
"$XFG" import "$here/xfg"
"$XFG" isa data.astros.fields.message kinds.text
"$XFG" isa data.crew kinds.type
"$XFG" set data.crew.class Crew
"$XFG" isa data.crew.fields.members kinds.list
"$XFG" set data.crew.fields.members.of data.astronaut
"$XFG" isa sources.crew kinds.source
"$XFG" set sources.crew.class CrewProvider
"$XFG" set sources.crew.url 'https://example.com/crew.json?a=$b'
"$XFG" set sources.crew.data data.crew
"$XFG" isa screens.crew kinds.list_screen
"$XFG" set screens.crew.class CrewScreen
"$XFG" set screens.crew.title 'The "crew" costs $5'
"$XFG" set screens.crew.icon groups_outlined
"$XFG" set screens.crew.source sources.crew
"$XFG" set screens.crew.items members
"$XFG" set screens.crew.headline name
"$XFG" set screens.crew.hero "assets/crew's.jpg"
cp "$work/assets/launch.jpg" "$work/assets/crew's.jpg"
run "the model can be changed" sh "$here/generate.sh" lib
grep -q 'CrewProvider()..load()' lib/main.dart
run "its pictures are in the app" cmp "$work/assets/crew's.jpg" "assets/crew's.jpg"
run "and in pubspec.yaml" grep -q "    - 'assets/crew''s.jpg'" pubspec.yaml
run "a changed model gives an app without remarks" flutter analyze --no-pub lib
"$XFG" unset screens.crew.hero
"$XFG" unset screens.crafts.hero
run "an app can be without pictures" sh "$here/generate.sh" lib
if grep -q '^  assets:' pubspec.yaml; then echo "FAILED: pubspec.yaml lists pictures that aren't used"; exit 1; fi
