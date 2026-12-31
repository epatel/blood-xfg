# recept

A Flutter app in Swedish. It has recipes, pages with instructions, a shopping list, and the design system that all the
parts use. xfg makes all the files in `lib/`.

![Four screens of the app: the list of recipes, the recipe for cinnamon buns, a page that shows how to chop an onion, and the design system.](app.jpg)

```sh
sh generate.sh      # writes lib/
flutter run
sh test.sh          # checks lib/, runs the tests, and adds a recipe
```

The app operates on iPhone, iPad and Android, and in a browser. You can [try
it](https://epatel.github.io/blood-xfg/demo/recept/) now.

```sh
flutter run -d chrome
flutter build web --no-web-resources-cdn      # build/web, to put on any web server
```

With `--no-web-resources-cdn`, the page contains the files of Flutter. It continues to get its typeface, Roboto, from
Google. If the app is not at the top of its site, also use `--base-href /recept/`.

## The kinds

`kinds` in `xfg/model.xfg` contains the data that many nodes have. Thus the other parts of the model are short.

| Kind | Contents |
|---|---|
| `recipe` | The total time: the work, and each step that has a time |
| `oven_recipe`, with `pie`, `cake` and `buns` | The temperature, and the temperature of a fan oven, which is 20 degrees less |
| `oven_step` | Its text, with the temperature of its recipe. The step gives only the time, and the condition when it is complete |
| `ware`, with `produce`, `dairy`, `meat`, `dry` and `spice` | Its location in the shop, and its unit |
| `ingredient` | Its unit, which comes from the ware. It can also have its own unit |
| `guide`, with `knife_guide` and `stove_guide` | The safety information |
| `ground`, `ink` and `stroke` | The colours for backgrounds, for text and for lines |
| `surface`, `control` and `mark` | Corners, distances and typeface. The minimum height of a `control` is 48, which is sufficient for a finger |

This is a cake. All the other data comes from `kinds.cake`:

```
apple_cake {
  isa = "kinds.cake"
  title { value = "Äppelkaka" }
  …
  steps { bake { isa = "kinds.oven_step" minutes { value = 35 } until { value = "den är gyllene" } } }
}
```

## The design system

`design` in the model contains colours for the light and dark modes, distances, corners, typefaces and components.

- **Tokens** become `lib/design/tokens.dart`. All distances are multiples of `design.unit`. Thus one value changes the
  space in the full app.
- **Components** become `lib/design/components.dart`, with one widget for each component. A component gives the names of
  its tokens. A rule makes sure that its text has a colour for text.
- **The tab "Formspråk"** shows the full design system. It uses the design system, thus it is always up to date.
- **A test** measures the contrast of the text of each component in the two modes. It gives an error if the contrast is
  less than 4.5 to 1.

The colours of the drawings are in `xfg/draw.py`. They do not change with the model.

## Write recipes

```sh
export XFG_DB=$PWD/xfg/recept.db
xfg init && xfg import xfg
xfg-web --out lib --script generate.sh --text xfg
```

The first tab contains the recipes and the instructions, with forms in Swedish. "Generate" writes the app. It also
writes the model in `xfg/` for Git.

## Pictures

`python3 xfg/draw.py` makes the drawings. You must have `rsvg-convert`. To use a photo, put it in `xfg/assets/` and
select it at "Bild". The app shows all pictures with a width of 3 and a height of 2. `generate.sh` copies the pictures
that the model uses into the app, and puts them in `pubspec.yaml`.

`python3 xfg/draw.py icons` makes the icon of the app for phones and browsers. You must also have ImageMagick.

## Limits

The app does not keep the shopping list after you close it.

`flutter create` made the files that are not in `lib/`, `assets/` or `xfg/`. The exceptions are the name of the app, its
icons, and `test/app_test.dart`.
