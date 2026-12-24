# Snap and Spell

Snap and Spell is a word game that helps children of five and six learn to spell. In Solo Play, a child shakes a box
of dice and finds words on the board. In Mode A, an adult puts in a real board with the camera or the keyboard, and
the child finds the words on it. The command-line program, `sns-cli`, finds every word on a board.

!!! note "Status: pre-release"
    There is no published release. The solver, Solo Play and the parent area work, and CI tests them. The board reader
    passes its tests on drawn frames only, and it cannot yet read real boards reliably
    ([Scanner design](design/scanner.md)). No child has tested the game. [Architecture](architecture.md) describes
    what is built. [Requirements and traceability](requirements.md) lists each requirement and its test. The
    [roadmap](roadmap.md) shows the next work.

## What works today

- **The core library** (`libs/core`) reads a board, holds the dictionary, gives scores and finds every word on the
  board. It has no GUI code and no operating system code.
- **`sns-cli`** is the command-line program. Give it a board and a word list. It prints the words, their scores and
  the tiles that spell them.
- **The Qt Quick application** has Solo Play, the parent area and Mode A, in eight languages
  ([Game design](design/game.md)). The build includes it when CMake finds Qt 6.12. `SNS_BUILD_APP=ON` makes Qt
  necessary, and `OFF` does not build the application.
- **The board reader** (`libs/scan`) finds a board in a camera frame and reads its letters. A person must confirm the
  letters before the solver uses the board.
- **The platform layer** (`libs/platforms`) contains the code that is different between operating systems. A check
  makes sure that no other code is different ([Platform isolation](platform-isolation.md)).

## Using the command-line solver

```text
sns-cli [-d <file>] [-m <n>] [-s boggle|rarity] <row>...
```

Each `<row>` is one row of the board, as one argument. A worked example is in
the [README](https://github.com/iainchesworthlabs/snapandspell/blob/develop/README.md#a-worked-example).

### The board

- In a row with no spaces, each letter is one tile. For example, `TAPE` is four
  tiles.
- In other rows, spaces or commas separate the tiles, and a tile can have one to
  three letters. For example, `"Qu I T"` is three tiles. Put quotation marks
  around such a row, so that the shell passes it as one argument.
- Letters are A to Z, in upper case or lower case. A tile of `Q` is the letter Q
  only. Write `Qu` for the Boggle face. A `Qu` tile is two letters of the word.
- All the rows must have the same length. The maximum size of a board is 16 by 16.
- You can also put all the rows in one argument, with `/` or line breaks between
  them. For example, `CAT/ORE/DGS` is the same board as `CAT ORE DGS`.

Tiles touch horizontally, vertically and diagonally. A word can use each tile only
one time. If a word has more than one path, the program shows the word one time,
with the first path that it finds.

### The word list

Use `-d <file>` to give a plain text file with one word on each line. If you do
not use `-d`, the program looks for `dictionaries/en.txt` beside the executable. A
build copies the ENABLE word list to that location from `data/dictionaries/en.txt`
([Licensing](licensing.md#the-word-list)).

- Words use the letters A to Z, in upper case or lower case. The program ignores
  blank lines, and spaces and tabs around a word.
- The program ignores a line with an apostrophe, a hyphen, a digit or a letter that
  is not A to Z, for example `café`. It does not show a message.
- The program ignores a UTF-8 byte order mark at the start of the file.
- If a word is in the list two times, the program counts it one time. The file can
  have Windows or Unix line endings.

### Options

| Option | Meaning |
| --- | --- |
| `-d`, `--dictionary <file>` | The word list. Default: `dictionaries/en.txt` beside the executable |
| `-m`, `--min-length <n>` | The shortest word to report, in letters (a `Qu` tile is two). Default 3 |
| `-s`, `--scoring <scheme>` | `boggle` (default) or `rarity` |
| `-r`, `--repeat <n>` | Solve the board `n` times and print one result. For timing and for [profiling](profiling.md), where a profiler needs about a second to attach. Default 1 |
| `-h`, `--help` | Show the usage text and exit |
| `--version` | Show the version and the platform it was built for |

### Output

Each line shows a word, its score and its path. The path is a list of
`r<row>c<column>` positions, and the numbers start at 1. The last line shows the
totals. The highest scores come first, then the longest words, then alphabetical
order applies.

```text
$ sns-cli -d words.txt -s rarity CAT ORE DGS
DOG                28   r3c1 r2c1 r3c2
COD                24   r1c1 r2c1 r3c1
CAR                21   r1c1 r1c2 r2c2
CAT                20   r1c1 r1c2 r1c3
CARE               18   r1c1 r1c2 r2c2 r2c3
ROD                17   r2c2 r2c1 r3c1
TAR                13   r1c3 r1c2 r2c2
ARE                12   r1c2 r2c2 r2c3
TEA                10   r1c3 r2c3 r1c2
9 words, 163 points
```

This example uses the board and the word list of the README example, with the
letter-rarity scores.

### Scoring

- **`boggle`** uses the scores in the Boggle rules. Words of three or four letters
  score 1. Five letters score 2, six score 3, seven score 5, and eight or more
  score 11. A shorter word scores 0, so `-m 2` shows two-letter words with no points.
- **`rarity`** uses the scores of the 2013 program. For each letter, the program
  divides 100 by the percentage frequency of the letter in English
  (`libs/core/src/scoring.cpp`). The score is the mean of these values, without its
  decimal part. A word with rare letters thus has a higher score.

### Exit codes

| Code | Meaning |
| --- | --- |
| 0 | Solved (even if no words were found), or `--help` or `--version` |
| 1 | A usage error: an unknown option, an option without its value, a bad number or scheme, or no board |
| 2 | The word list could not be opened or read |
| 3 | The board could not be read |
| 4 | An exception the program did not foresee |
| 5 | The result could not be written to standard output |

The program writes errors to standard error as `sns-cli: <what went wrong>`. It
reads the board before it opens the word list. Thus an incorrect board gives code 3,
although the word list is also missing.

## Using the window

The build includes the application if CMake finds a Qt 6.12 kit
([Building](building.md#the-qt-quick-window)). Start `SnapAndSpell` from
`build/<preset>/bin/`.

The application opens on Home, where a child can start Solo Play. A grown-up opens
the parent area with **For grown-ups**. To pass the gate, hold the button for two
seconds and answer a times-table question. The parent area has the settings, the
dashboard and Mode A.

- By default, the board is the **standard board**. It uses the project's dice
  (`dice/`) in sizes from 3x3 to 6x6, and the English dictionary
  (`dictionaries/en.txt`). Both are beside the executable. Use `--dictionary <file>`
  to give a different dictionary.
- The application saves the game in the store and continues it after a restart. Use
  `--store <file>` to give a different store file.
- The minimum word length is always three letters. A child gets a jewel for each
  hidden word and a star for each bonus word. The other options of `sns-cli` do not
  apply to the application.

## Where to go next

| | |
| --- | --- |
| [Building](building.md) | Requirements, presets, options, vcpkg and Qt, platform notes |
| [Accessibility](accessibility.md) | What the App Store's accessibility questionnaire can be told, with the evidence and the device passes still to do |
| [Testing](testing.md) | The suites and checks, sanitizers, coverage, the performance tests |
| [Profiling](profiling.md) | Profiling with Tracy: building, capturing, reading a trace |
| [Fuzzing](fuzzing.md) | The libFuzzer harnesses of the readers: running them, the corpus, what CI does |
| [Architecture](architecture.md) | The library and the platform layer |
| [Platform isolation](platform-isolation.md) | The rule about operating system code, and its check |
| [Licensing](licensing.md) | The licence, the dependencies, the word-list question |
| [CI](ci.md) and [Branch protection](branch-protection.md) | What runs on a pull request, and how the branches are protected |
| [Roadmap](roadmap.md) | What is planned |
| [Product requirements](product-requirements.md) | The product brief the roadmap is built from |
| [Requirements and traceability](requirements.md) | Each requirement, where it is built, the test that shows it, and what is left |
| [Design](design/index.md) | The game, board, phonics, application, parent-area and scanner design |
| [FAQ](faq.md) | Short answers |
