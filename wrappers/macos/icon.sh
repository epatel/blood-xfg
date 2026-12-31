#!/bin/sh
# Makes AppIcon.icns from the favicon of the guide: sh icon.sh. It needs rsvg-convert.
set -e
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
set=$work/AppIcon.iconset
mkdir "$set"
# macOS leaves a margin around an icon.
{
    echo '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 1024 1024">'
    sed 's/<svg /<svg x="100" y="100" width="824" height="824" /' "$here/../../docs/img/favicon.svg"
    echo '</svg>'
} > "$work/icon.svg"
for size in 16 32 128 256 512; do
    rsvg-convert -w $size -h $size "$work/icon.svg" -o "$set/icon_${size}x$size.png"
    rsvg-convert -w $((size * 2)) -h $((size * 2)) "$work/icon.svg" -o "$set/icon_${size}x$size@2x.png"
done
iconutil -c icns "$set" -o "$here/AppIcon.icns"
