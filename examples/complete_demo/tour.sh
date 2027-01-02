#!/bin/sh
# Every command of xfg, one after the other, on this demo: sh tour.sh [DIR]. With DIR, which must not exist, it leaves the
# database there to go on with. Set XFG to an xfg that is already built. It stops at the first thing that isn't as it says.
set -e
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
if [ -n "$1" ]; then mkdir "$1"; cd "$1"; else mkdir "$work/demo"; cd "$work/demo"; fi
if [ -z "$XFG" ]; then
    XFG=$work/xfg
    (cd "$here/../.." && blood build xfg.main -o "$XFG" > /dev/null)
fi
export XFG_DB=demo.db

say() { printf '\n# %s\n' "$*"; }
# Shows a command and the beginning of what it says. LINES is how much.
LINES=8
xfg() {
    printf '$ xfg'
    for a in "$@"; do case $a in *[!a-zA-Z0-9_./:#-]*|'') printf " '%s'" "$a" ;; *) printf ' %s' "$a" ;; esac; done
    printf '\n'
    code=0
    "$XFG" "$@" > "$work/said" 2>&1 || code=$?
    head -n "$LINES" "$work/said"
    [ "$(wc -l < "$work/said")" -le "$LINES" ] || echo "  ..."
    [ $code = "${WANT:-0}" ] || { echo "tour.sh: ended with $code, and not ${WANT:-0}" >&2; exit 1; }
}
has() { grep -q -e "$1" "$2" || { echo "tour.sh: '$1' is not in $2" >&2; exit 1; }; }

say "What xfg can do, for somebody who has never seen it. An agent can start here."
xfg card

say "A new database, filled from the text in Git. Files that values point at stay beside it."
xfg init
cp -R "$here/files" files
xfg import "$here"

say "What is in it? First all of it, and then one thing at a time."
(LINES=20; xfg show)
xfg show kits.pocket
xfg tree buses

say "Values are worked out: this one comes from the tempo. The kick of the small kit is only partly its own."
xfg get machine.step
xfg explain kits.pocket.sounds.kick.pitch
xfg explain kits.pocket.sounds.kick.drop

say "All files at once."
xfg check
xfg gen out
has 'TEMPO 112' out/c/song.h

say "Which lines does the tempo end up in? And the other way: where is a line from?"
(LINES=14; xfg uses machine.tempo)
(LINES=14; xfg from out/c/song.h:2)

say "Try something first. Nothing is saved."
xfg try set machine.tempo 96
xfg get machine.tempo

say "Then do it. A value has a kind: number, bool, list or text. What was a number stays one."
xfg set machine.tempo 96
xfg set machine.loop false --type bool
xfg set patterns.fill.tracks.tom.steps '[11, 12, 14, 15]' --type list
xfg set machine.volume 0.7 --type number
xfg set machine.motto 'Slower now.' --type text
xfg set 'machine.tempo#note' 'Slower since the last rehearsal.'

say "A value that breaks its rule is saved, with a warning, and check fails until it is put right."
xfg set machine.tempo 900
(WANT=1; xfg check)
xfg undo
xfg check

say "Several commands as one change: a cowbell for both kits. All of them are done, or none."
(LINES=20; xfg try do "$here/changes/cowbell.do")
xfg do "$here/changes/cowbell.do"
xfg gen out
has Cowbell out/web/index.html
has '"bell"' out/c/song.h

say "Another name, and what refers to it follows, also in the templates."
xfg rename buses.metal hats
xfg get kits.studio.sounds.closed.bus

say "The order of nodes is the order of the files. The tom comes before the hats now."
xfg move kits.studio.sounds.tom closed
xfg get kits.studio.sounds#subitems

say "A new part of the song, a kind of another, and away with it again."
xfg isa song.parts.partC kinds.long
xfg set song.parts.partC.pattern fill
xfg unset song.parts.partC.pattern
xfg rm song.parts.partC

say "Templates are in the database too. This one is new, and gen runs it since it is an entry."
xfg template list
xfg template show listed
cat > "$work/tempo" <<'END'
%note% How long the song is.
%file:length.txt%
A bar is $(calc:16*$(machine.step)) milliseconds.
%endfile%
END
xfg template put length "$work/tempo" --entry
xfg gen out
has 'A bar is 2496' out/length.txt
xfg template put length "$work/tempo" --part
printf '#!/bin/sh\nsed "s/A bar/One bar/" "$1" > "$1.new" && mv "$1.new" "$1"\n' > "$work/editor"
chmod +x "$work/editor"
echo '(an editor that writes "One bar" for "A bar" is opened by the next one)'
EDITOR=$work/editor xfg template edit length
xfg template show length
xfg template rm length

say "A module is a part of a model that can be added and removed. This one adds a clap to the kits and to the fill."
mkdir -p "$work/clap/entry"
cat > "$work/clap/model.xfg" <<'END'
# A clap, version 1.

kits { studio { sounds { clap {
  isa = "kinds.noise"
  label { value = "Clap" }
  color { value = "#c06080" }
  gain { value = 0.5 }
  track { isa = "kinds.track" sound { value = "kits.studio.sounds.clap" } steps { value = [5, 13] } }
} } } }
patterns { fill { tracks { clap { isa = "kits.studio.sounds.clap.track" } } } }
END
cat > "$work/clap/entry/clap" <<'END'
%file:clap.txt%
$(kits.studio.sounds.clap.label) has the gain $(kits.studio.sounds.clap.gain).
%endfile%
END
(LINES=14; xfg try module add "$work/clap")
xfg module add "$work/clap"
xfg module list
xfg gen out
has 'Clap has the gain 0.5' out/clap.txt
echo "(a new version has a different gain, but so has the model here)"
xfg set kits.studio.sounds.clap.gain 0.7
sed 's/version 1/version 2/; s/0\.5/0.4/; s/"Clap"/"Hand clap"/' "$work/clap/model.xfg" > "$work/clap/new" && mv "$work/clap/new" "$work/clap/model.xfg"
(WANT=1; xfg module add "$work/clap")
xfg module add "$work/clap" --mine
xfg gen out
has 'Hand clap has the gain 0.7' out/clap.txt
xfg module rm clap
xfg gen out
[ ! -e out/clap.txt ]

say "Everything is in the history, and can be taken back and made again."
xfg log
xfg log machine.tempo
xfg undo
xfg redo

say "As text again, for Git. A new database made of it makes the same files."
xfg gen out
xfg export text
"$XFG" --help > /dev/null
XFG_DB=copy.db "$XFG" init
XFG_DB=copy.db "$XFG" import text
XFG_DB=copy.db "$XFG" gen copy > /dev/null
diff -r out copy
echo "the same files"
rm copy.db

if [ -n "$1" ]; then printf '\nThe database is %s/demo.db\n' "$PWD"; fi
