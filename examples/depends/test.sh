#!/bin/sh
# Lists services in the order to start them, each after what it needs, and compares that with expected.txt.
# Usage: sh examples/depends/test.sh. Set XFG to an xfg that is already built to skip building one.
set -e
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unset XFG_DB
if [ -n "$XFG" ]; then
    cp "$XFG" "$work/xfg"
else
    (cd "$here/../.." && blood build xfg.main -o "$work/xfg" > /dev/null)
fi
cd "$work"
./xfg init
./xfg import "$here"
./xfg gen out > /dev/null
diff "$here/expected.txt" out/start.txt
echo "ok: each service comes after what it needs"

# The disk now needs the mail, to tell when it is full, so that has to come first of all.
./xfg set services.disk.needs.first services.mail
./xfg gen out > /dev/null
printf 'Outgoing mail\nThe disk\nThe database\nThe API\nPictures\nThe website\n' | diff - out/start.txt
echo "ok: a new need changes the order"
