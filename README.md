# Flutter Chess

A chess app built with Flutter. Play against a friend on one device, or
against the Stockfish engine.

## Running

```bash
flutter pub get
flutter run            # pick a device, or e.g. -d macos / -d chrome
flutter test           # rules engine tests
```

## Play vs Computer (Stockfish)

| Platform        | How the engine runs                                    |
|-----------------|--------------------------------------------------------|
| Android, iOS    | Built in through the [`stockfish`](https://pub.dev/packages/stockfish) package |
| macOS           | The official Stockfish program, bundled into the app   |
| Web             | Stockfish compiled to WebAssembly ([stockfish.js](https://github.com/nmrugg/stockfish.js), "lite single-threaded" build in `web/stockfish/`), running in the visitor's browser |
| Windows, Linux  | Not available (the button is greyed out)               |

Stockfish always runs on the player's own device, so Play vs Computer needs
no server and works offline.

### Website (e.g. GoDaddy)

```bash
bash scripts/build_web.sh                      # site at yoursite.com/
bash scripts/build_web.sh --base-href /chess/  # site at yoursite.com/chess/
```

This builds the site, bundles everything it needs (no files are loaded from
Google's servers), adds an offline service worker (`sw.js`) and an
`.htaccess` with the right file types, and zips it all into
`build/flutter_chess_web.zip`. Upload the zip to `public_html` (or a
subfolder) in cPanel's File Manager and extract it there.

### Website on Vercel

```bash
npm i -g vercel                     # once
bash scripts/build_web.sh --vercel  # build and deploy
```

The site is built on your computer and the finished files are uploaded
(Vercel's build servers don't have Flutter). The first deploy asks you to log
in and name the project; later deploys reuse that. Vercel serves the site
over https automatically. The build includes a `vercel.json` (Vercel ignores
`.htaccess`) so browsers always check for a new version.

### Offline

After the first visit the site, including Play vs Computer, works with no
internet connection. This needs the site to be served over **https**
(service workers don't run on plain http). The web engine is the smaller
"lite" Stockfish: weaker than the full one, but still far stronger than any
human, and only about 1.9 MB.

### macOS setup (once)

The engine program is large, so it isn't stored in git. Download it with:

```bash
bash scripts/get_stockfish_macos.sh
```

This puts it in `macos/stockfish/stockfish`. The Xcode build step
"Embed Stockfish" copies it into the app and signs it, so just rebuild:

```bash
flutter run -d macos
```

If you skip this step the app still builds; Play vs Computer is just greyed
out on macOS.

## Settings

Saved on the device: your colour against the computer (White, Black or
Random), difficulty (Easy, Medium, Hard) and legal-move hints.
Difficulty values are in `lib/values/constants.dart`.

## Project layout

- `lib/chess/chess_logic.dart`: the rules of chess (pure Dart, tested in `test/`)
- `lib/engine/`: talking to Stockfish
- `lib/board.dart`: game screen
- `lib/home.dart`, `lib/settings_screen.dart`: start and settings screens
- `lib/theme/app_theme.dart`: colours and button styles

## Licence note

Stockfish, the `stockfish` package and stockfish.js are licensed under the
GNU GPL v3 (see `web/stockfish/COPYING.txt`). That's fine for personal use
and public source code. If you distribute the app, including by putting the
website online, it has to be released under GPL-compatible terms, with the
source available (a public GitHub repo linked from the site covers this).
