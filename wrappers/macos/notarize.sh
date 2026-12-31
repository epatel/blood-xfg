#!/bin/sh
# Builds the app for other people: sh wrappers/macos/notarize.sh. It signs the app, sends it to Apple for a check, and
# makes wrappers/macos/build/xfg-mac-VERSION.zip. The account is in .env, see .env.example.
set -e
here=$(cd "$(dirname "$0")" && pwd)
settings=$here/.env
[ -f "$settings" ] || { echo "Copy wrappers/macos/.env.example to .env there, and write your account in it." >&2; exit 1; }

# The values can have spaces and no quotes, thus the shell cannot read the file itself.
value() {
    found=$(sed -n "s/^$1=//p" "$settings")
    [ -n "$found" ] || { echo "wrappers/macos/.env has no $1." >&2; exit 1; }
    echo "$found"
}
SIGN=$(value SIGNING_IDENTITY)
account=$(value APPLE_ID)
team=$(value TEAM_ID)
password=$(value APP_PASSWORD)
export SIGN

sh "$here/build.sh"
app=$here/build/xfg.app
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
zip=$here/build/xfg-mac-$version.zip
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

ditto -c -k --keepParent "$app" "$work/xfg.zip"
echo "Apple checks the app. This can take some minutes."
xcrun notarytool submit "$work/xfg.zip" --apple-id "$account" --team-id "$team" --password "$password" --wait | tee "$work/answer"
# notarytool can end without an error when Apple refuses the app.
grep -q 'status: Accepted' "$work/answer" || { echo "Apple did not accept the app. 'xcrun notarytool log' gives the reason." >&2; exit 1; }

xcrun stapler staple -q "$app"
spctl --assess --type execute "$app"
rm -f "$zip"
ditto -c -k --keepParent "$app" "$zip"
echo "made wrappers/macos/build/xfg-mac-$version.zip"
