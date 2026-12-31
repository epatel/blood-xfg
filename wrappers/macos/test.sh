#!/bin/sh
# Builds the app and tests how it starts and stops the editor, without a window: sh wrappers/macos/test.sh
set -e
here=$(cd "$(dirname "$0")" && pwd)
sh "$here/build.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
sources=$here/Sources
swiftc -swift-version 6 -target "$(uname -m)-apple-macos15.0" "$sources/Folders.swift" "$sources/Tools.swift" "$sources/Server.swift" "$here/Tests/main.swift" -o "$work/test"
"$work/test" "$here/build/xfg.app/Contents/Helpers" "$work"
