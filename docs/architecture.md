# Architecture

Snap and Spell is a small library of game logic with thin front ends on top
of it, and a separate layer for the few things that differ between operating
systems. This page says what is there. What is not built yet is listed at the
end and in the [roadmap](roadmap.md).

## Source layout

```text
libs/
  core/                sns:: the game logic. GUI-free and OS-free
    include/sns/         board.hpp  dice.hpp  dice_sets.hpp  dictionary.hpp  scoring.hpp  solver.hpp
                         path.hpp  phase_data.hpp  seeding.hpp  deal.hpp
                         lexicon.hpp  level.hpp  goal_board.hpp
                         grapheme_binder.hpp  shake.hpp  game_rules.hpp
                         game_session.hpp  sound_it_out.hpp
                         calendar.hpp  settings.hpp  store.hpp  session_store.hpp
                         parent_gate.hpp  dashboard.hpp  goal_report.hpp
                         feedback.hpp  motion.hpp
                         solver_work.hpp  binder_work.hpp  profiling_types.hpp
                         version.hpp.in (configured into a generated header)
    src/                 board.cpp  dice.cpp  dice_sets.cpp  dictionary.cpp
                         scoring.cpp  solver.cpp
                         path.cpp  phase_data.cpp  seeding.cpp  deal.cpp
                         lexicon.cpp  level.cpp  goal_board.cpp
                         grapheme_binder.cpp  shake.cpp  game_rules.cpp
                         game_session.cpp  sound_it_out.cpp
                         settings.cpp  store.cpp  store_format.cpp  session_store.cpp
                         parent_gate.cpp  dashboard.cpp  goal_report.cpp
                         feedback.cpp  motion.cpp  version.cpp
                         ascii.hpp  draw.hpp  planter.hpp (internal)
    variants/            profiling-enabled/sns/profiling.hpp   (Tracy behind it)
                         profiling-disabled/sns/profiling.hpp  (empty)
  scan/                sns::scan: finds a board in a camera frame and reads its
                       letters. Portable and Qt-free; links sns::lib for Board
    include/sns/scan/    frame.hpp  image.hpp  geometry.hpp  segment.hpp
                         board_finder.hpp  stroke_font.hpp  outline_face.hpp
                         glyph_reader.hpp  reading.hpp  reader.hpp
                         confirmation.hpp  work.hpp
    src/                 board_finder.cpp  confirmation.cpp  geometry.cpp
                         glyph_reader.cpp  grid_fit.cpp  image.cpp  outline_face.cpp
                         reader.cpp  segment.cpp  stroke_font.cpp
                         grid_fit.hpp and scratch.hpp (internal)
    src/faces/           the letter outlines of three typefaces, made by
                         tools/scan/make_faces.py, each under its font's licence
  platforms/           everything that differs between operating systems
    interfaces/sns/platform/
                         console.hpp  paths.hpp  camera.hpp  board_reader.hpp  haptics.hpp
                         fatal_error.hpp  window_chrome.hpp
    detail/              what no platform differs in: camera_unavailable.cpp,
                         board_reader_portable.cpp, haptics_none.cpp,
                         fatal_error_stderr.cpp, window_chrome_none.cpp
    windows/             console_windows.cpp  paths_windows.cpp  fatal_error_windows.cpp
                         window_chrome_win.cpp  platform.cmake  packaging/
    linux/               paths_linux.cpp  platform.cmake  packaging/ (AppImage recipe)
    macos/               paths_macos.cpp  platform.cmake  packaging/ (bundle, signing)
    ios/                 paths_ios.cpp  haptics_ios.mm  platform.cmake  packaging/ (Info.plist.in,
                         Assets.xcassets, verify_ipa.sh): written, never run on a device
    posix/               console_posix.cpp (shared by Linux, macOS and iOS)
apps/
  cli/                 src/main.cpp: sns-cli
  app/                 the Qt Quick application (SnapAndSpell; SNS_BUILD_APP=AUTO)
    qml/Main.qml         the window: a shell that shows the screen Navigation names
    qml/Navigation.qml   which screen is on show and where Back goes; qml/Feedback.qml, the
                         one seam every cue goes through; qml/SafeStage.qml, the water and
                         the device's safe area (module SnapAndSpell)
    qml/lagoon/          the Lagoon kit (module SnapAndSpell.Lagoon): LagoonTheme (the
                         tokens), LagoonLabel, LagoonButton, LagoonPanel, LagoonJewel, Pip,
                         the tray, the letter tile and the other parts every screen is built from
    qml/home/            LagoonHome and its cards (LagoonHomeWording: its sentences)
    qml/solo/            LagoonSoloScreen (the box, the playing screen and the end-of-board
                         summary) with the Lagoon play files of lagoon_play_files.cmake,
                         LagoonNoListsScreen (shown when the word lists failed to load),
                         LagoonJewelsScreen and the Collection files (My jewels), and
                         LagoonHistorySheet (the boards of this run)
    qml/scan/            LagoonScanScreen (the camera and the check), LagoonCheckScreen,
                         LagoonRealBoardScreen (the confirmed board, played with goal
                         words), the letter picker, ScanLagoon* parts and ScanWording
    qml/parent/          lagoon/LagoonParent* (the gate, the dashboard, the settings, the
                         about page and the licences) and ParentWording (every sentence a
                         parent reads; module SnapAndSpell.Parent)
    src/                 the application's C++ (the QML elements and models, the program itself)
      main.cpp             the program: options, the one store, the game's setup, the
                           window; startup_failure.* says why it could not start
      camera/              CameraSource (QML element: the live view and one frame),
                           CameraBackend (its variant seam), frame_conversion.*
      scene/               the profiling seam's C++ for QML: the Profiler singleton (profiler.*)
      goal/                GoalModel and GoalSlotModel (what Solo Play and the real board
                           bind to), GoalContext, and the goal board's job
      solo/                solo_game_setup.* (the word list, dice and phases the program
                           loads; it no longer makes a game), path_tracer.* (the touch
                           half of making a word)
      feedback/            FeedbackEngine (the one cue seam's engine), SoundEngine,
                           Speech, MotionSource and SoundSequencePlayer (with its
                           ClipPlayer), over the backends below
      variants/            one directory per optional Qt module: sound-multimedia or
                           sound-platform, speech-texttospeech or speech-platform,
                           motion-sensors or motion-silent, camera-multimedia or
                           camera-none (the profiling pattern; each camera variant
                           also has its CameraPreview.qml)
      scan/                assist_game.* (the Qt-free Mode A port and its maker),
                           assist_model.* and scan_model.* (the QML models), CMake
                           for the SnapAndSpell.Scan module
      parent/              the parent area's controller and its QML module (CMake)
      language_manager.*   the interface's language and layout direction (sns_i18n)
      system_colour_scheme.*  whether the system is in dark mode
      system_motion.*      whether the system asks for reduced motion
      frame_profiler.*     the window's frame mark and plots
    translations/        sns_<code>.ts, the eight languages' catalogues
assets/                fonts/ (Fredoka, Andika, and Noto Sans SC, JP and Hebrew subsets: compiled into the program),
                       icon/, and sounds/ (the cues and the music bed, synthesised WAVs)
data/                  dice/ (3x3 to 6x6), dictionaries/en.txt (ENABLE), lexicon/
cmake/                 Platform.cmake (selector), PlatformContract.cmake,
                       CompilerWarnings.cmake, Sanitizers.cmake, Coverage.cmake,
                       Tracy.cmake, FindQt6.cmake, Vcpkg.cmake, Translations.cmake,
                       Packaging.cmake, PackagePreflight.cmake, Notices.cmake,
                       GitProvenance.cmake
tests/                 the repository's own checks: system/  checks/  platform/  profiling/
                       privacy/  parent/  i18n/  notices/  package/  requirements/
                       toolchain/  analysis/  design/
                       (the code's tests are beside it: libs/core/tests/unit, libs/core/bench,
                       libs/scan/tests, apps/app/tests/unit (parent_ui/ has the demo data),
                       apps/app/tests/fonts, apps/app/ui-tests)
tools/checks/          check_platform_isolation.ps1
tools/scan/            render_corpus.cpp: sns_scan_render, writes the synthetic corpus
                       bench.cpp: sns_scan_bench, measures the reader; photos.py runs it
                       on photographs; make_faces.py makes the letter outlines
tools/data/            check_wordlists.ps1, check_phonics.ps1 and its self-test,
                       make_dice.ps1
tools/design/          make_sounds.py: writes assets/sounds/*.wav, checked by data.sounds;
                       also the fonts (Fredoka, the Noto subsets) and the home picture
tools/release/, package/  the release scripts (signing, SBOM, smoke tests) and the
                       package check
tools/coverage/, design/, policy/, repo/, hooks/
                       coverage runs, the fonts and the home picture, the commit and PR text
                       rule, repository rulesets, git hooks

```

## How the pieces depend on each other

```text
 sns-cli      SnapAndSpell (window)      sns_unit_tests
      \                |                     /
       +---------------+---------------------+
       |                                     |
       v                                     v
   sns::lib  <---- sns::scan  <----    sns::platform
   board, dictionary, scoring,    finds a board in a      one implementation of each
   solver, path, phase data,      frame and reads it      interfaces/ header, chosen
   seeding, grapheme binder,      (no dependency)         by CMake
   shake, game rules,
   game session
```

- **`sns::lib`** (target `sns_lib`, a static library) includes no operating
  system header and no Qt. It links `sns::profiling` PUBLIC, which carries
  Tracy's client in a Debug or profiling build (`SNS_ENABLE_TRACY`, on by default
  for Debug only) and nothing but an empty header otherwise, and the warning,
  sanitizer and coverage settings PRIVATE: in a Release build that is the
  warnings and nothing else. Everything that decides what a board scores lives
  here.
- **`sns::platform`** (target `sns_platform`, a static library) is the only
  target that includes OS headers. Its public interface is the headers in
  `libs/platforms/interfaces/`; its sources are whichever files the selected
  platform's `platform.cmake` names. The library does not use it.
- **`sns::scan`** (target `sns_scan`, a static library) finds a board in a camera
  frame and reads each die's letter. It includes no operating system header and no
  Qt, and **adds no third-party dependency** (`vcpkg.json` is unchanged). It links
  `sns::lib` for `Board` and nothing else; `sns::lib` does not link it, so the
  solver stays free of image code. `sns::platform` links it, because the camera and
  `board_reader` interfaces are written in terms of its frame and reading types.
- **The front ends** link both. `sns-cli` and the window ask the platform layer
  where the executable is (to find a word list beside it) and, in the CLI, to
  put the console in UTF-8; they hand everything else to the library.

How CMake picks the platform and keeps the OS out of the source is in
[Platform isolation](platform-isolation.md).

## The library

All of it is in `namespace sns`.

### Board

`Board::parse` turns text into a rectangular grid of tiles. A tile holds one to
three letters, A to Z, stored upper-case; the Boggle "Qu" face is the
two-letter tile `QU`. Rows are separated by newlines or `/`; within a row, tiles
are separated by whitespace or commas, and a row with no separators is one
letter per tile. A board is at most 16 by 16, and every row has the same number
of tiles. Failures come back as a `BoardError` (`empty`, `ragged`, `bad_tile`,
`too_large`); there is no exception.

### Dictionary

A `Dictionary` is a trie of upper-case words: a node per letter, each with its
outgoing edges kept sorted by letter and looked up by binary search, and a flag
for "a word ends here". Besides `contains` and `has_prefix`, it exposes the trie
itself as a position in it (`root`, `step`, `is_word`), so a search can ask "is this a
word?" and "could this still become one?" one letter at a time without
rebuilding strings.

`insert` refuses an empty word or one with anything but ASCII letters, leaving
the dictionary unchanged. `load` and `load_file` read one word per line,
trimming whitespace and skipping any line `insert` refuses, so an apostrophe or
a hyphen drops the line rather than failing the load. A file that cannot be
opened is `DictionaryError::cannot_open`.

### Scoring

`score_word` has two schemes (`ScoringScheme`):

- `standard_boggle`: 3 or 4 letters score 1, 5 score 2, 6 score 3, 7 score 5,
  8 or more score 11, and anything shorter scores 0.
- `letter_rarity`: the scheme of the original program, kept for continuity. The
  mean over the word's letters of 100 divided by the letter's percentage
  frequency in English, truncated to an `int`.

### Solver

`solve(board, dictionary, options)` returns every dictionary word that can be
traced through neighbouring tiles without using a tile twice. It is a
depth-first walk from every tile that carries a position in the trie alongside
the path:

1. Step the trie by the tile's letters (two for `Qu`). If the dictionary has no
   word with that prefix, give up this branch at once.
2. Mark the tile used and extend the word. If the trie position is a word and the
   word has at least `min_length` letters, record it, unless that word has
   already been recorded: each word appears once, with the first path found.
3. Recurse into the eight neighbours that are on the board and unused, then
   unmark the tile.

The result is sorted by score (highest first), then length (longest first),
then alphabetically, and carries each word's path as a list of `Position`s.
`min_length` counts letters, so a `Qu` tile is two. The score of a word does
not depend on the path.

Pruning by the trie is what keeps the search small; there is no other
optimisation. The search counts its **visits**, the tile steps that stayed
inside the trie, and `sns/solver_work.hpp` tallies them per thread, once per
solve; the performance tests hold budgets on that count
([Testing](testing.md#performance-tests)). The grapheme binder tallies its
comparisons the same way (`sns/binder_work.hpp`), once per bind, and the seeding
reports its verifications and solves in its result. On the corpus of 3x3 to 6x6 boards
the worst solve is about 5,200 visits and 0.9 ms; a 6x6 built to hold 1,788
words is about 9,400 visits and 1.6 ms. Nothing larger than 6x6 has been
measured.

### Profiling

`sns/profiling.hpp` is the one place the code asks to be timed: `zone<"name">()`,
`frame_mark()`, `plot()`, `message()`, `thread_name()` and the run-time-named
`RuntimeScope`, as functions and not macros. There are two files of that name
under `libs/core/variants/`, one with Tracy behind it and one empty, and CMake puts
exactly one on the include path through `sns::profiling` (which `sns::lib`
carries publicly), so no source asks which it got. A Release build has the empty
one: `SNS_ENABLE_TRACY` defaults to on for Debug and off otherwise, and no preset
a package is built from turns it on (`profiling.shipped_presets`).

The application is instrumented as well: `apps/app/src/frame_profiler.cpp` sends the
window's frame mark (`UI`), the plots `ui.frame_ms`, `ui.first_frame_ms`,
`render.frame_ms` and `ui.sync_ms`, names the render thread, and keeps the
rolling report the `--smoke` mode prints; `apps/app/src/scene/profiler.cpp` is the
`Profiler` QML singleton the screens open their zones with, over
`sns::profiling::RuntimeScope` (a transient zone, so a name from QML carries its
own location: function and file `QML`, line 0). Both are described in
[Profiling](profiling.md), with the zones and the smoke mode.

### Path

`validate_path(board, path)` checks a path a finger or the solver traced against
a board: every position on the board, no tile used twice, each tile touching the
one before it (diagonals included, edges not wrapping). On success it is the word
the tiles spell, upper-case, a two-letter tile such as `Qu` adding both letters;
otherwise a `PathError` (`empty`, `off_board`, `repeated_tile`, `not_adjacent`)
for the first fault. `are_neighbours` is the one-step question, for a touch
handler that asks it a tile at a time.

### Dice

`DiceSet` is a set of dice, each with faces of one to three letters (the Boggle
`Qu` face is the tile `QU`), read from a text file, one die a line (`parse`,
`load`, `load_file`). `roll_with_placements(dice, seed)` shakes them onto a square
board: the dice are put in a random order, a die to a tile, and each shows one
face. It returns a `RolledBoard`: the `Board` and, for each tile row-major, a
`Placement` with the index of the die on it and the index of its face that is
up, so `dice.die(p.die)[p.face]` is the tile's letters. A scene that draws the
dice, and tumbles them to show their other faces, takes the faces from
`dice.die(p.die)` and the face that is up from `p.face`; the game reads only the
board. `roll(dice, seed)` is the same roll returning the board alone, for a
caller that does not draw dice. A board from `deal_standard_board` is the roll of the
seed it reports (`DealtBoard::seed`), so `roll_with_placements(dice, dealt.seed)` gives
the dice of a dealt board. The application drew them in the pixel scene of
free play, which was removed on 2026-12-12; no screen now draws the faces of
a die, and the Lagoon screens draw each tile's letter. Both are pure functions of the set and the seed,
with the library's own `Draw` (`std::mt19937` taken modulo, and a shuffle that is
not `std::shuffle`), so a seed is the same board and the same placements on every
compiler, and a seed that gave a board before the placements were returned gives
it still. The set must hold a square number of dice, so the 3x3 is its own set
and not a window on the 4x4.

The library holds no set. The project's are `data/dice/<n>x<n>.txt` for 3x3 to
6x6, made by `tools/data/make_dice.ps1` from a fixed Scrabble-style English
tile-frequency table: six different letters to a die dealt in proportion to the
table, one to three vowels and at most one of J K Q V X Z on each, 30% to 40%
vowel faces and at most 8% S faces in a set, a Q shown as `QU`, a seed to each
size, and the table, method and seed in the header
([Data](https://github.com/iainchesworthlabs/snapandspell/blob/develop/data/README.md)).
The dictionary is not an input. `data.dice` holds the files to what the tool
makes. The faces of a printed set are not used: in the scanner mode the board is
read from the table.

`DiceSets` (`dice_sets.hpp`) is the four of them together, one `DiceSet` for each
side from 3 to 6, which is what the game session takes for the standard board.
`DiceSets::make(sets)` checks that there is one for each side and none twice
(`DiceError::wrong_count`, or `not_square` for a set that makes no board);
`DiceSets::load_directory(dir)` reads `3x3.txt` to `6x6.txt` of a directory such as
`data/dice`; `find(side)` answers the set, or null for a side the standard board is
not played at.

### Phase data

A phonics phase is data: which graphemes it teaches and which words it offers,
each word split into graphemes. The library holds no phase of its own and knows
no letter, sound or word of one; the files are written and reviewed by a person
qualified to do it, and **none exists in the repository** (the tests carry a
dozen words of test data of their own). `phase_data.hpp` reads and checks them.

Two kinds of file, in `data/phonics/`, one line each, `#` lines being the header
or a comment:

```text
# phase: A
# reviewed-by: <name>   reviewed-on: <date>   source: <where it came from>

phase-<x>.graphemes.txt     ai  /sound/  clip:ai
phase-<x>.words.txt         pain  p ai n
                            <word>  tricky
```

- A grapheme is lowercase letters, its sound is written between slashes (any
  bytes, so a phonetic alphabet passes through), its clip id is `clip:<id>`.
  Two graphemes may share a clip.
- A word is three or more lowercase letters (nothing shorter can be counted)
  followed by its graphemes, or by `tricky` and nothing else: a word that does
  not decode, spoken whole and never sounded out. The graphemes, joined, spell
  the word.
- **A split digraph** is written as its two halves around the letters between,
  `cake  c a_ k _e`, and is the grapheme `a_e` in the graphemes file. The halves
  are one grapheme: `WordGrapheme` carries where each half sits in the word
  (`first` and `second`). It is not found while tracing (below).
- **A grapheme that makes more than one sound** is listed once for each sound,
  and a word line says which, counting from 1 in the order of that grapheme's
  lines: `snow  s n ow:2`, `a_:2` for a split digraph. A grapheme with several
  sounds has to be told which; with one, the number is optional. A later phase
  may add a sound to a grapheme, and an earlier phase's words cannot use it.
- Both files are sorted in byte order, and hold no word twice, and no grapheme
  with the same sound twice.
- A header is `key: value` pairs, several to a line. A file with no
  `reviewed-by`, `reviewed-on` (a date, `YYYY-MM-DD`) and `source` is **test
  data**: `PhaseHeader::reviewed()` and `PhaseSet::reviewed()` say so, and a
  release build refuses it
  ([Testing](testing.md#phonics-data-the-checker-and-the-review-gate)). A value
  still in `<angle brackets>` has not been given. Test data need not say where
  it came from; a file that claims a review has to.

`parse_words` and `parse_graphemes` read one file and report every problem, with
its line, not the first. `PhaseSet::build` (or `load_directory`, which reads
`phase-<x>.*.txt` from a directory) holds the files together to the checks of
the design: each word is in the English dictionary, each grapheme is in the
word's phase or an earlier one and a grapheme with several sounds there is told
which, nothing is listed twice across phases. (That the graphemes spell the word
is held at parsing, where the line is.) Phases are **cumulative** and ordered by name: a `PhaseIndex` holds the
words and graphemes of its phase and every earlier one, with a `Dictionary` of
the words, which is what a board is solved against, and the phase's `alphabet()`.
`tools/data/check_phonics.ps1` applies the same checks outside the build.

### Seeding

`seed_board(index, options, recent, seed)` makes the board of Mode B. It is a
pure function of the phase data, the options, the recent targets and a seed:

1. **Choose** two or three target words of the index. Words with a grapheme that
   makes a focus sound come first, and within each of those and the rest, words
   that are not among the recent targets come first. A third target is taken
   only from the focus words while the targets are all focus words.
2. **Plant** each as a path of touching tiles, a tile shared where the letter
   agrees, leaving room for the dead jewels.
3. **Fill** the other tiles: `dead_cells` of them with the dead letter, the rest
   from the filler (the phase's alphabet by default).
4. **Verify** with `sns::solve` against the phase's dictionary. Three to five
   words is kept. Otherwise another board is made, up to `max_tries` (20)
   verifications in all, and the nearest is returned with `fallback` set.

Two options make fuller boards (measured in
[Testing](testing.md#fuller-boards-a-guided-fill-and-short-targets)):
`max_target_letters` limits the targets to short words, and `guided_fill` gives
each tile left a letter the solver says keeps the count in range, making a tile
dead only if no letter fits, with the planted words kept apart where there is
room. Both are off by default, and `phonics_board_options(index, size)` is the
two together with every letter but one as filler, which is the phonics board as
decided: the phase's letters first, others only where a letter of the phase
would make too many words, and no dead jewel on a board that lands.

Dead jewels are a letter no word of the phase uses, chosen by the caller and
checked (`bad_dead_letter`); the library's `Board` stays A-Z and the application
draws that letter as a jewel. Draws are `std::mt19937` taken modulo and shuffles
are the library's own, never `std::uniform_int_distribution` or `std::shuffle`,
so a seed is the same board on every compiler. `RecentTargets` is the ring
buffer of the last ten boards' targets, which the caller keeps. What was
measured of its share and cost is in
[Testing](testing.md#seeding-what-was-measured).

### Goal-word boards

`make_goal_board(sources, size, level, seed, recent)` (`sns/goal_board.hpp`)
makes the board of [goal-word Solo Play](design/game.md#goal-word-boards), 3x3 to
6x6. `sources` is the dictionary, the `Lexicon` and the `DiceSets`. It is a pure
function of those, the size, the level, the recent targets and the seed.

`Level` (`sns/level.hpp`) is the policy: `may_be_target` says which words of the
lexicon a level allows on a board of a size (`target_length`: from 5x5 Starter adds
four-letter words and Explorer six-letter ones), and `target_count` how many a board
of each size aims for.
The `Lexicon` also reads the block list (`blocked.txt`, `is_blocked`) and the words
Starter never asks for (`starter-excluded.txt`); a directory without them does not
load.

For Starter and Explorer:

1. **Plant** target words as paths of touching tiles with the planter the phonics
   seeding uses (`src/planter.hpp`), sharing a tile where letters agree; a "qu"
   takes the Qu tile, and no target is inside another. The words are put in a
   random order once, those not among the recent targets first, and offered (up to
   120 of them) to eight plantings, which differ in where the words lie. The one
   with the most targets, then the fewest words that are on no children's list, is
   kept.
2. **Fill** the tiles left, one at a time: every letter on the dice but J, Q, X
   and Z is tried with a solve, and one of those that adds the fewest unlisted
   words, or one more, is taken, weighted by how many faces of the dice show it.
3. **Solve** the board once for its word list and the path of each target.

No board of these two levels holds a blocked word. A candidate with one inside it,
forwards or backwards, is dropped; a planting or a filler letter that spells one
loses to any that does not; and a board that still has one is made again from
`next_deal_seed`, up to twenty times, after which the answer is
`GoalError::no_clean_board`.

For Open the board is `deal_standard_board`'s for the seed, or for the first seed after
it whose board holds no blocked word, with no targets. Nothing in a roll of the dice
avoids such a word, and about seven 6x6 rolls in eight hold one, so it tries up to 250.

`goal_board_on(sources, board, level)` makes a goal board of a board that is
already there, a real one a grown-up confirmed: nothing is planted, and the targets
are chosen from the words it holds
([the rule](design/game.md#goal-words-on-a-real-board)). The application plays it
through `GoalModel::playBoard`, on `LagoonRealBoardScreen.qml`, which is made of
Solo Play's own playing screen, summary and earlier-boards sheet.

`classify_goal_path` answers a trace (target, bonus, already found, not a word; a
blocked word is not a word at Starter and Explorer),
`is_goal_cleared` whether every target is found (every word, on a board with no
targets), and `goal_clue` / `next_goal_clue` give a clue as data: the slot, the
category if the word has one, the length and the start tile. The sentence is the
application's to word and translate. The next clue is chosen in the start tile's
order. What was measured of the share and cost is in
[Testing](testing.md#goal-word-boards-what-was-measured).

`GoalBoardMaker` makes the same board a step at a time, a step being about one
solve, so that making it can be shared out or given up.

A goal board is not a roll of dice. `place_dice(dice, board, seed)`
(`sns/dice.hpp`) finds a die for every tile that has the tile's letters, each die
once (a matching), so a scene can tumble real dice onto the board; when there is
none it says so, and the board is drawn as letters.

### Goal-word play

`GoalSession` (`sns/goal_session.hpp`) is one goal board being played: which
targets are found, the bonus words, a jewel a target and a star a bonus, the help
and the cleared condition. It is apart from `GameSession`, which played free play
(the library keeps it; the program no longer plays it). It also counts the bonus words found
since the last target and says when the help should come to the child (`nudge_due`) and when
the last slot is filled for her (`rescue_due`, `rescue`); `GoalModel` decides, from the
parent's help setting, whether to act on either
([never stuck](design/game.md#goal-word-boards)).

`GoalStore` (`sns/goal_store.hpp`) keeps the level and what has been found in
`goals.sns`, beside the store ([format](design/parent-area.md#goal-word-progress)).
`PlayStore` (`sns/play_store.hpp`) keeps the boards in play in `playing.sns`
([format](design/parent-area.md#the-board-in-play)); `board_in_play` and `resume_board` turn a
`GoalSession` into what it keeps and back.

In the application, `apps/app/src/goal/` has what a screen binds to: `GoalModel`
(a QML element) with `GoalSlotModel` for the slot row. The program loads the
lists from `lexicon/`, opens `goals.sns` and `playing.sns` and installs them (`GoalContext`) before
the engine loads; without the lists `GoalModel.available` is false and the rest
of the program is unchanged. A board is made off the interface's thread:
`apps/app/src/variants/board-maker-thread` where the Qt kit has threads,
`board-maker-sliced` (about 8 ms of work between frames) where it has none, the
choice being CMake's. The parent area reads the level, the families and the
week's figures through `ParentController`.

The screens are Solo Play in Lagoon, `apps/app/qml/solo/Lagoon*.qml`:
`LagoonSoloScreen` shows the box, the playing screen or the summary by the model's
state, with one motion layer above them for what flies. When the model is not
available (the word lists failed to load, a broken install, since they are bundled),
`LagoonNoListsScreen` is shown in its place, and in place of the real board. `LagoonEntrance` and
`LagoonPage` are the screen transitions, for any Lagoon screen to use.
`GoalModel.earlierBoards` lists the boards of this run for the earlier-boards
sheet; it is not saved.

### Grapheme blocks

`GraphemeBinder` binds a traced path into blocks as the finger moves: the
letters of the tiles are matched greedily, longest first, against the
multi-letter graphemes of the phase, and each run of whole tiles that spells one
is a block. A tile that starts no grapheme is a block of its own, and a grapheme
cannot start or end inside a tile. The brief's example: R, A, I, N is `R [AI] N`.
A split digraph is not found in flight (it cannot be known until its last
letter); the design draws it from the word's authored split, which the data
holds as the two halves and where each sits (`WordGrapheme::first` and
`second`), and the binder leaves such a grapheme out.

### Shake detection

`detect_shakes(samples, options)` is a pure function over `(t, ax, ay, az)`
accelerometer samples. Gravity is followed by a low-pass filter and taken away;
a jolt is the remainder going over a threshold (1.2 g), jolts must alternate
direction and come within 0.4 s of each other, and four make a shake. The result
is each shake's start, end, jolt count and peak, and whether the trace ended while
it may still be going, which is what a live caller asks of a short window of the
latest samples. A knock, turning the device over, tilting it slowly, walking and a
gentle wave are not shakes. The numbers are starting values, tuned on synthetic
traces and not on a device. Reading the sensor is an operating-system service and
belongs behind an interface in `libs/platforms`, which is not written.

### Game rules

`game_rules.hpp` is what the touch handler and the tray call to ask a board in
play four questions. It draws nothing, plays nothing and keeps nothing between
boards; the application keeps the answers.

The questions are put to a **word set**, `WordSets{dictionary, active}`, because
the first release has two board modes and the rules do not know which they are
on (decided by the author, 2026-10-16; see [MVP library](design/mvp-library.md)).
On the **standard board**, a roll of dice, `active` is the full dictionary
itself (`WordSets::standard`): the dictionary is ENABLE and **the standard board
has no block list**, so any ENABLE word can be shown to the child and said aloud
(the accepted risk of the MVP, [MVP library](design/mvp-library.md#accepted-risk-the-full-dictionary-and-what-a-child-is-shown),
pinned by a test in `libs/core/tests/unit/game_rules_test.cpp`; D7 in the
[roadmap](roadmap.md#4-decisions-that-gate-the-plan)). "No unsuitable word is
ever shown or read" was therefore true of the phonics board only; since 2026-12-12 a block list applies to the standard board too (`SessionData::counted`). On the
**phonics board**, the parent's switch,
`active` is the words of the active `PhaseIndex` (`WordSets::phonics`). Both are
held by reference and must outlive the `WordSets`.

**What a traced path is.** `classify_path(board, path, words)` checks the path
with `validate_path` and answers one of three states, never "wrong":

| `WordState` | When | `word` | The application |
| --- | --- | --- | --- |
| `viable` | the word has three letters or more and `active` has it | the word, upper-case | a jewel, stars, the sound-it-out sequence |
| `real_not_todays` | three letters or more, in `dictionary` and not in `active` | empty | the neutral cue: no star, no word shown or read |
| `not_a_word` | anything else: a word of two letters or fewer, a string that is no word, a path `validate_path` refuses | empty | the path fades |

On the standard board `active` and `dictionary` are one, so the middle state
cannot arise. A refused path is `not_a_word` with the `PathError` in `fault`.
The word is withheld from the two states that are not viable on purpose: the
design never shows or reads a word that is not one of today's, and the library
does not hand the application one to show. `viable_words(board, words)` is the
solve of the board against `active` at the minimum length, the list the other
two rules read; a path is viable exactly when its word is in it.

**Tier and stars** come from the letter count and are never stored:
`tier_for_letters(n)` (a `Qu` tile counts two, so the word's `size()` is the
count) and `reward_for(tier)`:

| Letters | `Tier` | Stars | Sticker |
| --- | --- | --- | --- |
| 3 | `spark` | 1 | no |
| 4 | `power` | 2 | yes, the first time the word is found on this device |
| 5 or more | `mega` | 5 | no (its accessory is after the MVP) |

Fewer than three letters have no tier. Whether this is the first time a word
is found on the device is the application's to know; `Reward::sticker` says
only that the tier carries one. The Mega accessory is not modelled.

**The words found on a board** are a `FoundWords`: each once, whatever its
case, in the order found. `insert` returns whether the word was new, which is
when the application awards stars; a word traced again on the same board is
`viable` and `insert` says false.

**The start-tile help.** `start_tile_help(viable, found)` is the start tile of
one viable word not yet found, chosen as a total order so that nothing is
remembered and the same press gives the same answer:

1. the shortest word, counted in letters (QUIT is four);
2. then the word whose first tile is nearest the top-left tile, by
   straight-line distance (row squared plus column squared, an integer), the
   upper tile winning a tie and then the left one;
3. then the word that sorts first.

The tile is the first of the path the solver reported, which is the first start
tile in reading order that can trace the word, so the word can be traced from
the tile that lights. Because the answer is the least of the words left in a
fixed order, finding any other word cannot move it: it stays until its word is
found, and then the same call names the next. It is `nullopt` when no viable
word is left.

**Cleared.** `is_cleared(viable, found)` is true when no viable word is left
unfound. A board with no viable word at all is cleared in that literal sense,
and none is meant to be dealt: the board is decided and checked before the
shake, so a child never lands on one (the author, 2026-10-16). A phonics board
always holds its planted targets, so `seed_board` already keeps to that (a case
pins it); the standard board's deal does it with `deal_playable`, below, and
`deal_standard_board`, which is that over `sns::roll`.

**The deal** (`sns/deal.hpp`). `deal_playable(words, make_board, seed, options)` calls
`make_board(seed)`, solves what it made with `viable_words`, and keeps the first
board that holds `options.min_viable` words (default 1); otherwise it asks
`make_board` again with `next_deal_seed`, the first output of `std::mt19937`
seeded with the last, which the standard fixes, so a seed is the same deal on
every compiler. At most `options.max_rolls` boards (default 20) are made. It
answers a `DealtBoard`: the board, the viable list (what `start_tile_help` and
`is_cleared` take, so the application does not solve again), the boards made and
the seed of the one kept. Nothing is thrown: a zero `min_viable` or `max_rolls`,
or no maker, is `DealError::bad_options`; a maker that fails ends the deal as
`bad_board`; `max_rolls` boards with none holding enough words is `no_board`.

`deal_standard_board(dice, words, seed, options)` is that over `sns::roll`, with
a `DiceError` read as `bad_board`. It is needed because `sns::roll` does not
look at what it rolled: measured 2026-10-16 with the project's dice and the full
dictionary, 3,830 of 100,000 3x3 rolls (3.8%) and 30 of 20,000 4x4 rolls
(0.15%) hold no word of three letters or more, and none of 5,000 5x5 or 2,000
6x6 rolls do. The default twenty boards is there for a word list far thinner
than the dictionary: twenty empty 3x3 rolls in a row are about one in 10^28.

What is the library's reading of the design, and what the design left open, is
on [Testing](testing.md#game-rules-what-is-pinned).

### Game session

`game_session.hpp` is the state machine of Solo Play (Mode B) that the screens
bind to. One class, `sns::GameSession`, deals a board, takes a traced path and
answers it, keeps the finds and says when the board is cleared. It plays either
**board mode** (`SessionOptions::mode`, which is `sns::BoardMode` and the parent's
switch, `Settings::board`): the **standard board**, the default (decided 2026-10-16),
a roll of the project's dice at 3x3 to 6x6 against the full dictionary; and the
**phonics board**, the seeded 3x3 and 4x4 of a phase against that phase's words.
The states, the trace, the stars, the help, the record and the snapshot are the same
for both; the deal and the words that count are what differ. It holds no Qt, plays
no sound, draws nothing and **reads no clock**: what varies is handed in, which is
the seed of the deal (`SessionOptions::seed`), the moment of a find (`Stamp`, an
`int64` the caller gives to `trace` and gets back, never read or ordered) and the
pace of the presentation, which is the screens' (they tell it when the shake and the
drop are over, and when the end-of-board summary has been dismissed). The same options and the same events do the same
on every compiler. It persists nothing: it hands the store plain values (below) and
takes one back. It is single-threaded and holds the dictionary, the dice and the
phase data by reference, which must outlive it.

What it is played against is a `SessionData`: the dictionary always, the `DiceSets`
for the standard board and the `PhaseIndex` for the phonics board. The mode needs its
own and ignores the other, so an app that holds both hands both over and lets the
parent's switch choose.

```cpp
const sns::SessionData data{.dictionary = english, .dice = &dice, .phase = &phase};
auto session = sns::GameSession::create(data, {.mode = settings.board,
                                               .size = sns::BoardSize::three,
                                               .seed = random_seed});
session->shake();                         // box -> shaking: the board is dealt here
session->still(); session->landed();      // shaking -> dropping -> playing
auto outcome = session->trace(path, today);  // found / a real word, not counted / not a word
auto tile = session->request_help();      // the start tile, never the word
```

`create` refuses a mode whose data is missing (`bad_dice`, `bad_phase`) and options the
mode cannot play (`bad_options`: no rolls on the standard board; an empty range or
no seedings on the phonics board; a size the mode is not played at, which is 5x5 and
6x6 on the phonics board). The phonics board's `min_viable`, `max_viable`,
`max_seedings` and `focus_sounds` are not read by the standard board, and the
standard board's `max_rolls` is not read by the phonics board.

**The states** are those of [Game](design/game.md#the-flow), in its ids
(`to_string(SessionState)` gives `"solo.box"` and so on). `solo.word-found` is
not one: it is the few moments of presentation after a find, when the session is
already `playing` (or `cleared` after the last word), so the session accepts a
trace through it. Every event returns whether it applied, and one that does not
leaves everything as it was, so a screen may send it late or twice.

| Event | From | To |
| --- | --- | --- |
| `choose_size(BoardSize)` | `box` | `box` (3x3 to 6x6 on the standard board, 3x3 and 4x4 on the phonics board; only here) |
| `shake()` | `box` | `shaking` (deals the board; an error leaves the box) |
| `still()` | `shaking` | `dropping` (how long it shook is the screens') |
| `landed()` | `dropping` | `playing` |
| `trace(path, stamp)` | `playing` | `playing`, or `cleared` after the last viable word |
| `request_help()` | `playing` | `playing` |
| `rest()` | `cleared` | `resting` (the screens call it when the end-of-board summary is dismissed; there is no timer) |
| `again()` | `resting` | `box` |
| `back()` | `shaking`, `dropping`, `playing` | `box` (the lid goes back on) |

From `cleared` and `resting` the screens leave Solo Play without the session
(`Back` there is `home`, not the box), so `back()` is refused.

There is **no resting screen**. The session's `resting` is the state a dismissed
summary passes through and the one a cleared game is saved and brought back in
(below). The program no longer plays this session (free play was removed on
2026-12-12); Solo Play and the real board use `GoalSession`.

**What a trace is.** `trace` answers with a `TraceOutcome`:

| `TraceKind` | When | `find` | Stars |
| --- | --- | --- | --- |
| `found` | a word that counts, on the board, not found yet | the `Find` just recorded | those of its tier (`stars()`; `sticker()` if the tier carries one) |
| `found_again` | the same, already in the tray | the earlier `Find` | none |
| `real_not_todays` | a real word that does not count, **of any length**: on the phonics board one that is not in the phase's index, on the standard board a word of fewer than three letters | none | none |
| `not_a_word` | anything else, including a path that is not a path | none | none |
| `ignored` | not in `playing`, or a path of fewer than two tiles | none | none |

The classification is `classify_path` of [Game rules](#game-rules) against the
mode's word set (`WordSets::standard` or `WordSets::phonics`), with two readings of
the session's own:

- **A real word is never `not_a_word`.** The rules call a word of two letters
  `not_a_word`, because it cannot count and has no tier. The session reads the
  spelling again and answers a real two-letter word (`at`, `in`) as
  `real_not_todays`: the soft tick, no word. A child who is told a real word is
  not one has been taught something false, and the answer names nothing either
  way. On the standard board these two-letter words are all that kind is: every
  real word of three letters or more counts there.
- **A path of one tile, or none, is `ignored`**, not a word attempt. A touch on
  a tile is to hear its letter ([Game](design/game.md#tracing-and-tapping)), and
  a trace cancelled by lifting outside the board is no attempt; the dashboard
  design drops "emerging" for the same reason. The cue for a touch is its
  letter's sound, which is the screens'.

`Find` is `{word, assisted, when}`, with `tier()` and `reward()` derived from the
letter count and never stored. `word` is upper-case and is a word that counts, because
a word is named only when it does: `real_not_todays` and `not_a_word` carry none, and
nothing else the session hands out (the record, the snapshot, the tray, the help)
holds a word that does not count.

**What counts on the standard board is every word of the dictionary of three letters
or more, and the session names each one.** The author decided the full dictionary, as
it is (ENABLE), with no block list in the MVP ([MVP library](design/mvp-library.md#accepted-risk-the-full-dictionary-and-what-a-child-is-shown)):
a word a child traces is a find, and is shown and said, if the dictionary has it, and
the dictionary has entries no child should meet. No block list exists, none is added
here, and so the session withholds nothing. That is the accepted risk of the MVP and
the gate to wider use (roadmap G2); a list of words to withhold would belong in
the word set (`WordSets`), not in the session. The answers the session gives to a
real word are otherwise the same on both boards.

**The help.** `request_help()` is the start-tile help of the rules: the tile of
the shortest viable word not yet found, nearest the top left, the same one until
that word is found. It returns a position, not the word (the child does the
finding). The tile stays lit (`lit_tile()`) until its word is found, and a word
found while its tile is lit is an **assisted** find (`Find::assisted`), which is
what the dashboard counts as not unassisted. `SessionOptions::help` is the
parent's switch; off, it returns nothing. The parent's own setting, `Settings::help`,
is a `HelpLevel` of three steps (off; the start tile; the start tile then its first
two letters; the default is the last) and the second step is the screens': the
session lights the tile and gives `lit_path()` (the screens use its first two tiles)
and `words_with_start()` (a count, never a word), and `dismiss_help()` puts a lit
start away when the child has made a word from it. That three-step setting is
recorded from the build and awaits the author's confirmation
([D12](roadmap.md#4-decisions-that-gate-the-plan)).

**Cleared.** The last viable word moves the session to `cleared`. On the phonics
board that is three to five words. On the standard board it is **every word of the
dictionary on the board**, which is about 30 on a 3x3, 105 on a 4x4, 250 on a 5x5 and
470 on a 6x6 for the project's dice (`design/mvp-library.md`), so a board there is
nearly always ended by the child putting the lid back on and almost never by
clearing it. The session does not decide that: the end of a standard board is a
question for the design ([Game](design/game.md)), and a record whose `finds` equal its
words says it was cleared whatever the way it ended.

**The deal.** `shake()` deals the board before anything moves, and a board that holds
no word is never dealt. It is a pure function of the stream of seeds, the size and (on
the phonics board) the recent targets, so nothing of the session changes until the deal is
done: a refusal leaves the session in the box. `last_deal()` reports how it went
(`DealReport`).

- **Standard.** The dice of the size chosen on the box (`DiceSets::find`) are rolled
  with `sns::deal_standard_board` (`sns::roll`, and a solve of the roll against the
  dictionary; rolled again with `next_deal_seed` of the last seed until the board holds
  a word, up to `SessionOptions::max_rolls`, 20). With the project's dice and the full
  dictionary 3.8% of 3x3 rolls and 0.15% of 4x4 rolls hold none, and no 5x5 or 6x6 did
  in 5,000 and 2,000. The board has no dead jewels and no recent targets, and the
  session lands no range of words: it holds as many as it holds. The report
  has `rolls` (boards rolled) and `solves` (one a roll), `seedings` and `tries` are 0,
  and `in_range` is always true. The next board is rolled from the seed after the
  one that made this board.
- **Phonics.** `seed_board` with the options of `phonics_board_options` for the size
  (targets of three letters, the guided fill, no dead jewels on a board that lands), the
  session's range (`min_viable` 3, `max_viable` 5) and the parent's focus sounds.
  Seeding lands three to five words only some of the time (23% of 3x3 seeds and
  92% of 4x4 seeds on the 249-word proxy of
  [Testing](testing.md#seeding-what-was-measured)), so the session **seeds again,
  with the next seed of its stream, up to `max_seedings` (5) times** and keeps the
  board nearest the range, which is the first that lands. The seeding plants its targets,
  so it deals a word or `no_board`. The report has `seedings`, `tries`, `solves` and
  `in_range`. The targets of recent boards are remembered within a session
  (`RecentTargets`) so the next board is not made of the same words.

Both streams are `std::mt19937`'s first output (`next_deal_seed`), so a seed is one run of
boards on every compiler.

**What the store keeps.** Two plain values, strings, numbers and flags only, so
any file format will do:

- `record()` is a `BoardRecord`: the **mode**, the phase (empty on the standard
  board), the size, the tiles as `Board::parse` reads them (`"P A T/B I N/B B B"`;
  on the phonics board the dead letter is the first of A-Z that no word of the phase
  uses; a tile of a die may be two or three letters, `"QU"`), the words that
  counted on the board and the finds with their `when` and `assisted`. On the
  phonics board the words are **every word of the phase on the board** (`viable`,
  upper-case, alphabetical). On the standard board they are **not listed**: a board
  holds tens to hundreds, the store keeps none of them, so `viable` is empty and
  `viable_total` says how many (`viable_count()` gives the count either way, and
  `cleared()` compares the finds with it). It is what the history and the dashboard
  are made from ([Dashboard](design/dashboard.md#the-store)): "met" and "found" are
  counted from `viable` and `finds`. It is there from the moment the dice land, and
  stays after `back()` or `again()` until the next shake, so the store saves it when
  a board ends however it ends. Nothing but a board that reached `playing` has one.
- `snapshot()` is a `SessionSnapshot`: the state, the mode, the size, the seed the
  next board is dealt from, the board in play (a `BoardRecord`) and the word whose
  start tile is lit. `GameSession::restore(snapshot, data, options)` brings the
  session back, playing `options.mode`. Only `box`, `playing` and `resting` are
  saved: `shaking` and `dropping` save as the box (the board was never seen, and
  the seed has moved on), `cleared` as `resting`. A restore **solves the board
  again** against the mode's word set, so it refuses a snapshot of the other board
  mode (`wrong_mode`: the parent switched since), a phonics snapshot of another phase
  (`wrong_phase`), a board that no longer holds the words recorded (`board_changed`:
  the words themselves on the phonics board, their number on the standard) and one
  that is not a snapshot of a session (`bad_snapshot`: a find that is not on the
  board, a word twice, a state that does not fit its board, a record and a snapshot
  of two modes, a standard record that lists words or says none, a size the mode is
  not played at). A game in the box has no board to say which mode it was in, and
  restore plays the mode it is given. It does not keep the recent targets, so the
  board after a restored one may be made of words the original would have avoided.

**Not the session's.** Which words are stickered on the device and the best
stars for a size are the store's to know (the session has the board's `stars()`
and the tier's `sticker()`, and nothing across boards). History is the store's
list of records. The grapheme blocks of a path are `GraphemeBinder`'s, called
by the screens, and the standard board has none to bind. Time, sound and animation
are theirs. What the session does not do for the standard board is the same as
for the phonics board: the store keeps a standard game in progress, which the
library does and no screen now plays (below).

### The store

`Store` is what the application keeps between runs (docs/design/dashboard.md,
"The store"): a small versioned text file in one place and nothing else. It holds
each find (word, board size, phase, **day**, whether the start tile was shown, which
board), the last twenty boards, the stars, the best of each size, the words found at
least once (the vault), a tally for each of the last 35 days, the settings, and the
game in progress; no duration, time of day, identity, location, image or sound. Every
list has a bound and the file never exceeds 128 KiB. The first line is the version
and the last a checksum; an older file is migrated a step at a time (`MigrationStep`)
and kept beside the new one, a damaged file is moved aside whole and never
overwritten, and a newer file is left alone and not saved over. A save is written
whole and renamed into place. The game session hands it plain values
(`BoardSnapshot`, `SavedSession`), and a find's moment is a `Day` from
`sns/calendar.hpp` (days since 1970-01-01, the device's calendar, with the week by
the locale's first day). Where the file goes: the program asks Qt for its per-user application-data
directory (`QStandardPaths::AppLocalDataLocation`, which follows the app's
organisation name on every platform) and keeps `sns::default_store_path` of it,
falling back to `sns::platform::user_data_directory()` only if Qt gives none, to a
store that is never written if there is no place at all, and to the file
`--store <file>` names when the person gives one (`open_store` in
`apps/app/src/main.cpp`).
`session_store.hpp` is the copy between the game session's `BoardRecord` and
`SessionSnapshot` and the store's values, and does what the session's `restore()` needs on
the way back (upper-case words in alphabetical order, the session's own tile text).
See [The parent area as built](design/parent-area.md#the-store).

### The parent gate

`Gate` (`sns/parent_gate.hpp`) is the rule of the parental gate as logic: two touches,
one in each of two circles a diagonal apart, held two seconds; any other touch, a lift
or a slide out starts the hold over. It has no clock of its own: it is told the time
with each touch. An accessibility action opens it with no hold.

**The screen asks for one press-and-hold**, not two fingers (decided 2026-10-21,
[D9](roadmap.md#4-decisions-that-gate-the-plan)). `GateScreen.qml` is one large
button which, while it is pressed (or Space or Enter is held), puts the gate's two
touches down in its two spots, so a parent needs one finger and the library's rule
is as it was. It keeps a child out of the settings, the dashboard and the scanner
by accident. It is a brake against accidents and not security: a determined child
passes it with one finger ([Parent area](design/parent-area.md#the-gate)).

### The dashboard

`build_dashboard(store data, phase index, today, first day of the week)` computes what
a parent sees, as counts: this week (boards cleared, stars, new words, the longest
word), a row for each sound of the phase (boards it was met on, boards it was found
on, distinct words found, found without the start tile, often found), the vault and
the best. It words nothing: the screens do, from one file. With no phase data there are
no sounds.

### The scanner

`sns::scan` (`libs/scan`) reads a real board for Mode A: `read_board(frame, options)`
finds the board in a camera frame (a grid fitted to the die-shaped blobs, or the
outline of a lattice of them), draws it square, cuts each letter out of its die and
reads it at any turn by template matching against the project's own stroke font and
three typefaces, answering a
`BoardReading`: letters, a confidence and runners-up for each tile, and which tiles
the reader doubts. Or a `ReadError`, of which there are five: `invalid_frame`,
`board_not_found`, `size_not_found`, `no_letters` and `invalid_options`. A frame whose
sizes could wrap an index (`Frame::valid()` caps a side at 65536 and checks the buffer
by division) and options out of range are refused before anything is read. A reading
is not a `Board`: `BoardDraft::try_from_reading` (an `std::expected`; `from_reading` is
kept as a safe shim for older callers) makes the draft the check screen binds to, and
the one way to a `Board` is `BoardDraft::confirm()`, so the solver sees only a board a
person has looked at. It is a pure function of the frame, writes nothing, and its
accuracy is held, on drawn pictures only, to bounds derived from tuning counts and
held against a split nothing steers on, and to the floors of a benchmark that draws
dice in real typefaces. In the window the read runs on a worker thread
named `scan` (`ScanModel` owns a `QThreadPool` of one). [Scanner design](design/scanner.md)
is the page for all of it, including what is **not** known: no photograph of real dice
has ever been read, and the real-dice accuracy is not demonstrated.

### Errors

An expected failure (a board that cannot be read, a word list that cannot be
opened) is a `std::expected<T, E>` value with a small enum for `E` and a
`to_string` for it. The library does not throw for them.

### The version header

`libs/core/include/sns/version.hpp.in` is configured by CMake into a generated
header that holds `sns::project_version` and `sns::target_platform` as
`constexpr` values. That is how the version and the name of the platform reach
the code without a macro, and why `sns-cli --version` can print them.

## The platform layer

An OS service the program needs is declared in a header under
`libs/platforms/interfaces/sns/platform/`, and defined once per platform:

| Interface | What it does | Windows | Linux | macOS |
| --- | --- | --- | --- | --- |
| `paths.hpp`: `executable_path()` | The absolute path of the running program, so data beside it can be found | `GetModuleFileNameW` | `/proc/self/exe` | `_NSGetExecutablePath` |
| `paths.hpp`: `user_data_directory()` | The per-user, per-device directory a program keeps its own data in. The window asks Qt for its application-data directory first and uses this only if Qt gives none ([The store](#the-store)) | `%LOCALAPPDATA%` | `$XDG_DATA_HOME`, else `~/.local/share` | `~/Library/Application Support` |
| `console.hpp`: `use_utf8_console()` | Make the console read and write UTF-8 | `SetConsoleCP`, `SetConsoleOutputCP` | nothing to do (`posix/`) | nothing to do (`posix/`) |
| `camera.hpp`: `enumerate_devices`, `start`, `stop`, `try_pop_latest_frame`, ... | Capture frames for Mode A, for a native backend | no camera backend yet (`detail/`): `unavailable` | the same | the same |
| `board_reader.hpp`: `read(frame, options)` | Read a board from a frame | the portable reader (`detail/`) | the same | the same |
| `haptics.hpp`: `can_vibrate()`, `vibrate(pattern)` | Whether the device can vibrate, and a pattern of taps of the hand (`ios/haptics_ios.mm`, `android/haptics_android.cpp`, `web/haptics_web.cpp`) | answers `false` (`detail/haptics_none.cpp`) | the same | the same |
| `audio_output.hpp`: `play_wav(name, wav, volume)` | A short sound where Qt has no Multimedia: the browser's own, Web Audio (`web/audio_output_web.cpp`) | answers no output (`detail/audio_output_none.cpp`) | the same | the same |
| `speech_output.hpp`: `speak(text, language, volume)`, `speaking()`, `speech_voice_name(language)` | A voice where Qt has no TextToSpeech: the browser's speech synthesis, a local voice only (`web/speech_output_web.cpp`) | answers no voice (`detail/speech_output_none.cpp`) | the same | the same |
| `fatal_error.hpp`: `show_fatal_error(...)` | Say that the program cannot start | a dialog as well as standard error (`fatal_error_windows.cpp`) | standard error (`detail/`) | standard error (`detail/`) |
| `window_chrome.hpp`: `set_window_chrome(...)` | Paint the native title bar to match the page | `window_chrome_win.cpp` | nothing (`detail/`) | nothing (`detail/`) |

Linux, macOS and iOS share `posix/console_posix.cpp`, named by their
`platform.cmake` files; each platform names the files in `detail/` that it does not
replace. `libs/platforms/ios` is the fragment for the iOS build, signed for the App Store and distributed
through TestFlight (`paths_ios.cpp`, `platform.cmake`, the Info.plist and asset catalogue): it
uses the same `detail/` camera stub and portable board reader as the
desktops, UIKit's haptics (`haptics_ios.mm`), and Mode A's camera is the Qt Multimedia one below. **It has never run on a
device.** An iOS camera (AVFoundation) and a Vision-based reader, which would be
Objective-C++ in that directory, are **not written**
([Scanner design](design/scanner.md#what-is-left-for-a-real-camera-a-mac-and-an-ipad)).
There is no Android fragment: Android is in progress and not built.

**The desktop camera is not behind that interface.** Mode A's live view and its
one capture are the application's `CameraSource` (`apps/app/src/camera`), over Qt
Multimedia where the kit has it and a `camera-none` backend where it does not:
the same optional-module variant pattern as the feedback engines, selected by
CMake with no `#if` in a source. `camera.hpp` stays for a platform whose own
camera API must be used (the iPad's `AVCaptureSession`), and `ScanModel` falls
back to it when no source is supplied. [Scanner design](design/scanner.md#the-qt-multimedia-desktop-backend)
is the page for the lifecycle, the RGB24 conversion and what was verified.

## The Qt Quick window

`apps/app/src` is the Qt Quick application, drawn in the Lagoon design
([Lagoon](design/lagoon/DESIGN.md)). `SNS_BUILD_APP` is `AUTO`: it is built
when a prebuilt Qt 6.12 is found, left out when there is none, and `ON`/`OFF`
force that choice. It plays both modes of
[Application design](design/application.md) and [Game design](design/game.md).
Mode B is `home` and Solo Play, which is goal-word boards: the box, the playing
screen and the end-of-board summary are one screen (`LagoonSoloScreen`), shown by
`GoalModel`'s state. A board that is cleared waits on the summary over the settled
board: **there is no separate resting screen**. The Toybox kit, the free-play
screens, the pixel scene of the shake and the board clock were deleted on
2026-12-12; the program has no free play. Mode A is the scan screen
(`LagoonScanScreen`: the camera, then the check) and then `LagoonRealBoardScreen`:
the family's own board, confirmed by a grown-up and **square** (the check screen
disables *Start playing* until the grown-up picks a size, 3 to 6 each way), played
with goal words through a `GoalModel` of its own. It is reached through the
parental gate and the dashboard, not from `home` directly (below). Beside them are
the ungated *My jewels* screen (`LagoonJewelsScreen`; [D10](roadmap.md#4-decisions-that-gate-the-plan))
and the parent area. No game rule is in the QML, and the screens are 2D, in Qt Quick
alone, so the application is GPL-3.0-or-later like everything else.

The parent's **board clock** (D8: off by default, a count-up or a count-down of 1 to
30 minutes) is no longer shown or acted on: only free play used it. The parent
settings that drove free play, **Board, Phase, Focus sounds, Clock and Clock length**,
are no longer shown by the Lagoon settings, and the store keeps their saved values
untouched (`ParentController` still reads and writes them, the settings keys and the
file format are unchanged). The Lagoon settings show Level, Help, Board size (3 to 6),
Sound it out, Celebration, Sound, Vibration, Shake, Motion, Colour scheme, Text size,
School font, Language and Music, and the two resets.

`Main.qml` makes two `GoalModel`s that live for the run: `goalGame` for Solo Play, so
a board in play survives a trip to home and back and is resumed in the next run, and `realGame` for the real board,
so that a board waiting in Solo Play stays. `--smoke` makes `Main.qml` go to Solo Play,
call `goalGame.start()` whenever the box is ready and `back()` after about three
seconds of play, with the run's fixed seed; it still needs the word lists.

| Layer | Where | What it is |
| --- | --- | --- |
| The setup | `solo/solo_game_setup.*` | `SoloGameSetup`: loads the word list always and the dice of the standard board, and the phases of a data directory when one is given, owns them for the run, holds the program's store by reference, and applies the block list. It **no longer makes a game** (`make()` is gone with free play); `GoalContext`, the assistant's rounds, the parent's Sounds card and the feedback engine read what it holds. Qt-free |
| The goal models | `goal/goal_model.*`, `goal/goal_slot_model.*`, `goal/goal_context.*` | `GoalModel`, the QObject the Solo Play and real-board screens bind to: the state (`box`, `making`, `shaking`, `playing`, `cleared`, `resting`), the board, the path being made, the goal slots, the jewels and stars, the help's steps, the collection and the boards of this run. It makes a board from the child-facing lists, off the interface's thread, and `playBoard(rows, columns, letters)` plays a board a grown-up confirmed. `GoalContext` is what the program installs for it before the engine loads |
| The touch logic | `solo/path_tracer.*` | Used by `GoalModel` and `AssistModel`. Trace and tap in order, both always on. A hit circle smaller than the tile and a larger one it must leave, so a diagonal slide takes the diagonal tile and a wobble near an edge does nothing; a fast move is walked in small steps so no tile is jumped; sliding back takes the last tile off; lifting outside the board cancels; a tapped path ends with the last tile tapped again or the Done jewel; a trace may carry on from a tapped path; a dead jewel is never in a path. The radii are starting values for a small finger and are the one thing the tests cannot settle |
| The Mode A port | `scan/assist_game.*` | `AssistGame`, Qt-free: a board a grown-up confirmed, the English dictionary as both the words that count and the words that tell a real word from a string of letters (the standard board's word set, with no block list, so every real word counts and `real_not_todays` never arises; a second constructor takes a phase index's words and nothing in the program calls it), and the store. `sns::classify_path` answers viable, real-but-not-today's or not-a-word (the last two carry no word); `FoundWords` keeps the tray; `sns::start_tile_help` answers the one help with a tile, never the word; `leave()` records the board in the store's standard-board form (`viable_total`, no phase) with each find's day and whether the start tile was shown |
| The Mode A models | `scan/scan_model.*`, `scan/assist_model.*` | `ScanModel` owns the `BoardDraft` the check screen corrects, the doubtful tiles and the reader's alternatives, the board size, and the camera's little lifecycle: it starts the camera only on `scan.ready`, takes one frame (from the application's `CameraSource` when it is supplied, otherwise from the platform interface), stops the camera as soon as the frame is in hand, reads it through `board_reader` on a worker thread named `scan` (a `QThreadPool` of one), and only a grown-up's `confirm()` makes a `Board`. `AssistModel` is the assistant's board as Qt Quick wants it: tiles, the traced path (`PathTracer`, the same touch logic as Solo Play; `LagoonRealBoardScreen` hands the board it holds to `GoalModel.playBoard`), the tray, the start tile and the cues. It is made by QML and asks `make_assist_game()` for its round, which `main.cpp` installs over the program's one dictionary and store |
| The Mode A screens | `qml/scan/`, the module `SnapAndSpell.Scan` (`scan/`) | `LagoonScanScreen` (the camera's ready and reading states and the check on one screen, the check in `LagoonCheckScreen`, with `LagoonLetterPicker` and `LagoonRingedQuestion`), `LagoonRealBoardScreen` (the confirmed board played with goal words, the tray, New board), the `ScanLagoon*` parts, and `ScanWording` (every sentence and accessible name, in all eight languages). The check screen disables *Start playing* for a board that is not square and says "The board must be square. Choose a size from 3 to 6 tiles for each side." until the grown-up picks a size. The camera is on only while the ready state is on screen; every frame is read on the device and none is kept (docs/design/scanner.md, "Privacy, built in and checked"). On a device with a camera its live picture is shown in the frame; with none (a desktop without a webcam, or a kit without Qt Multimedia) the absence is said in words and "Type in your board" opens the check screen with an empty 4x4. The Lagoon assistant screen (a free-play-style round through `AssistModel`) was deleted: nothing reaches it, and without the word lists `LagoonNoListsScreen` is shown instead |
| The camera | `camera/`, the module `SnapAndSpell.Scan` (`scan/`) | `CameraSource`, a QML element over a `CameraBackend` chosen by CMake: Qt Multimedia's `QCamera`/`QMediaCaptureSession`/`QVideoSink`, or a backend that answers `no_camera`. It owns the preview and the one captured frame (RGB24, in memory), never a file. `Main.qml` makes one and hands it to `ScanModel`; a test supplies a fake backend instead, or none and the platform interface is used |
| The Lagoon kit | `qml/lagoon/`, the module `SnapAndSpell.Lagoon` | `LagoonTheme` has every colour, size, time and type size a screen uses (light and dark, reduced motion, text scale, and `desktopMinWidth`/`desktopMinHeight`, 900 x 620); a screen writes none of its own, which `quick.lint` holds `LagoonTheme` and `LagoonLabel` to (no pixel size, hex colour, bare Text or disabled-by-opacity outside the token and label files). `LagoonButton`, `LagoonPanel`, `LagoonJewel`, `LagoonTray`, `LetterTile`, `Pip` and the rest are what the screens are built from. Nothing drawn has text in it |

The two-thirds and one-third split is applied to the window below a 72 dp bar
that holds the way back and the quiet corner buttons, so neither lies over the
board; so the tiles are a little smaller than the reference table's (a 4x4 on
a 1280 x 800 window is 164 dp and not 182). Back goes where the person came from,
with the design's exceptions, and Esc and the system back do what the visible
control does.

**Mode A's flow.** `home`'s *Play with a real board* card asks for the parent area
(`parentRequested`): Mode A is an adult workflow. The parent area shows the gate, and
once it is open the dashboard's *Set up a board* button emits `scanRequested`, which
`Main.qml` handles with `onScanRequested: Navigation.go("scan")`. The parent area
shuts the gate on the way, so Back from the scanner lands on the gate and not in
the dashboard. `ScanModel` starts the camera only while its state is
`scan.ready`: `open()` starts the application's `CameraSource` when one is set
(Main.qml makes it), and otherwise enumerates the platform's devices and starts
the first rear one. `close()` stops it when the screen goes, when the check
screen opens, and as soon as a frame is in hand. Capture waits for a frame (a
short poll, because a camera that has just started has not delivered one; a
camera that never does returns to `ready` with "try again"), reads it on the
device through `board_reader::read`, drops the buffer, and fills a `BoardDraft`.
The application's source reports a missing, refused or broken camera as a code
that the wording file turns into a sentence, and the typed board stays beside
it; no frame is faked. "Type in your board" is the same draft with
`BoardDraft::empty(4, 4)`. The check screen rings the reader's doubtful tiles,
offers its runners-up first in the letter picker, turns the replica and changes
the size; *Start playing* calls `ScanModel::confirm()` (the only way to a `sns::Board`)
and hands the same plain grid to `AssistModel::begin()`, which makes the round
through `make_assist_game()`. That is the program's maker over its one store and
dictionary (`ScopedAssistGameMaker`, installed in `main.cpp`).
`Main.qml` shows `LagoonRealBoardScreen`, which passes the board `AssistModel` holds to
`GoalModel.playBoard` of `realGame` and plays it with goal words; what is found is kept as for
any goal board. Back returns to where the person came from, and New board puts the scan
screen back to `ready` (`ScanModel::readAgain()`) and enters it with `Navigation.go("scan")`.
Without the children's word lists the screen is `LagoonNoListsScreen`. A board that is not
square cannot reach a game: the check screen disables *Start playing* until the grown-up picks
a size. `AssistGame` and `AssistModel` are kept as they were; the Lagoon assistant screen that
played a round through them was deleted. Mode A reads the parent's
help level as Solo Play does. Which
board sizes the scanner is for is **open**: the reader counts 3 to 8, the check
screen offers 3 to 6, a typed board starts at 4x4 and the PRD says 4x4. Mode A
as built, what it lacks and what is untested are on
[Scanner design](design/scanner.md#mode-a-as-built).

**Feedback and motion.** Every moment is a `Feedback.cue`; `Main.qml` installs
one `FeedbackEngine` (`apps/app/src/feedback`) on the seam, and the engine carries
the cue out as a short asset (Qt Multimedia), a whole word or a picture's name
(the platform's Qt TextToSpeech) and a haptic pattern (the platform interface).
The cue mapping is the library's pure `sns::plan_cue`, and the parent's Sound,
Celebration sounds, Sound it out and Vibration settings are read by the next
cue. A build without the three Qt modules selects silent backends by CMake (the
variant pattern), so the application still configures and builds. `MotionSource`
over Qt Sensors feeds `LagoonSoloScreen` (`motionSource`, when the parent's Shake
setting is on) and the pure `sns::MotionProcessor`; a real shake rolls the box, and on
the desktops the source stays unavailable and the drag stands in. The sound-it-out
sequence of a word found, when the engine has a phase, is the library's
`sns::sound_it_out_sequence` (a pure list of steps from the phase, the word and the
parent's setting), walked by the application's `SoundSequencePlayer` through a
`ClipPlayer`. **No clip exists**: the phoneme clips and recorded cheers are the literacy
reviewer's, so the program has only the player that answers "no such clip", a step with
no clip takes no time, the cheer is skipped, and the word is said by the voice at once;
with no phase the word is said whole. No device shake on a desktop: Shake is a button
and Space there, with the drag on the box standing in for the accelerometer. The button
and Space are always there. The type is
bundled: Fredoka (display), Andika (reading, the dice and numerals) and subsets of Noto
Sans SC, JP and Hebrew (each with its licence beside it in
`assets/fonts`; eleven font files) are compiled into the program and loaded in `main.cpp`, and
`LagoonTheme` names them. Mode A is entered from the dashboard (above); the desktop camera is the application's
`CameraSource` over Qt Multimedia ([above](#the-platform-layer)), so a machine
with a webcam shows its live view, and one without says so and keeps the typed
board. The parent's button, on `home` and in the corner of the box, is shown
(`Navigation.parentAvailable`) and goes to the parent area, below.

**Free play's session is no longer played.** Until 2026-12-12 the program played the
library's `sns::GameSession` through a port (`SoloGame`), `RealSoloGame` and `SoloModel`,
and drew it in the pixel scene; the owner deleted free play, the port, its model, the layout
rule and the scene that day. `sns::GameSession`, its snapshot and the store's game in
progress stay in the library with their tests, and the store keeps its format: a store
written by an earlier run is read as before and the game in progress it holds is simply not
played. `SoloGameSetup` no longer makes a game (`make()` and the day it was given are gone);
it only loads and owns what the games and the parent area read.

**Where a run begins.** On `home`. Solo Play, pressed there, opens on the box, or on the board
that was left when the child went home and came back (`goalGame` lives for the run).

The unit of the stamp is the **day**: `sns::Day`, days since 1970-01-01 on the
device's calendar, which is what the store keeps of when and the most it will
ever keep. The program gives the library a function for it (Qt's `QDate`, in
`main.cpp`).

**What is loaded.** A run loads the word list and the standard board's dice
beside the program (`dictionaries/en.txt`, `dice/3x3.txt` to `6x6.txt`, both
placed by the build), and the child-facing lists of `lexicon/`; the goal boards
are made from them. The phases are for the dashboard's Sounds card and for
sounding a found word out. The repository has none: the files have to be written
and reviewed by a person qualified to do it, and none may be published before
that. So a phase is loaded only when the program is told where one is:

```text
SnapAndSpell [--store <file>] [--dictionary <file>] [--seed <number>]
SnapAndSpell --phase-directory <dir> [--phase <name>] [--dictionary <file>]
                 [--store <file>] [--seed <number>]
```

`<dir>` holds `phase-<x>.graphemes.txt` and `phase-<x>.words.txt` (the
[format](#phase-data)). `--phase` defaults to the phase in
the store's settings, `--dictionary` to `dictionaries/en.txt` beside the program,
and `--seed` to a random one; a fixed seed makes a run repeat. Files without a
complete review header are test data, and the program says so on its error output.
A directory that cannot be loaded, or a phase that cannot make a board, stops the
program with a message and exit code 2, as a word list or a dice directory that
cannot be read does.

`--store` is the program's one store, with a phase or without: it defaults to the
per-user file (`sns::default_store_path`), and it is the file the parent area keeps
the settings in (the goal-word progress is `goals.sns` and the boards in play `playing.sns`, beside it). Run against test
data, give `--store` a file of its own, or what is found goes to the store of the
person's real profile.

What the games do with the parent's settings: the level and the help
are read when a board is made, and when the parent changes a
setting or resets what is kept `ParentController::storeEdited()` tells both
`GoalModel`s (`storeEdited()`), which take the change on the next board; a board
in play is not taken from a child. The Lagoon settings no longer show **Board,
Phase, Focus sounds, Clock and Clock length** (free play was the only game they
drove); `ParentController` still reads and writes them and the store keeps their
saved values untouched, so no file format changed.

The parent area (the gate, the dashboard, the settings and the about page) is a QML
module of its own, `SnapAndSpell.Parent`, in `apps/app/src/parent` (C++) and
`apps/app/qml/parent` (`ParentWording` and the `lagoon/LagoonParent*` screens), linked by one
line of `apps/app/CMakeLists.txt`.
`ParentController` is the shape Qt Quick wants over the library's rules;
`LagoonParentArea.qml` is one screen with a controller and a `closed()` signal. The
program makes one `Store` in `main.cpp` and shares it with the setup (which holds it
by reference) and with the controller (`useStore()`), which it also gives the calendar
and the phases; the controller is handed to the window as an initial
property. `Main.qml` shows the parent area as the `parent` screen, reached from home and
from the box by the corner button and closed back to where it came from, and binds
`LagoonTheme.reducedMotion` and `LagoonTheme.textScale` to the parent's Motion setting and Text
size: Reduced forces reduced motion on and System follows the operating system's
(`SystemMotion`, over Qt's `QAccessibilityHints`), while the system's text size is not
read (Qt 6.12 does not expose it). The gate is the parent area's own. Its tests are in
`sns_app_tests` and the Quick Test suites (`tst_parent_lagoon`). See [The parent area as built](design/parent-area.md).

## Build targets

| Target | Kind | Notes |
| --- | --- | --- |
| `sns_lib` (`sns::lib`) | static library | The game logic |
| `sns_platform` (`sns::platform`) | static library | The platform's implementations; links `sns_scan` |
| `sns_scan` (`sns::scan`) | static library | The scanner: finds a board in a frame and reads it. No third-party dependency |
| `sns-cli` | executable `sns-cli` | `SNS_BUILD_CLI` |
| `SnapAndSpell` | executable `SnapAndSpell` | `SNS_BUILD_APP=AUTO` when Qt 6.12 is found, `ON` to require it, `OFF` to skip |
| `sns_scene` | static QML module (`SnapAndSpell.Scene`) | The profiling seam: the `Profiler` singleton that opens Tracy zones from QML. Linked by `SnapAndSpell` |
| `sns_scan_ui` | static QML module (`SnapAndSpell.Scan`) | Mode A's screens, wording, models and the camera source. Linked by `SnapAndSpell` as `sns_scan_uiplugin` |
| `sns_parent` | static QML module (`SnapAndSpell.Parent`) | The parent area: the controller, the wording and the Lagoon screens (the gate, the dashboard, the settings, the about page) |
| `sns_feedback` | static library | The sound, speech and motion engines and the sound-it-out player, over the variant backends |
| `sns_i18n` | static library | The interface language, the layout direction and the eight catalogues compiled from `apps/app/translations/` |
| `sns_trace` | static library | `PathTracer`, the touch half of making a word, shared by `GoalModel` and the assistant's model |
| `sns_unit_tests` | executable | Catch2 |
| `sns_perf_tests` | executable | Catch2; work budgets and opt-in wall-time checks, linked to `sns::lib` and the scanner with its synthetic corpus |
| `sns_scan_tests` | executable | Catch2; the scanner, the camera and `board_reader` interfaces, and the corpus that holds it to its target |
| `sns_scan_synth` | static library | The synthetic corpus (frames of a board of dice drawn from a seed) and the counting of the target. Test tool; nothing in `src` links it |
| `sns_scan_render` | executable | Writes the corpus to a directory as PNG files, to look at |
| `sns_scan_bench` | executable | Measures the reader on drawn trays or on photographs ([Scanner design](design/scanner.md#the-benchmark)). Not part of the default build |
| `sns::tracy` | interface library | Tracy's client when `SNS_ENABLE_TRACY` is on, otherwise nothing |
| `sns_app_tests` | executable | Catch2, with `SNS_BUILD_APP` |
| `sns_profiler_tests` | executable | Catch2; the `Profiler` singleton (`profiler_test.cpp`; this was `sns_scene_script_tests` before the pixel scene's script was deleted) |
| `sns_quick_tests` | executable | Qt Quick Test: the QML suites in `apps/app/ui-tests`, with `SNS_BUILD_APP` |
| `sns::warnings`, `sns::sanitizers`, `sns::coverage` | interface libraries | Flags, linked into every first-party target |

## Limits of what exists

- Words and tiles are the letters A to Z. There is no support for accented
  letters or other scripts, and a word list line with one is skipped.
- One word list is loaded for a run; there is no per-language handling.
- The board is at most 16 by 16 and a tile holds at most three letters.
- The front ends are the CLI and the Qt Quick window, for Windows, Linux and macOS
  (0.1 is those three desktops and an iOS build for TestFlight,
  [D11](roadmap.md#4-decisions-that-gate-the-plan)). The iOS build is written
  (`libs/platforms/ios`, `ios-build.yml`) and has never run on a device. Android is in
  progress and not built; there is a web build (WebAssembly, [Web](web.md)) and no phone
  layout. In CI the window is built for Windows, and for iOS and the web as compile checks
  ([CI](ci.md#not-here-yet)).

## Not built yet

These do not exist, and nothing in the tree stands in for them:

- **A camera on a real device.** The desktop path is built: `CameraSource`
  (`apps/app/src/camera`) over Qt Multimedia, with a `camera-none` variant for a kit
  without the module, a live `VideoOutput` preview and one-frame capture through
  the reader. **No camera is attached to the machine it was built on**, so no
  device has been opened and no real picture has been read (the iOS build,
  which carries the same Qt Multimedia camera, has not run on a device either); the iPad's
  `AVCaptureSession` backend and the platform interface's implementations are
  still not written. Mode A's screens and its **typed-board fallback are built**
  (`qml/scan`, the module `SnapAndSpell.Scan`), so a desktop without a
  webcam is complete: a person types the board the family is playing.
- **Reading letters from a real picture.** The reader exists and is measured on
  synthetic frames only ([Scanner design](design/scanner.md#what-was-measured)).
  The iOS reader (Vision), recorded frames of real dice, the dice's own typeface and
  the tuning that follows are not done, and need an iPad. The recorded-frames harness
  (`[.recorded]`) is tested on made frames and has never read a photograph.
- **Phonics phase data.** The reader, the checks, the seeding, the binder, the
  shake detector, the game rules and the game session exist and are tested in the
  library. The window uses the phases only for the dashboard's Sounds card and for
  sounding a found word out: `SoloGameSetup` (`apps/app/src/solo/solo_game_setup.cpp`)
  loads the word list, the dice and, given `--phase-directory`, the phases. **No screen plays
  the phonics board now**: free play, the one game that did, was removed on 2026-12-12.
  **No phase file exists** in the repository, and
  none is written here: the content has to be written and reviewed by someone qualified
  before a child uses it, and a file without a review header is test data and says
  so. The sound-it-out sequence is built (the library's steps and the app's player),
  but **no audio clip exists**. The parent dashboard is built and shows nothing of the
  sounds until a phase exists.
- **Using the child-facing word lists.** `data/lexicon/` holds category and
  early-reader tier lists (animals, colours, shapes, and so on); the library
  reads them (`sns/lexicon.hpp`), makes [goal-word boards](#goal-word-boards) from
  them, `sns-cli --goal` prints one, and Solo Play and the real board play them. The [roadmap](roadmap.md) (M2) covers the lexicon and hints.
- **A run on a device, Android and phones.** iOS is written and has never run
  on a device; Android is in progress and not built; phone layouts come after 0.1. The web
  build exists ([Playing in a browser](web.md)) and has been run in one desktop browser engine only. Packaging is written for all three desktops: the Windows leg installs, packages
  and checks a ZIP ([Building](building.md#packaging)) and `release.yml` is written to
  make the installer, an AppImage, command-line packages and a macOS disk image, but it
  has never run, and the application has only been built on Windows in CI
  ([Releasing](releasing.md#not-verified-until-it-runs-on-github)).

The [roadmap](roadmap.md) has the plan and its order.
