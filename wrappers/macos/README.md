# The Mac app

This app shows the xfg editor in a window. You do not need a terminal or a browser. The programs `xfg` and `xfg-web` are
in the app.

[Download the app](https://github.com/epatel/blood-xfg/releases/latest), unpack it, and move it to Applications. You must have a Mac with Apple silicon and macOS 15 or
later. You can also build it:

```sh
make mac          # builds wrappers/macos/build/xfg.app
make mac_test     # builds it, and tests how it starts and stops the editor
```

To build it, you must have Blood, and Xcode with Swift 6. The app is then built for the processor of your
Mac.

## Use the app

- **Open a database:** use "Open Database…" or "Open Recent". You can also drag a `.db` file to the icon of the app.
- **Double-click a `.db` file:** the first time, use "Open With" in the Finder and select xfg. Other programs also use
  `.db`, thus the app does not become the first choice by itself.
- **Make a database:** use "New Database…". If you replace a file, the old file goes to the Trash.
- **Import text:** double-click a `.xfg` file, drag it to the icon, or use "Import Text…". The app asks where to save the
  new database. It imports the full folder of the file: all the `.xfg` files, and the templates in `entry` and `include`.
  The text does not change. If you edit the text later, import it again.
- **Generate:** first set the folders with "Folders for “Generate”…" in the File menu. The app keeps them for each
  database. They are the same as `--out`, `--script` and `--text` of `xfg-web`.
- **Values that you did not save:** the app asks before you close a window, quit, or go to a different page.

## How it works

Each window has its own `xfg-web`, on a free port. The app stops it when you close the window. If the app crashes, a small
shell process stops it.

A script gets the `PATH` of your shell. Thus it finds the same programs as in a terminal.

| File | Contents |
|---|---|
| `Sources/Server.swift` | Starts and stops `xfg-web` |
| `Sources/Tools.swift` | The programs in the app, and their environment. Also the import |
| `Sources/EditorWindow.swift` | The window with the editor, and the zip download |
| `Sources/FoldersSheet.swift` | The folders of a database |
| `Tests/main.swift` | The test. It does not open a window |
| `notarize.sh` | Makes the zip for other people |
| `icon.sh` | Makes `AppIcon.icns` from the icon of the guide |

## Give the app to other people

`make mac` signs the app only for your own Mac. On a different Mac, macOS stops an app from the internet that Apple did not
check. `make mac_notarize` prevents this. You must have an Apple Developer account with a Developer ID certificate.

1. Copy `wrappers/macos/.env.example` to `wrappers/macos/.env`. Git ignores this file.
2. Write your certificate, account and team in it. Make the app-specific password at https://account.apple.com.
3. Run `make mac_notarize`. It signs the app, sends it to Apple, and waits for the answer.

The result is `wrappers/macos/build/xfg-mac-VERSION.zip`. It operates only on a Mac with the same type of processor.
To publish it: `gh release create vVERSION --title vVERSION --notes "What changed" wrappers/macos/build/xfg-mac-VERSION.zip`
