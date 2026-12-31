# The Mac app

This app shows the xfg editor in a window. You do not need a terminal or a browser. The programs `xfg` and `xfg-web` are
in the app.

```sh
make mac          # builds wrappers/macos/build/xfg.app
make mac_test     # builds it, and tests how it starts and stops the editor
```

You must have Blood, and Xcode with Swift 6. The app operates on macOS 15 or later. It is built for the processor of your
Mac.

## Use the app

- **Open a database:** use "Open Database…" or "Open Recent". You can also drag a `.db` file to the icon of the app.
- **Double-click a `.db` file:** the first time, use "Open With" in the Finder and select xfg. Other programs also use
  `.db`, thus the app does not become the first choice by itself.
- **Make a database:** use "New Database…". If you replace a file, the old file goes to the Trash.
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
| `Sources/Tools.swift` | The programs in the app, and their environment |
| `Sources/EditorWindow.swift` | The window with the editor, and the zip download |
| `Sources/FoldersSheet.swift` | The folders of a database |
| `Tests/main.swift` | The test. It does not open a window |
| `icon.sh` | Makes `AppIcon.icns` from the icon of the guide |

## Give the app to other people

The build signs the app only for your own Mac. On a different Mac, macOS stops an app from the internet that Apple did not
check. To prevent this, sign the app with a Developer ID certificate and let Apple notarize it. `SIGN` gives the name of
the certificate to `build.sh`. This project does not do the notarization yet.
