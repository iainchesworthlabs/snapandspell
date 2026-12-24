# Changelog

*For people following what has shipped. The project overview is the
[README](README.md).*

All notable changes to this project are documented in this file, in the
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) format. This project
adheres to [Semantic Versioning](https://semver.org/). Release notes are the
section of the version released (`tools/release/changelog_section.sh`); the
detail of how and why is in the git history and the pull requests.

## [1.0.0] - 2026-12-16

### Added

- **The parent dashboard says how many start tiles were shown this week.** "This week" gains "The start tile was shown for 3 of 12 words." It counts the tiles shown, not who asked for one.

- **A found word sparkles.** A burst of six small gold squares flies out from the last tile of a word you found and fades in about half a second, once. With reduced motion there is nothing to see, and the word and its jewel appear as before.

- **The application is ready for goal-word boards.** It carries the children's word lists, can make and play a goal-word board at a level and a size, and keeps the level and the words found in a new file, `goals.sns`, beside your saved progress, which is not changed. The two resets clear it too. No screen offers it yet.

- **The library makes goal-word boards.** A Starter or Explorer board holds a few words from the children's lists to find, with other words counting as bonuses and a clue that names a category and lights the first tile. `sns-cli --goal starter --seed 7` prints one. Those boards never hold a word of a short block list. No screen plays them yet.

- **The library reads the word lists for children, and can name a category as a hint.** `sns::Lexicon` loads the early-reader tier and the ten categories, and `category_hint` says "a 3-letter animal starting with C" for a word the child has not found, without the word. No screen offers it yet.

- **About shows where the privacy policy and the help page are.** Both addresses are written out in the grown-ups' area.

- **Snap and Spell can be built to play in a web browser.** The game, the parent area and My jewels run as a web page (WebAssembly) and keep a child's progress in the browser. The browser version has no sound, no spoken words, no camera and no shake of the device yet, and Hebrew, Chinese and Japanese wait for their fonts to be bundled. Putting it on a web address is a separate step (see "Playing in a browser" in the documentation).

- **The web build plays sounds and says words.** The cues play through the browser's Web Audio, and a found word is spoken by the browser's speech synthesis, using only a voice that runs on the device so that nothing is sent anywhere.

- **Snap and Spell has a website.** From the first release that publishes it, <https://iainchesworthlabs.com/snap-and-spell/> says what the game is, has its privacy and support pages, and runs the web version of the game.

- **Text size can be set to 200%.** The grown-ups' Settings offer a fourth size, twice the usual, for children and grown-ups who need larger writing. Home, the box, the board, My jewels, the grown-ups' area and the board scanner were checked at it on a desktop window and on a phone held either way up.

### Changed

- **Back from a board goes to the box, and the summary can change the board size.** Back on a board in play now goes to the box, where the size is chosen, rather than to Home with the board waiting behind the Play button; Back from the box goes Home. After a board, "Change board size" sits between Play again and Home.

- **Words are said by a better voice, and the parent area names it.** The game now picks an English voice on purpose instead of taking whichever one the device or browser lists first: one for the device's own region, a natural-sounding one (Enhanced, Premium, Natural) in preference to a plain one, and a robot or novelty voice only when there is nothing else. Before, a device set to another language could read "but" with that language's rules. The Settings page has a new "Voice for words" row that names the voice in use and says how to add a clearer one. The voice still runs on the device and nothing is sent anywhere.

- **The block list of rude words applies at every level.** Open boards, boards you scan or type in, and free play no longer count, read out, save or reward a word on the list, and no board the game makes spells one. The list is short and matches whole words, so it cannot promise to catch everything.

- **Your child can pick the words from the box, and bigger boards ask for longer ones.** Under the board size the box now has Starter, Explorer and Open, with a line saying what the chosen one asks for; the grown-up's level is where it starts. From a 5 by 5 board Starter adds four-letter words and Explorer adds six-letter ones.

- **The Chinese interface is named zh_CN.** The saved file moves to store format 3, which renames a saved Chinese language setting from `zh`; the file as it was is kept beside the new one as `store.sns.v2`.

- **Settings that did nothing are gone from the grown-ups' area.** Board, Clock and its length belong to the old free play and no longer show.

- **The grown-ups' gate asks a question after the hold.** After the two-second hold comes a times-table question that a child of five or six cannot answer, with four answers to choose from.

- **A goal board can always be cleared by a child who keeps finding words.** After three bonus words without the goal word, the clue comes by itself; with one goal word left, Help me has a last step that lights every tile of the word, and after six bonus words Pip fills the last slot with the child and the board is cleared. Pip's word earns no jewel and is not added to the collection. None of this happens when a grown-up has turned the help off.

- **The iPhone and iPad build goes to TestFlight.** A release now builds the iOS app for the App Store, has Apple check it and uploads it, and the owner's invited testers install it from the TestFlight app; there is no longer an `.ipa` to download or an install page, because a file that installs on chosen devices lists them, and this repository is public. The app's identifier on iOS, Android and macOS is now `com.iainchesworthlabs.snapandspell`.

- **A new home screen is on its way.** Pip says hello beside the treasure box, one big button starts a game, the board size can be chosen there, and My jewels, earlier boards and the grown-ups' real board are each one press away.

- **My jewels is a collection of shelves.** Each word family has a shelf with its own jewel shape, bonus words are stars, and a tap on a word reads it aloud. There are no scores. Words you found before goal words arrived are kept on a shelf called Earlier words.

- **The parent area has the new look.** The gate is one large round button with a ring that fills while it is held,
the dashboard shows the goal words found in each word family in place of the vault and the best board, the level is
the first setting, and each reset asks in a sheet of its own before it clears anything.

- **A real board is played like the game's own boards.** Set one up with the camera or by typing it, and the game finds the words from its children's lists that your board holds. Your child fills a slot for each, earns a jewel for it and a star for any other word, and the jewels join the collection. Setting up, checking and playing use soft letter tiles, a three-step guide and Pip, the small jewel who says what to do.

- **Solo Play has a new look and a new game.** Each board asks for a few words: shake the treasure box, trace a word, and watch its jewel fly to its place while Pip cheers. Help says the word's family, how long it is and where it starts. Any other real word earns a star, a cleared board gets confetti, and earlier boards are one press from Home.

- **New sounds.** Every sound is new: soft wooden, watery and bell-like notes in one key, a note that climbs as a word
grows and a little tune when a board is cleared. A calm tune can play on the home screen: it is off until a grown-up turns Music on in the parent area, and the choice is remembered.

- **My jewels follows the Toybox design.** Stars, points and words are three big panels with six-digit figures, the week is a bar chart of the stars of each day (beside the rest on a wide window), and the best boards, the words and the earlier boards follow. The figures are read out as plain numbers.

- **Chinese, Japanese, Hebrew and Yiddish text is set in a typeface that comes with the app.** It no longer depends on the fonts a computer happens to have: the app carries Noto Sans for each of these languages (0.86 MB in all), so the screens look the same everywhere, including in a browser.

- **A new icon.** The app's icon is now Pip, the pink jewel, on the lagoon, on every platform and on the website.

- **The game is called Snap and Spell.** The name people see, the app name under the icon, the window, the installers and packages, the Android and macOS identifiers (`com.iainchesworthlabs.snapandspell`) and the command-line tool (now `sns-cli`) all change, and the program's saved-progress file ends in `.sns` instead of `.wjs`, so progress saved by an earlier development build is not found.

- **The scanner says how to hold the board and asks the camera for a sharper picture.** A hint under the frame asks for the whole board in the picture, from above, with no lamp reflected in the dice; the camera is asked for continuous focus and a picture at least 1280 pixels wide where the device has them. The messages for a camera that is refused or missing say what to do, and the camera's usage text says pictures are not kept or sent.

- **The scanner reads real lettering.** It now knows the letter shapes of ordinary typefaces, finds the board when light or a busy table hides some of the dice, uses the line under M, W, N and Z on dice that have one, and rings far fewer letters for you to check. It has been measured on drawn boards, not yet on photographs of real ones.

- **About says what the licence is and where the source is.** The parent area's About page has three cards: the version, "Licence and source" (the licence in words, and the address of the public source, with this build's release and commit above it) and privacy. The Chinese, Japanese and Hebrew faces gained the few characters the new words need.

- **The application has a new palette and typefaces.** The page is sunshine, text and outlines are night purple, panels are cream, and selection is coral; the dark scheme is the same palette on deep purple. Titles, buttons and labels are set in Pixelify Sans, small labels in Silkscreen, and the words a child reads, the dice and every number in Andika. Text is never smaller than 14 pixels. Shapes, shadows and pictures follow in later changes.

- **The dice, the tray and the path look like the new design.** A die is cream with an outline and a hard shadow, and turns coral and sinks when it is on the path; the tray has a thick outline and a hard drop; and the path is a dotted trail of ink squares with a cream centre that leaves the letters readable.

- **Home looks like the new design.** The bar sits on the page with the name in pixels and a coral shadow, the second sentence under "Shake. Find. Collect." is gone, and each of the two cards ends in a full-width button: a tall Play for the child, a smaller Continue for the grown-up.

- **The grown-ups' gate, the box and the parent icon are in the same style as the rest.** The gate is a cream card with a thick outline and a hard shadow, its "Hold to enter" is the dark button that sinks while it is held, and the progress is twenty steps that fill, one a tenth of a second. The closed box on Home and Solo Play has a cream lid with a coral label and one hard shadow, with no soft shadow or gold trim. The grown-ups' icon is a rounder head over sloping shoulders.

- **The parent area follows the Toybox design.** The four tabs are buttons, the chosen one coral; each group of settings is one outlined panel with a dashed line between its rows; and the My boards icon is filled.

- **The icons and the jewels are drawn in pixels.** Back, Close, Done, Again, the grown-up, the history boards, the hint ring and the shake die are pixel icons, and a found word's jewel is a pixel diamond, a cut gem or a star, so the tier is the shape as well as the size.

- **The shake and the drop are pixel art, and Qt Quick 3D is gone.** The closed box hops in steps, its lid lifts in four steps and each die falls through six frames; with reduced motion the box stays still and the dice fade in. The program no longer links Qt Quick 3D, so it is GPL-3.0-or-later like its sources, and it is smaller.

- **Buttons, cards and dialogs have the heavy outlines and hard shadows of the new look.** A button has a 3 px outline and a 4 px shadow and sinks onto it when pressed; a disabled one is dimmer with a dashed outline; a destructive one has a pink outline and a cross; the chosen answer is coral with a check mark; cards and dialogs have a 4 px outline and a 6 px shadow; and the keyboard focus is a dashed ring.

- **The side of Solo Play is the page with a card on it.** The "Words I found" card has the heavy outline and hard shadow of the new look, and the grey strip and the line behind it are gone.

- **Dice say what they are with a little disc on the corner.** A die on your path shows its place (1, 2, 3), the help's start tile is sunshine with a play mark and its next letter with a square, a word you found turns the dice green with a check, a string that is not a word shakes sideways with a pink outline and a cross, and a letter the scanner is unsure of has a question mark.

- **The web version's loading page has the new look.** While the game loads, and if it cannot start, the page is the teal of the game, by day and by night, with four letter tiles that light up in turn. An installed web app takes the same colour.

- **The web game saves under its own name in your browser.** Progress stays on your device, in a browser database called `snap-and-spell` that other pages of the same website do not share.

- **The Windows files say whether they are signed.** The ZIP and the installer are named `...-win64-unsigned` or `...-win64-testsigned`, and with a test signature the two programs and the installer carry an Authenticode signature that only a machine trusting the test CA accepts. Nothing is signed until the repository variable `SIGN_WINDOWS` is set to `test`.

- **The words you found are chips that wrap.** On a small phone the "Words I found" card showed one word at a time; the words are now chips, as wide as each word needs, so two or three show in a row. The same list is used in Find words.

- **The grown-ups' dashboard no longer lists phonics sounds as "not met yet".** On goal-word boards a sound can never change, so the card of sounds is hidden whenever the dashboard shows goal progress; it still appears on a dashboard that has none.

- **The earlier boards are still there after the app is closed.** The last twelve boards that had a word found on them, made ones and real ones, are kept on the device, so "Earlier boards" no longer starts empty each time. Only the letters of each board and the kind of each find are kept, never a time; Reset clears them with the collection.

### Removed

- **The old look and the free-play game are gone.** The program has one design, Lagoon, and one way to play, the goal-word boards. The Board (standard or phonics), Phase, Focus sounds and Clock settings of the old free play no longer show in the grown-ups' area, and the typefaces of the old look (Pixelify Sans and Silkscreen) are no longer bundled; what was saved for those settings stays in the store as it was, and nothing in the saved file changes. If the children's word lists cannot be read, Solo Play says so kindly instead of showing another game, and a real board that is not square waits on the check screen until its size is chosen.

### Fixed

- **The version block in About names a release or a commit.** It no longer shows the name of the old Win32 tag (`legacy-win32-...`) in front of the commit.

- **Capture is in view on a phone on its side, and Home fits at the largest text.** Setting up a board with the camera on a phone held sideways put the picture above the buttons and Capture below the screen; the picture is now beside the words and buttons. On Home at 150% text the cards' pictures give way first, so Play and Continue are in view in the default window.

- **Chinese can be chosen in the settings.** Pressing 中文 under Language in For grown-ups did nothing.

- **The grown-ups' area locks when you leave it for the scanner.** Pressing Back from the scanner or a real board could reach the grown-ups' pages without holding the button.

- **The language follows the order of the languages the device lists.** A phone that lists English (UK), then German and French now gets English, not whichever language the device's region setting happens to name. Any English variant is English, a language without a catalogue is skipped for the next one, and Traditional Chinese, which has no catalogue, is no longer shown as Simplified. Parent area, About now says which language is in force, what chose it and every language the device offered.

- **The grown-ups' area locks when the app goes to the background.** It used to stay open when you came back to the app.

- **On a phone held upright, the check screen shows its buttons.** After the camera has read a board, or a grown-up has typed one, "Start playing" and "Start over" were a scroll below the size choice; the panel now takes the room they need and the board gives a little, never less than 48 points a tile. The buttons are the smaller pair on a narrow screen, so they sit on one line, and "Turn" is beside the board's size instead of under it. On a phone on its side the size choice is no longer cut across its buttons.

- **The playing screen fits a phone on its side.** Clear and Done were below the bottom edge of the screen.

- **Right-to-left Solo Play shows its board, and long translations fit a phone.** In Hebrew and Yiddish the board on a wide window (a tablet or a phone on its side) was drawn off the right edge of the screen, and the panel slid in from the wrong side; both are fixed. A card's title in German, and a button label in Japanese with no spaces in it, now wrap inside their card instead of being cut off or running past it. Home's two cards line up their titles, sentences and buttons when they sit side by side, as on an iPad held upright.

- **On a phone, Home and Solo Play fit the screen, with nothing to scroll down to.** Home shows one big card at a time, Play first and the grown-ups' card a swipe to the side (the next card's edge is in view), instead of a page that ran off the bottom. In Solo Play the board shrinks a little so that the word in hand, the words found, "Show me a start", "Finish board", Clear and Done are all on the screen at once, and the choice of board and Shake are on the screen before the shake. On a phone on its side the board is a square as high as the screen and the panel beside it holds the words next to the buttons.

- **The parent area's tabs fit a phone.** The Dashboard, Settings, About and Licences tabs used to run off the left edge of a phone held upright. They are tighter on a narrow screen and wrap onto a second row when the text size makes them too wide.

- **The scanner and the assistant fit a phone.** The check screen's board gets the room it needs for tiles of at least 48 points on a small phone, its panel scrolls with "Start playing" in reach, a long screen title wraps onto a second line instead of being cut off, and the letter picker's own-letters box has room to say what it is for at the largest text size.

- **Solo Play fits a phone, upright or on its side.** The board takes the width of the screen and the panel the room under it, so the board sizes and the Shake button are no longer pushed off the bottom, and Clear and Done stay at the foot of the panel instead of scrolling away. On a phone the top bar keeps its Back arrow, the screen's name and the grown-ups' button on one line, and the end-of-board sheet scrolls under its heading with Play again and Home kept in view, also at the largest text size. Words such as "finished" are no longer drawn with a broken "fi" in the pixel typeface.

- **The summary on a phone on its side shows more of the words.** The stars and points now stand beside the words instead of above them, so two words show where one did. The Parent area, My jewels and the other screens were checked at phone size and needed no change.

- **The app fits a phone's screen.** On an iPhone or an Android phone the window is the screen, in either orientation, and the screens sit inside the notch, the rounded corners and the home indicator. Before, it opened as a 900 pixel desktop window pushed off the right and bottom of the screen. On a narrow screen the "My boards" and "My jewels" buttons on the top bar show only their pictures (a screen reader still says their names), and the Home cards stack. The name under the icon on iOS and macOS is "Snap and Spell", with the spaces.

- **The grown-ups' area says that jewels are kept and cleared.** Clearing stars and stickers also clears every jewel, and the question before it did not say so.

- **The background reaches the edges of a phone with a notch.** A band of a different colour showed where the safe area began.

- **Screens appear sooner and all at once.** Going to a new screen could show only the background for a few seconds.

- **A sheet's dimming covers the whole window.** The notch and home-indicator strips were left undimmed behind the boards, letter and reset sheets.

- **Easier to press on a phone.** The word slots are taller to touch, the whole of the Back button works on the board screens, and a label and the web addresses in About are no longer cut.

- **A Simplified Chinese phone in Hong Kong, Macao or Taiwan gets the Simplified interface.** The device language `zh-Hans-HK` (and `-MO`, `-TW`) was read as Traditional, which has no catalogue, so the app opened in English; a script of Hans now wins over the region.

- **A goal word on a phone can be pressed anywhere in a finger's height.** The slots that ask for a word's clue are drawn the same size as before, but their touch (and the Tab key's focus ring) is now 48 high, as the other controls are, and a little more room is left between the rows of slots on a phone. On the camera screen at big text on a short window, the last button is kept inside the window.

- **Pip's cheeks and eyes are smooth at any size.** They were round rectangles, which show as steps of pixels when Pip is large (a big iPad, the App Store header); they are curves now.

- **The playing screen fits an iPad held on its side.** With a board of many words, or large text, Pip, the words to find, Help me, Clear and Done were taller than the board, so the buttons hung below it and off the bottom of the screen. The column beside the board now takes smaller words, a smaller Done and, if it must, a smaller Pip until it fits.

- **A screen reader can press the parent area's tabs, and an empty square on the board check screen is called "Empty".** The tabs (Dashboard, Settings, About, Licences) now answer the press that TalkBack and VoiceOver send, and a square with no letter yet is read as "Empty, row 1, column 2" instead of a bare place.

### Security

- **The program is built with the standard hardening flags.** A stack protector, fortified library calls, a position-independent executable with read-only relocations and immediate binding, and control-flow protection are now on in every release build, on Windows with `/GS /guard:cf /sdl`.

## [Unreleased]

Nothing yet beyond 0.1.0. Add a line here for a change a person using the
program would notice.

## [0.1.0] - unreleased

WordJewelsSolver began in 2013 as a Windows-only Win32 and DirectShow program.
0.1.0 is its rebuild as a portable C++23 CMake project, and the first release.
Nothing has been released yet: the release pull request gives this section its
date. **What is verified and what is not** is in
[Requirements and traceability](docs/requirements.md); the short version is at the
end of this section.

### Added

**The solver**

- A solver library with no GUI and no operating system code (`wjs::lib`): board
  parsing (tiles of one to three letters, 1x1 to 16x16), a trie dictionary,
  Boggle and rarity scoring, and a depth-first search that finds every word.
- `wjs-cli`, a command-line solver: a board and a word list in, the words, their
  scores and the tiles that spell them out; `-d`, `-m`, `-s`, `--repeat`, and
  exit codes for each failure.
- The English word list is ENABLE, unmodified, in `data/dictionaries/` with its
  source and SHA-256 recorded; ten category lists and a core tier of 237 words are
  in `data/lexicon/` (checked against ENABLE; nothing reads them yet).

**Solo Play, a game for a five- or six-year-old (Qt Quick, `WJS_BUILD_APP`)**

- Shake a box of dice (a button, Space, a drag, or the device) and the dice fall
  into a board; trace words with a finger or tap them in order; hear each word; collect
  jewels. The board is the project's own dice at 3x3 to 6x6 (re-rolled until a
  board holds a word), played against the full dictionary: **there is no block
  list, so any ENABLE word can be shown and spoken**. A parent can switch to a
  phonics board (words planted from a phase's data and checked by the solver) when a
  phase directory is given; no phase data ships, because it needs a literacy reviewer.
- The 3D shake and drop (Qt Quick 3D) behind one seam, with real six-face dice,
  rigid-body dice, a staged script and a 2D board it settles into; reduced motion
  keeps the box still.
- Stars by word length (+1, +2, +5), points, a start-tile help (off, the start tile,
  or the start tile then its first two letters), **Finish board**, and a summary
  card when a board ends (the design's calm resting screen was not built). A game
  in progress is saved on every find and found again on the next run. **My jewels**
  shows the child's collection: stars, points, words, the best board for each size
  and the week.
- Sound, speech, motion and touch: placeholder sounds owned by the project, the device's
  own voice for whole words, the accelerometer for the shake (Qt Sensors), and a
  haptics interface (a no-op on the desktops). The sound-it-out sequence is built
  and says only the word until phoneme recordings exist.
- The interface in eight languages (English, French, Spanish, German, Yiddish, Hebrew,
  Chinese, Japanese), with right-to-left layouts for Hebrew and Yiddish. The
  translations are mechanical and unreviewed.
- One design system, the Jewel Box (`apps/app/qml/kit`): tokens, text roles, buttons,
  choices, cards, sheets, light and dark, text size 100, 125 or 150 %, reduced motion
  that follows the system, and tests that hold contrast, target sizes and the absence
  of hand-written values.

**The parent area**

- Behind a gate that is one two-second press-and-hold: a dashboard (the week, the
  sounds a child has met and found, the words, the best board), settings (help,
  board mode, phase, focus sounds, board size, sound, celebration sounds, sound it
  out, vibration, shake, motion, colour scheme, language, text size, **a board clock**
  that is off by default, counts up or counts down), About and licences, and a
  two-step reset.
- A local store: one small versioned file in the per-user data directory, written
  atomically, bounded, migrated, kept aside when damaged, left alone when newer. It
  holds no duration, identity, image or sound. No audio is captured, nothing is sent,
  and there is no export; source scans check it in CI.

**Mode A, a real board and a helper**

- A reader that finds a board in a camera frame and reads its letters, a
  confirm-and-correct screen so the solver sees only a confirmed board, a letter picker,
  a typed-board path when there is no camera, and an assistant screen that lights a
  start tile. A desktop camera over Qt Multimedia gives a live picture and one
  capture; the frame is read in memory and never kept. It is reached through the parent
  gate. **It has been tested on drawn frames only**; no real board has been read.

**Platforms, packaging and releases**

- Windows, Linux and macOS desktops, with everything that differs between operating
  systems in `libs/platforms` and a check that nothing else does; an iOS platform and an
  ad-hoc build for the author's own devices (written, never run on a device); an Android
  build (an APK and an AAB, built and signed on Windows and in CI jobs, never run on a
  device).
- CPack packages: Windows ZIP and NSIS installer (version resource, icon, shortcut),
  Linux AppImage, tar.gz, deb and rpm (the last two the command-line solver), macOS
  bundle and disk image; `NOTICES.txt` and the GPL text beside every package; a
  Release package is checked for Tracy, sanitizer runtimes and debug symbols.
- A release pipeline (`release.yml`): Release builds of every package, an SBOM
  (CycloneDX 1.6), `SHA256SUMS`, GPG signatures, build-provenance attestations, a source
  archive, a rehearsal mode, and `tools/release/verify_release.*` to check a download
  (the key's fingerprint is in [SECURITY.md](SECURITY.md#verifying-a-release)). **It
  has not run on GitHub yet.**
- A documentation site built strictly by `docs.yml` and published from `main`.

**Quality**

- Tests in four tiers (unit, integration, system, ui) plus a quality tier of checks
  about the tree: platform isolation, privacy, packaging, translations, toolchain pins,
  profiling presets, the requirements matrix; Qt Quick Test suites for the screens; a
  coverage gate (90 % lines, 80 % branches over `libs/core`); a performance tier of exact
  work budgets; a smoke mode for the application.
- Profiling with Tracy in Debug and profiling builds only (it opens a TCP port, so no
  release has it), a macro-free zone wrapper, a registry of required zones, trace checks.
- CI on Windows, Linux and macOS with warnings as errors and sanitizers, nightly
  clang-tidy, MSVC analysis, CodeQL and Clang sanitizer jobs, formatting, a text policy for
  commits and pull requests, and repository rulesets as code.

### Changed

- Hardening before release: overflow-safe frame and board arithmetic, checked options and
  errors in the scanner, a store that checks and bounds what it reads, focus sounds that really steer
  the board, a worker thread for the scan read, honest accuracy targets held against a
  third test split, and many analyser findings fixed.
- The scanner's accuracy figures are bounds derived from tuning counts and are looser than
  the first targets (silent-error bounds of about 1 to 2 %, not 0.3 to 0.5 %), because a
  small synthetic corpus cannot confirm less.
- vcpkg is one shared clone found through `VCPKG_ROOT` (not a submodule), pinned by
  `cmake/vcpkg-commit.txt`; the toolchain versions are pinned in one file and held to the
  workflows.
- Rebuilt as a portable C++23 project: the Visual Studio solution is replaced by CMake,
  Ninja and presets; the program is split into a library, front ends and a platform layer.

### Removed

- The Win32 and DirectShow program (the solution, the engine, the capture and renderer
  code, the Win32 window); the code remains in the git history before the rebuild.

### Known limits

- No real board, camera or device has been used. The scanner is tested on drawn frames,
  the iOS and Android builds have never run, and there is no web build.
- No child has played it. Accessibility is by convention and untested with a screen reader;
  there is no live announcement of a found word.
- The phonics board has no data (it needs a literacy reviewer), so the sound-it-out sequence
  has no sounds and the game plays the standard board.
- The eight translations are mechanical, and about a third of each non-English catalogue is
  still the English text.
- Confetti, sparkle and the Mega burst of the design are not built.
- The parent gate is a brake against accidents, not security; "My jewels" shows a child a
  best score; the board has no block list; a parent-set board clock exists although the
  original design had none. Each is a recorded decision
  ([roadmap](docs/roadmap.md#4-decisions-that-gate-the-plan)).
- The performance work budgets run in the Release leg and the release workflow, not in
  the three required Debug legs.
- On Windows, opening a file by a path longer than `MAX_PATH` fails: the executables are not
  long-path aware.
