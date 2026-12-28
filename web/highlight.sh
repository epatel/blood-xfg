#!/bin/sh
# Writes web/src/highlight.blood, which has highlight.js with its common languages and Dart, and its
# licence beside it. Usage: sh web/highlight.sh VERSION [LANGUAGE...]
# Blood has no way to include a file, so the script is kept as a string.
set -e
version=${1:?which version of highlight.js, such as 11.13.0}
shift
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
from=https://cdn.jsdelivr.net/gh/highlightjs/cdn-release@$version
curl -sfL "$from/LICENSE" -o "$work/LICENSE"
curl -sfL "$from/build/highlight.min.js" -o "$work/all.js"
for language in dart "$@"; do
    curl -sfL "$from/build/languages/$language.min.js" >> "$work/all.js"
done
{
    printf 'namespace xfg.web\n\n'
    printf '/// highlight.js %s, written by web/highlight.sh. Its licence is in web/highlight-LICENSE.\n' "$version"
    printf 'const HIGHLIGHT: str = """\n'
    sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\$/$$/g' "$work/all.js"
    printf '\n"""\n'
} > "$work/highlight.blood"
mv "$work/highlight.blood" "$here/src/highlight.blood"
mv "$work/LICENSE" "$here/highlight-LICENSE"
