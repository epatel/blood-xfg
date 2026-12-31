#!/bin/sh
# Builds the Mac app: sh wrappers/macos/build.sh. It is then in wrappers/macos/build/xfg.app.
# It needs the Swift of Xcode. Set XFG and XFG_WEB to programs that are already built to skip building them, and SIGN to
# the name of a certificate to sign with it.
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
app=$work/xfg.app/Contents
mkdir -p "$app/MacOS" "$app/Helpers" "$app/Resources"

# One after the other: two builds of this folder stop each other.
[ -n "$XFG" ] || { XFG=$work/xfg; (cd "$root" && blood build xfg.main -o "$XFG" > /dev/null); }
[ -n "$XFG_WEB" ] || { XFG_WEB=$work/xfg-web; (cd "$root" && blood build xfg.web.main -o "$XFG_WEB" > /dev/null); }
cp "$XFG" "$app/Helpers/xfg"
cp "$XFG_WEB" "$app/Helpers/xfg-web"

swiftc -O -swift-version 6 -target "$(uname -m)-apple-macos15.0" "$here"/Sources/*.swift -o "$app/MacOS/xfg"
version=$(sed -n 's/^ *version: "\(.*\)"$/\1/p' "$root/package.blood")
sed "s/VERSION/$version/" "$here/Info.plist" > "$app/Info.plist"
plutil -lint -s "$app/Info.plist"
cp "$here/AppIcon.icns" "$app/Resources/"
cp "$root/LICENSE.md" "$app/Resources/"

# Apple accepts only an app with the hardened runtime. The programs in it go first.
for part in Contents/Helpers/xfg Contents/Helpers/xfg-web ""; do
    codesign --force --options runtime --sign "${SIGN:--}" "$work/xfg.app/$part"
done
codesign --verify --deep --strict "$work/xfg.app"

mkdir -p "$here/build"
rm -rf "$here/build/xfg.app"
mv "$work/xfg.app" "$here/build/xfg.app"
echo "made wrappers/macos/build/xfg.app, version $version"
