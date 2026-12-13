# Data

Word lists. Plain text, one lowercase word per line, letters a to z, sorted
(byte order), no duplicates. `tools/data/check_wordlists.ps1` holds every file
to that and runs as the `data.wordlists` test.

## `dictionaries/en.txt`: the English dictionary

| | |
| --- | --- |
| What | ENABLE, the "Enhanced North American Benchmark Lexicon": `enable1.txt` |
| Words | 172,823 |
| Fetched from | `https://raw.githubusercontent.com/dolph/dictionary/master/enable1.txt` (the `dolph/dictionary` repository on GitHub) |
| Fetched on | 2026-10-15 |
| SHA-256 | `3F16130220645692ED49C7134E24A18504C2CA55B3C012F7290E3E77C63B1A89` |
| Changes | None. The file is kept byte for byte as fetched, so the hash above can be compared with the source. |
| Terms | Released into the public domain by its originators, who state that anyone is free to use or distribute it with no fee, registration or credit required. |

The public-domain statement is the one published with the list. It has not
been independently verified, and the chain of title is not recorded in this
repository: see [docs/licensing.md](../docs/licensing.md#the-word-list). It is
a separate work from this program and is not covered by the program's licence.

What it is not: ENABLE is a list for word games. It includes words a
five-year-old should not be shown. That is why the child-facing layer below is
an allow-list, not a filter over this file.

## `lexicon/`: the child-facing layer

Written for this project, not taken from another list. Every word is a word of
the dictionary above (the check fails otherwise), so a category or tier is a
subset of what the solver accepts and never a source of new words.

| File | Contents |
| --- | --- |
| `core-words.txt` | An early-reader tier: common short words and a few longer everyday ones |
| `categories/animals.txt` | Animals |
| `categories/colors.txt` | Colours (American spelling in the file name; both `gray` and `grey` are listed) |
| `categories/shapes.txt` | Shapes |
| `categories/food.txt` | Food and drink |
| `categories/body.txt` | Parts of the body |
| `categories/family.txt` | People in a family |
| `categories/nature.txt` | The outdoors |
| `categories/home.txt` | Things in a home and a classroom |
| `categories/clothes.txt` | Clothes |
| `categories/transport.txt` | Ways to travel |
| `blocked.txt` | Words no Starter or Explorer board may hold: profanity, slurs, sexual and crude words, with their common forms. Written for this project; kept short |
| `starter-excluded.txt` | Words of the early-reader tier a Starter board never asks for, because there is nothing to picture: "any", "but", "the" |

The last two take words away and add none to the lexicon. A blocked word is still
a word of the dictionary, and the standard (Open) board does not read the list.

These are a starting set. They have **not been reviewed** by a teacher or a
parent, they hold base forms only (no plurals), and a word can be in more than
one category (`star` is in `nature` and `shapes`). The library reads them
(`libs/core/include/sns/lexicon.hpp`: the tier, the categories and a category hint). The
application carries the whole directory, as `lexicon/` beside the program (in the resources on
Android and the web), and makes goal-word boards from it, which Solo Play and a real board a
grown-up confirms are played as. They are the project's own work, under its licence.

## `dice/`: the standard board's dice

| | |
| --- | --- |
| What | The dice of a standard board: `3x3.txt`, `4x4.txt`, `5x5.txt` and `6x6.txt`, one die a line, six faces a die |
| Made by | `tools/data/make_dice.ps1`, from a fixed Scrabble-style English tile-frequency table (the method is in each file's header) |
| Source | The published 100-tile English Scrabble counts, 98 letter tiles (the two blanks are not faces): A9 B2 C2 D4 E12 F2 G3 H2 I9 J1 K1 L4 M2 N6 O8 P2 Q1 R6 S4 T6 U4 V2 W2 X1 Y2 Z1. Not a printed die set |
| Seed | Recorded in each file; each size has its own |
| Terms | The project's own work, from a published letter-frequency table. They are not any product's distribution of letters and are not a copied printed die set |

The method is the project's own: six different letters to a die, drawn without
replacement in proportion to that table, with one to three vowels and at most one
of J K Q V X Z on a die; Q is the tile QU; a set is dealt again unless 30% to 40%
of its faces are vowels and S is at most 8% of them. The faces of a die are in
letter order. Each size has its own seed, recorded in the file.

The tool can be run again and `tools/data/make_dice.ps1 -Check` (the `data.dice`
test) says whether a file is what it makes, so a hand edit or a changed generator
shows as stale dice. The dictionary is not an input, so changing it does not
change the dice. The faces of a set the family owns are not here: in the scanner
mode they are read from the table, and the app does not mix letters there.

## `phonics/`: phase data (none yet)

Where the phonics phases are to go: `phase-<x>.graphemes.txt` and
`phase-<x>.words.txt`, in the format [Architecture](../docs/architecture.md#phase-data)
describes and `tools/data/check_phonics.ps1` checks. **There is no file here,
and none is to be added without a reviewer.** Which graphemes and words belong to
which phase, how each word is split and which words are tricky are for a literacy
specialist, and the file's header records who reviewed it and when. A file
without that header is test data, and a release build refuses it. Its `source`
is recorded in the header, in the form this file asks of every list.

## Adding a list

Record where it came from, when, and under what terms, in this file, in the
same form as the table above. Keep a list that is someone else's work
unmodified. Do not add a list whose origin you cannot state.
