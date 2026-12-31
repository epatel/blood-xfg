#!/bin/sh
# Makes the files of the demo and three changes of it, and has them checked by what they are for: the programs have to make
# the same sound, and say the same name. Then the tour, and whether all of xfg is in the demo. What isn't installed of node,
# xmllint, sqlite3 and dart is skipped, and it says so. Set XFG to an xfg that is already built.
set -e
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
if [ -z "$XFG" ]; then
    XFG=$work/xfg
    (cd "$here/../.." && blood build xfg.main -o "$XFG" > /dev/null)
fi
export XFG
cd "$work"
cp -R "$here/files" files
there() { command -v "$1" > /dev/null || { echo "skipped: $1 is not installed"; return 1; }; }

make() { # NAME [CHANGE]
    export XFG_DB="$work/$1.db"
    "$XFG" init
    "$XFG" import "$here"
    [ -z "$2" ] || "$XFG" do "$here/changes/$2.do" > /dev/null
    sh "$here/generate.sh" "$1" > /dev/null
    sh "$1/build.sh" > "$1.txt"
    python3 "$1/python/render.py" "$1/python.wav" > "$1.name"
    head -1 "$1.txt" | diff - "$1.name"
}
make start
make half_time half_time
make cowbell cowbell
make higher higher
if there node; then
    for v in start half_time cowbell higher; do node "$here/check_sound.js" $v/web/machine.js $v/beat.wav $v/python.wav | diff - $v.name; done
    echo "ok: the C program, the Python program and the page make the same sound, before and after changes"
fi
if cmp -s start/beat.wav cowbell/beat.wav || cmp -s start/beat.wav half_time/beat.wav || cmp -s start/beat.wav higher/beat.wav; then echo "FAILED: a change isn't heard"; exit 1; fi

if there dart; then dart run start/dart/song.dart | diff - start.name; fi
(cd start/blood && blood run song.main) | diff - start.name
echo "ok: each language gets the name right: $(cat start.name)"

if there xmllint; then
    xmllint --noout start/data/song.xml start/web/favicon.svg cowbell/art/cover.svg
    [ "$(xmllint --xpath 'string(/song/@name)' start/data/song.xml): 4 bars" = "$(cat start.name)" ]
    echo "ok: the cover and the XML can be read"
fi
if there sqlite3; then
    sqlite3 songs.db < cowbell/data/song.sql
    [ "$(sqlite3 songs.db 'SELECT name FROM about'): 4 bars" = "$(cat start.name)" ]
    # The bell is in the fill, which is played once.
    [ "$(sqlite3 songs.db "SELECT hits FROM used WHERE sound = 'bell'")" = 3 ]
    [ "$(sqlite3 songs.db "SELECT count(*) FROM tag WHERE tag = 'bright'")" = 3 ]
    echo "ok: the database knows how often each sound is played"
fi
# The mixer: what goes into a bus is ready before it is.
grep -q 'order\[\] = { 2, 1, 3, 0 };' start/c/song.h

# The page, the cover and the data have the notes that are heard: E1 three semitones up, and the B1 that was an A1.
for f in web/index.html art/cover.svg data/song.json data/song.sql; do
    grep -q 'E1' start/$f && grep -q 'G1' higher/$f && grep -q 'D2' higher/$f && ! grep -q 'E1' higher/$f || { echo "FAILED: the notes in $f"; exit 1; }
done
# Without the bass the drums are as they are when it is only muted, and another name changes nothing that is heard.
variant() { # NAME: commands on stdin
    export XFG_DB="$work/$1.db"
    cp start.db "$1.db"
    "$XFG" do > "$1.said"
    sh "$here/generate.sh" "$1" > /dev/null
    sh "$1/build.sh" > /dev/null
}
printf '%s\n' 'set kits.studio.sounds.bass.mute true' | variant muted
printf '%s\n' 'rm patterns.fill.tracks.bass' 'rm patterns.beat.tracks.bass' 'rm kits.studio.sounds.bass' | variant drums
printf '%s\n' 'rename kits.studio.sounds.kick boom' 'rename kits.studio.sounds.bass low' | variant renamed
cmp muted/beat.wav drums/beat.wav
cmp start/beat.wav renamed/beat.wav
echo "ok: the bass plays its notes, leaves the drums alone, and sounds can get other names"
# A closed hat of the small kit stops the open hat of that kit.
grep -q '"closed", 0, .*, 1, { 3 } },' half_time/c/song.h

# A note that isn't one is found, also where another pattern has its own, and so is one at a step that isn't there.
for wrong in '1 H1' '4 e1' '7 E11' '17 E1'; do
    cp start.db wrong.db
    XFG_DB=wrong.db "$XFG" set patterns.beat.tracks.bass.notes.${wrong% *} ${wrong#* } 2> /dev/null
    if XFG_DB=wrong.db "$XFG" check > wrong.txt 2>&1 || ! grep -q '^patterns.beat.tracks.bass.' wrong.txt; then echo "FAILED: $wrong"; cat wrong.txt; exit 1; fi
done
echo "ok: notes and steps that don't exist are found"

# A model that breaks its rules writes nothing.
XFG_DB=$work/start.db "$XFG" set machine.tempo 900 2> /dev/null
if XFG_DB=$work/start.db sh "$here/generate.sh" never > /dev/null 2>&1 || [ -e never ]; then echo "FAILED: files of a broken model"; exit 1; fi
echo "ok: a tempo of 900 is refused"

sh "$here/tour.sh" > tour.txt 2>&1 || { tail -20 tour.txt; exit 1; }
echo "ok: the tour goes through every command"
sh "$here/covered.sh"
