# astros

A Flutter app that shows who is in space. The data comes from http://api.open-notify.org/astros.json. xfg makes all the
files in `lib/`. You can [try it](https://epatel.github.io/blood-xfg/demo/astros/) in a browser, with data from December
2026.

| In `xfg/model.xfg` | Result |
|---|---|
| `data` | A class with `fromJson` for each data type of the service |
| `sources` | A provider for each address |
| `screens` | The screens, and a tab for each screen that has an `icon` |
| `app` | The name, the title and the colour |
| `kinds` | The kinds of the other nodes: types of fields, and three types of screens |
| `ui` | The pages in `xfg-web` for all these nodes |

The folders of the templates have the same names as the folders in `lib/`. `xfg/entry` contains the templates that write
files. `xfg/include` contains the templates that other templates include, such as the three types of screens in
`screens/`.

```sh
sh generate.sh      # writes lib/
flutter run
sh test.sh          # checks lib/, runs the tests, and tries a changed model
```

## Pictures

A screen with a list can have a picture above the list. The value `hero` gives the picture, and its type is `file`. In
`xfg-web`, "Choose…" shows the files in the folder of the database. The files of this example are in `xfg/assets/`.

xfg writes only text. It writes the names of the pictures to `lib/assets.txt`. Then `generate.sh` copies those pictures
into the app. It also writes their names between the two `# xfg:` lines in `pubspec.yaml`. If the model does not use a
picture any more, xfg removes it from the list, but the copy in `assets/` stays.

The name of a field is also its name in the JSON data. Use `label` to show a different name in the app.

## Try changes in a database

```sh
export XFG_DB=$PWD/xfg/astros.db
xfg init && xfg import xfg
xfg set app.color 0xFF8C2F5D
sh generate.sh      # uses the database, because XFG_DB is set
```

You can also use the browser. "Generate" shows the changes in `lib/`, and then runs `generate.sh`:

```sh
xfg-web --out lib --script generate.sh --text xfg
```

With `--text xfg`, "Generate" also writes the model and the templates in `xfg/`. Thus Git gets your changes.

If `flutter run` is active, press `r` to see the changes in the app.

Do not edit the files in `lib/`, because xfg replaces them. To keep a change that you made in a database, also write it
to `xfg/`, as shown above.

## The files outside `lib/`

`generate.sh` writes to `assets/` and `pubspec.yaml`. `flutter create` made the other files. These parts are manual:

- `provider` and `http` in `pubspec.yaml`
- The permission to use the network, on macOS and in the release build for Android
- `test/app_test.dart`
