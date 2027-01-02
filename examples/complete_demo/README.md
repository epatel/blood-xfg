# The complete demo: a drum machine

This is one model of a small drum machine. It uses all the functions of xfg. It makes 17 files that play, show or
describe the same beat. Examples are a page that plays the beat, a C program and a Python program that write a sound
file, a database and a cover. You can [play it](https://epatel.github.io/blood-xfg/demo/drums/) in a browser.

```sh
mkdir -p out
blood build xfg.main -o out/xfg
blood build xfg.web.main -o out/xfg-web
XFG=$PWD/out/xfg sh examples/complete_demo/tour.sh out/drums    # every command of xfg, one after the other, in a new folder

cd out/drums
XFG=$PWD/../xfg XFG_DB=demo.db ../xfg-web --out out --script ../../examples/complete_demo/generate.sh
```

Then open <http://localhost:8391/> for the forms, and `out/drums/out/web/index.html` for the drum machine.
`sh out/drums/out/build.sh` makes the sound file, `out/drums/out/beat.wav`.

The tour changes some values. To get the model without those changes, copy `files` to a new folder. Then do `xfg init`
and `xfg import examples/complete_demo` in that folder.

## One change, many places

| Change | Effect |
|---|---|
| The tempo | The page, the two programs, the build script, the data and the README. xfg calculates the length of a step from the tempo |
| [`changes/half_time.do`](changes/half_time.do): slower, fewer hats, the small kit | The sounds, the grids on the page and the cover, and the database |
| [`changes/higher.do`](changes/higher.do): the bass is three semitones higher, and one note is different | The sound in all three programs, and the notes on the page, on the cover and in the data |
| [`changes/cowbell.do`](changes/cowbell.do): one more sound | The two kits, because one kit is a kind of the other. All the tables, and the page and the cover with the colour of the sound |

You can try a change before you make it: `xfg try do examples/complete_demo/changes/cowbell.do`.

## Where to find each function

| Function | Location |
|---|---|
| Kinds, kinds of kinds, and a kit that contains only the differences | `kinds` and `kits` in [`model.xfg`](model.xfg) |
| Numbers, true and false, lists, text with more than one line, colours, files | `machine` |
| Calculated values | `machine.step`, and `chokes` of the closed hat, which stays in each kit |
| The permitted form of a text, and the permitted names of nodes | `kinds.note`, and `notes` in `kinds.line` |
| Information from other nodes: the sounds of each bus, and the number of bars | `sounds` and `from` in `kinds.bus`, [`entry/a_readme`](entry/a_readme) and [`entry/names`](entry/names) |
| One of two texts, a list as text, and the shortest and the longest | "The mixer" and the kits in [`entry/a_readme`](entry/a_readme), and a muted sound in [`entry/c`](entry/c) |
| Rules, sliders and knobs | `kinds.sound` and `machine` |
| Pages for users: lists in lists, checkboxes, automatic names | `ui` |
| Conditions for a kind and for a list | [`include/stops`](include/stops) and [`include/row`](include/row) |
| A template that gets values and gives a result | [`include/cell`](include/cell): the function of a sound at one step. All the templates that play or show a step use it |
| A different type of sound, with notes and not only steps | `kinds.bass` and `kinds.line`, and [`include/note`](include/note) |
| References that change when a node gets a new name | `sound` in each `track` |
| A template that includes itself, for a sequence that comes from the connections | [`include/buses`](include/buses) |
| Marks that are there only while a template runs | `#done` in [`include/buses`](include/buses) |
| How to find an item by position or by value, and stop with a message | [`include/note`](include/note), and [`include/stops`](include/stops) for the numbers in tables |
| A file that all the templates add text to | [`include/listed`](include/listed) |
| The values that are set here, and the inherited values | [`entry/a_readme`](entry/a_readme) |
| Text with the correct quotes for each language | The name of the machine contains quotes, `&` and `$`: [`entry/names`](entry/names), [`entry/data`](entry/data), [`entry/build`](entry/build) |
| The contents of a file that a value points at | [`entry/web`](entry/web), with the badge and the text |
| A part that you can add, update and remove: a clap | The module in [`tour.sh`](tour.sh) |
| All the commands, with undo, new names and the text form | [`tour.sh`](tour.sh) |

In the browser, also try these:

- `art/cover.svg` and `README.md` in "Files". The editor shows them as a picture and as formatted text. "Show as text"
  shows their text.
- Click text in a file to see what made it, and change it there.
- "Where it is used" on the page of a sound
- "Preview" after you turn a knob
- "Generate"

## Is it complete?

[`covered.sh`](covered.sh) gets all the commands, options, tags, functions, rules and page settings from xfg and its
source code. Then it looks for each of them in this example. `LIST=yes sh examples/complete_demo/covered.sh` prints
them. The script does not know the other functions of the browser.

[`test.sh`](test.sh) makes the files, and makes them again after each change. The C program, the Python program and the
script of the page must make the same sound. Each sample must be the same, but the last bit can be different because of
rounding. Each language must also print the same name.
