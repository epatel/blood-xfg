#!/bin/sh
# Writes lib/ from the model and templates in xfg/. Usage: sh examples/recept/generate.sh [OUT]
# If OUT is in an app, the pictures that the model uses are copied into that, and listed in its pubspec.yaml.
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
    export XFG_DB="$work/recept.db"
    "$XFG" init
    "$XFG" import "$here/xfg"
    cp -R "$here/xfg/assets" "$work/assets"
fi
"$XFG" check
"$XFG" gen "$out"
dart format "$out" > /dev/null

# The model has the paths of the pictures from the folder of the database; the app has them at the same paths.
app=$(cd "$(dirname "$out")" && pwd)
[ -f "$app/pubspec.yaml" ] || exit 0
from=$(cd "$(dirname "$XFG_DB")" && pwd)
sort -u "$out/assets.txt" > "$work/pictures"
while IFS= read -r path; do
    mkdir -p "$app/$(dirname "$path")"
    # The database may be in the app itself.
    [ "$from/$path" -ef "$app/$path" ] || cp "$from/$path" "$app/$path"
done < "$work/pictures"
if ! grep -q '^  # xfg: assets' "$app/pubspec.yaml" || ! grep -q '^  # xfg: end' "$app/pubspec.yaml"; then
    echo "generate.sh: $app/pubspec.yaml has no lines '# xfg: assets' and '# xfg: end' to list the pictures between" >&2
    exit 1
fi
awk -v list="$work/pictures" '
    /^  # xfg: end/ { inside = 0 }
    !inside { print }
    /^  # xfg: assets/ {
        inside = 1
        while ((getline path < list) > 0) {
            if (!some++) print "  assets:"
            gsub(/\047/, "\047\047", path)
            print "    - \047" path "\047"
        }
    }
' "$app/pubspec.yaml" > "$work/pubspec.yaml"
cmp -s "$work/pubspec.yaml" "$app/pubspec.yaml" || cp "$work/pubspec.yaml" "$app/pubspec.yaml"
