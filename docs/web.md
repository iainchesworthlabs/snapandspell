# Playing in a browser

Snap and Spell builds to WebAssembly: the same program, drawn by Qt Quick into a page. This page says
what the web build is, what it does not have, how it keeps what a child has done, and where the
game is put on a web address. How it is built is in [Building](building.md#web) and how CI checks it is in
[CI](ci.md#web).

## What it is

- **One page and four files.** `index.html`, a boot script (`sns-boot.js`), Qt's loader (`qtloader.js`) and the
  program (`SnapAndSpell.js` and `SnapAndSpell.wasm`), with an icon and a manifest. It is a directory of
  static files: any web server serves it, over HTTP or HTTPS, from the root or from a folder.
- **The whole game.** Solo Play with the 2D board scene, the parent area and its settings, My jewels, the
  history, the languages, and Mode A's screens, which tell a browser has no camera and offer typing the board.
- **Nothing is sent anywhere.** The page asks for nothing from another site (a check of the bundle,
  `verify_web.sh`, fails if it does), the program has no network code, and the page's
  Content-Security-Policy tells the browser to refuse any connection but to the page's own site and to
  run no script but the bundle's own (no `eval`: the program is linked without dynamic execution for that).
  What a child has done stays in the browser.
- **A size.** The program is about 31 MB as built and about 11 MB sent by a server that compresses
  (`gzip`). It is a download on the first visit and is then in the browser's cache. The budget that CI holds
  it to is 40 MB and 14 MB: what takes most of it is Qt Quick itself, the fonts (2.8 MB), the English word
  list (1.7 MB) and the sounds (1.2 MB, 0.9 MB gzipped; most of that is the minute of music).
  The bundled fonts are Fredoka, Andika and the Noto Sans SC, JP and Hebrew subsets: eleven files.
  *Note, 2026-12-12:* the figures above were measured with both designs compiled in, and the build later reached
  the budget (14 MB gzipped against 14 MB; 39 MB against 40 MB) for that reason. The removal of Toybox on that day takes the old
  design's QML, its pixel art and its two pixel fonts (Pixelify Sans and Silkscreen, about 132 KB of font data)
  out of the build. The sizes are to be measured again on the next web build; the figures here are not yet new.

## What it does not have

| In the browser | Because |
| --- | --- |
| Sound and spoken words depend on the browser | Qt's WebAssembly kit has no Qt Multimedia and no Qt Speech, so the build's sound and speech go to the platform's own output (`libs/platforms/web/audio_output_web.cpp` and `speech_output_web.cpp`, over the browser's interfaces). The cues are played through **Web Audio**: the WAVs are read from the program's resources and decoded by the browser once, and a browser lets a page make sound only after the first touch, which a game's first press is. A spoken word goes through the browser's **speech synthesis**, and only through a voice that runs on the device (`localService`): some browsers list voices that send the text to a server, and the program sends nothing anywhere, so a browser with no local English voice says nothing. Neither has been heard in a browser yet; the web job compiles them and the bundle's checks hold the rest. |
| No shake of the device | No Qt Sensors in the kit. The Shake button, Space and a drag are the ways in, as on a desktop. |
| No camera: Mode A reads a typed board | No Qt Multimedia. The scan screens say "No camera" and offer **Type in your board**. |
| A vibration, where the browser has one | `navigator.vibrate`: Chrome on Android. Safari does not have it, and nothing vibrates in a desktop browser. The parent's Vibration setting shows only where it does. |
| Hebrew, Chinese and Japanese are drawn only in the characters the catalogues use | A browser has no system fonts the page may count on. The program carries Noto Sans SC, JP and Hebrew cut down to those characters ([Languages](i18n.md#changing-a-string)), as every platform's build does. Not looked at in a browser. |
| One thread | The multithreaded kit needs the page served with `Cross-Origin-Opener-Policy` and `Cross-Origin-Embedder-Policy` headers, which GitHub Pages cannot send. The one thing the game does on a thread of its own elsewhere, making a goal-word board, is done here in slices of about 8 ms between frames, so the page keeps drawing while it is made. A host that can send the headers could use the other kit later. |
| A viewport that is a phone's | A browser page has no least size: the layouts follow the width and the height of the page, as they do on a phone (narrow below 600, short below 500). The screens that are not yet laid out for a phone (Solo Play, the scanner) still want a window of about 900 x 620. |

## The licence it carries

The bundle has `LICENSE.txt` (the GPL) and `NOTICES.txt` (the same third-party notices the program shows
under About, Licences). Its notices differ from the desktop's in one respect: the desktop program is
GPL-3.0-or-later ([Licensing](licensing.md)), but the web bundle carries Qt's `qtloader.js`, which The Qt
Company offers under GPL-3.0 only or commercially, and `NOTICES.txt` says the bundle is conveyed under GPL
version 3 for that reason. That is the one GPL-only file in any package of this project, written by the
web build's author and not yet confirmed by the owner (a loader of the project's own would remove it).

## What it keeps, and where

The program's one file, its store (the child's words and stars and the grown-ups' settings), is written to
`/snap-and-spell` in the program's own file system. `sns-boot.js` makes `/snap-and-spell` a directory of the browser's
**IndexedDB** before the program starts, reads what an earlier visit left there, and writes it back every
four seconds and when the page is hidden or closed. So:

- Progress survives a reload, closing the tab and restarting the browser, **in the same browser profile and
  on the same address** (the origin).
- It is gone when the person clears the site's data, in a private window when the window closes, and in a
  browser that refuses IndexedDB (a private window of some browsers). The game still plays then, and keeps
  nothing past the page.
- It does not move to another device or browser. Nothing here syncs.

## Putting it on an address

The build makes the directory `build/web-release/web-bundle/` and CI zips it as `SnapAndSpell-<version>-web.zip`
(the `web-bundle` artifact of the [Web build](ci.md#web) workflow). A release builds the same bundle and
attaches it as `SnapAndSpell-<version>-web.zip` ([Releasing](releasing.md)).

**The address is the company website: `https://iainchesworthlabs.com/snap-and-spell/play/`**, a folder of a private
S3 bucket behind CloudFront, beside the product's pages ([The website](ci.md#the-website)). The game there is the one
of the latest final release: the website downloads the `SnapAndSpell-<version>-web.zip` that release attached and never
builds the game, and before the first final release `play/` holds a page that says the game is coming. A pull request preview has the pages only, because previews block every script.

What the website serves differs from the bundle in one way. CloudFront does not compress a file over 10 MB, and the
program is about 31 MB, so `libs/platforms/web/packaging/site_bundle.py` stores it as `SnapAndSpell.wasm.gz` and names
that file on the page's `<body data-module>`; `sns-boot.js` unpacks it in the browser (`DecompressionStream`, which a
browser from before 2023 may lack: the page then says the browser is too old). The web job starts this copy in Chrome
from a folder as well as the plain bundle from a root.

Served from a folder:

- Every address in the page and the manifest is relative, so nothing depends on the folder's name.
- The Content-Security-Policy is the page's own `<meta>` and its `'self'` is the origin, so it holds unchanged. It
  limits the page to `https://iainchesworthlabs.com`, which includes the rest of the company website, not only this
  folder.
- **The saved game belongs to the origin `https://iainchesworthlabs.com`, not to the folder.** Emscripten names the
  IndexedDB database after the mount directory, so it is the database `/persist` of that origin. Another page of the
  website that mounted IndexedDB at `/persist` would share it, and each could delete or overwrite the other's files.
  No other page is known to. Giving this game a directory of its own (`sns-boot.js`, `paths_web.cpp` and
  `platform.cmake` together) is the fix; it moves where progress is saved, so it is cheapest before the first
  publication and is the owner's decision.
- Clearing the site's data for `iainchesworthlabs.com` clears this game's progress with everything else there.

Elsewhere, for a copy of your own: unzip the bundle on any static host that sends
`Content-Type: application/wasm` for `.wasm`, or try it on a computer with
`python3 -m http.server --directory build/web-release/web-bundle` and open `http://localhost:8000`. A page opened
from `file://` cannot fetch a `.wasm`. Use HTTPS for anything public: a browser gives IndexedDB and the vibration
call only to a secure page, and `localhost` counts as one.

## What has been run

On a Linux machine with Emscripten 5.0.5 and Qt 6.12.0's `wasm_singlethread` kit, the program was built, linked
and run in a headless Chromium (software WebGL): Home, Solo Play's box screen, the shake and the drop of the 2D
scene, the board, the parent gate (held for two seconds), the parent dashboard and Mode A's setup screen
("No camera", "Type in your board") drew with the bundled fonts; the store file was written under `/persist` (the directory's name then)
and was there after a reload. Not run: Safari, Firefox, any phone or tablet browser, a real GPU, touch input,
or a long game. [CI](ci.md#what-the-web-has-and-has-not-shown) says which of this a workflow repeats: the build, the
bundle's checks and the start of the page in Chrome run on every change that touches the web build.
