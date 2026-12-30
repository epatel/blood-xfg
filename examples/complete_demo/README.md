# The complete demo: a drum machine

One model of a small drum machine, and everything that xfg can do. Out of it come 16 files that all play, show or tell of the
same beat: a page that plays it, a C and a Python program that write it to a sound file, a database, a cover, and more.

```sh
mkdir -p out
blood build xfg.main -o out/xfg
blood build xfg.web.main -o out/xfg-web
XFG=$PWD/out/xfg sh examples/complete_demo/tour.sh out/drums    # every command of xfg, one after the other, in a new folder

cd out/drums
XFG=$PWD/../xfg XFG_DB=demo.db ../xfg-web --out out --script ../../examples/complete_demo/generate.sh
```

Then open <http://localhost:8391/> for the forms, and `out/drums/out/web/index.html` for the drum machine itself. `sh out/drums/out/build.sh`
makes the sound file, `out/drums/out/beat.wav`. The tour changes a few things on its way. For the model as it is here, do `xfg init` and
`xfg import examples/complete_demo` in a folder that has a copy of `files`.

## One change, many places

| Change | What follows |
|---|---|
| The tempo | The page, both programs, the build script, the data and the README. The length of a step is worked out from it |
| [`changes/half_time.do`](changes/half_time.do): slower, fewer hats, the small kit | The sounds, the grids on the page and the cover, the database |
| [`changes/higher.do`](changes/higher.do): the bass three semitones up, and one other note | The sound in all three programs, and the notes on the page, the cover and in the data |
| [`changes/cowbell.do`](changes/cowbell.do): one more sound | It is in both kits, since one is a kind of the other, and in every table, with its colour on the page and the cover |

Try one before it is done: `xfg try do examples/complete_demo/changes/cowbell.do`.

## Where to see what

| Feature | Where |
|---|---|
| Kinds, kinds of kinds, and a kit that only says what differs | `kinds` and `kits` in [`model.xfg`](model.xfg) |
| Numbers, yes and no, lists, text of several lines, colours, files | `machine` |
| Values worked out from others | `machine.step`, and `chokes` of the closed hat, which stays within each kit |
| How a text has to look, and what nodes can be called | `kinds.note`, and `notes` in `kinds.line` |
| What others say of a node: the sounds of each bus, and how many bars there are | `sounds` and `from` in `kinds.bus`, [`entry/a_readme`](entry/a_readme) and [`entry/names`](entry/names) |
| One of two texts, a list as text, and the shortest and the longest | "The mixer" and the kits in [`entry/a_readme`](entry/a_readme), and a sound that is muted in [`entry/c`](entry/c) |
| Rules, sliders and knobs | `kinds.sound` and `machine` |
| Pages for people: lists in lists, boxes to tick, names made up by themselves | `ui` |
| Is it of this kind? Is it in this list? | [`include/stops`](include/stops) and [`include/row`](include/row) |
| A template that is given values and answers | [`include/cell`](include/cell): what a sound does at a step. All that plays or shows a step asks it |
| Another sort of thing: a sound with notes, not only steps | `kinds.bass` and `kinds.line`, and [`include/note`](include/note) |
| References that follow when something gets another name | `sound` in each `track` |
| A template that includes itself, for an order that depends on what needs what | [`include/buses`](include/buses) |
| Marks that are only there while a template runs | `#done` in [`include/buses`](include/buses) |
| Looking something up, by its place or by what it is, and stopping with a message | [`include/note`](include/note), and [`include/stops`](include/stops) for the numbers in tables |
| A file that all templates add to | [`include/listed`](include/listed) |
| What is set here, and what is inherited | [`entry/a_readme`](entry/a_readme) |
| Text in the way that each language wants it | The name of the machine has quotes, an `&` and a `$`: [`entry/names`](entry/names), [`entry/data`](entry/data), [`entry/build`](entry/build) |
| What is in a file that a value points at | [`entry/web`](entry/web), with the badge and the text |
| Every command, with undo, renaming and going back to text | [`tour.sh`](tour.sh) |

In the browser, also try: `art/cover.svg` and `README.md` under "Files", which are shown as what they are. "Show as text" has
their text. Click something in a file to see what made it and change it there, "Where it ends up" on
the page of a sound, "Preview" after turning a knob, and "Generate".

## Is it complete?

[`covered.sh`](covered.sh) asks xfg, and its source, for all commands, options, tags, functions, rules and page settings, and looks for each of them
here. `LIST=yes sh examples/complete_demo/covered.sh` prints them. It can't tell what the browser can do besides those settings.

[`test.sh`](test.sh) makes the files as they are and after each change. The C program, the Python program and the script of the page have to make
the same sound, sample for sample apart from the rounding of the last bit, and every language has to print the same name.
