# Snap and Spell

[![CI](https://github.com/iainchesworthlabs/snapandspell/actions/workflows/ci.yml/badge.svg?branch=develop)](https://github.com/iainchesworthlabs/snapandspell/actions/workflows/ci.yml)
[![Coverage: statements](https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2Fiainchesworthlabs%2Fsnapandspell%2Fquality-history%2Fcoverage-line.json)](docs/ci.md#quality-history)
[![Coverage: branches](https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2Fiainchesworthlabs%2Fsnapandspell%2Fquality-history%2Fcoverage-branch.json)](docs/ci.md#quality-history)
[![CodeQL](https://github.com/iainchesworthlabs/snapandspell/actions/workflows/codeql.yml/badge.svg)](https://github.com/iainchesworthlabs/snapandspell/actions/workflows/codeql.yml)
[![zizmor](https://github.com/iainchesworthlabs/snapandspell/actions/workflows/zizmor.yml/badge.svg)](https://github.com/iainchesworthlabs/snapandspell/actions/workflows/zizmor.yml)
[![Scorecard](https://api.securityscorecards.dev/projects/github.com/iainchesworthlabs/snapandspell/badge)](https://securityscorecards.dev/viewer/?uri=github.com/iainchesworthlabs/snapandspell)
[![Docs](https://github.com/iainchesworthlabs/snapandspell/actions/workflows/dev-docs.yml/badge.svg)](https://github.com/iainchesworthlabs/snapandspell/actions/workflows/dev-docs.yml)
[![C++23](https://img.shields.io/badge/C%2B%2B-23-blue)](docs/architecture.md)
[![License: GPL v3+](https://img.shields.io/badge/license-GPL--3.0--or--later-blue)](LICENSE)
![Platforms](https://img.shields.io/badge/platforms-Windows%20%7C%20Linux%20%7C%20macOS%20%7C%20iOS-lightgrey)

Snap and Spell is a word game that helps young children learn to spell. It is for children aged 5 to 6 and the
adults who play with them.

- **Solo Play** is a game like Boggle. The child shakes a box of dice and finds words on the board.
- **Mode A** reads a real board from a camera, or uses a board that you type. The child then finds the words on
  that board while an adult helps.
- **`sns-cli`** is a command-line program. It finds every word on a board.

> **Status: pre-release.** There is no published release.
>
> - The solver, Solo Play and the parent area work, and CI tests them.
> - The library that reads a board (`libs/scan`) passes its tests on **drawn frames only**. It cannot yet read real
>   boards reliably.
> - TestFlight has builds for iPhone and iPad. CI builds an Android package with a debug signature.
>
> [CHANGELOG.md](CHANGELOG.md) lists the changes. [docs/requirements.md](docs/requirements.md) lists each
> requirement, its test and the gaps. [docs/roadmap.md](docs/roadmap.md) shows the next work.

This picture shows Solo Play in its smallest window. [The game design](docs/design/game.md#what-it-looks-like) has
more pictures.

![Solo Play: a 3x3 board with CAT found, the words tray and the actions](docs/design/img/solo-playing.png)

## What there is today

| Part | Where | State |
| --- | --- | --- |
| The core library: the board, the dictionary, the scores, the solver, the dice, the game session, the saved progress and the parent gate. It has no GUI code and no operating system code | `libs/core` | Unit tests |
| `sns-cli`, the command-line program | `apps/cli` | System tests |
| The code that is different for each operating system | `libs/platforms` | CI builds and tests it on Windows, Linux and macOS |
| The Qt Quick application: Home, Solo Play, My jewels, the parent area and the scan screens, in eight languages | `apps/app` | Unit tests and Quick Test suites. The build includes it when CMake finds Qt 6.12 |
| The scan library: it finds a board in a camera frame and reads the letters. An adult then confirms the letters | `libs/scan` | Unit tests on drawn frames only ([design](docs/design/scanner.md)) |
| The repository checks: platform isolation, privacy, packages, translations and toolchain versions | `tests`, `tools/checks` | CI runs them ([docs/ci.md](docs/ci.md)) |
| The iPhone and iPad build | `libs/platforms/ios` | On TestFlight ([docs/ios-install.md](docs/ios-install.md)) |
| The web build | `libs/platforms/web` | [docs/web.md](docs/web.md) gives its limits |

These parts are not complete:

- The camera does not read real boards reliably.
- The phonics content needs a review by a literacy specialist. The game thus uses the standard board.
- The recordings of letter sounds do not exist. The code that plays them is complete.
- Vibration on iPhone and Android is not tested on a real device.

A script in this repository makes the sounds (`tools/design/make_sounds.py`). The application does not record
sound. The English word list is ENABLE ([data/README.md](data/README.md)).

## Build and run the command-line solver

You must have these tools:

- CMake 4.0 or newer
- Ninja
- Git
- A C++23 compiler: MSVC from Visual Studio 2022 or 2026, GCC 14 or newer, or AppleClang 16 or newer
- A clone of the vcpkg fork, with `VCPKG_ROOT` set to its folder ([docs/building.md](docs/building.md#vcpkg))

PowerShell 7 (`pwsh`) is optional. If you do not install it, the build does not include some of the repository
checks.

On Windows, use a Developer PowerShell for Visual Studio. The first configure step downloads and builds Catch2, so
it must have network access.

```sh
git clone https://github.com/iainchesworthlabs/snapandspell
cd snapandspell

cmake --preset windows-msvc-debug          # or linux-gcc-debug, macos-clang-debug
cmake --build --preset windows-msvc-debug
ctest --preset windows-msvc-debug
```

Each preset builds into `build/<preset>/` and puts its programs in `build/<preset>/bin/`.

By default, the build also makes the Qt Quick application if CMake finds a Qt 6.12 kit. Set `QT_ROOT_DIR` or
`CMAKE_PREFIX_PATH` to the location of your kit. To build only the solver, add `-DSNS_BUILD_APP=OFF`.

[docs/building.md](docs/building.md) describes all the presets, the options, the packages and the known problems.
[docs/testing.md](docs/testing.md#coverage) gives the coverage limits.

### A worked example

A build puts the English dictionary beside the program, and the program uses it by default. For this example, use a
small word list. Put these words in `words.txt`, one word on each line:

```text
cat
car
care
are
tar
tea
dog
cod
rod
cats
rest
at
```

The board has three rows of three tiles, `CAT`, `ORE` and `DGS`:

```text
C A T
O R E
D G S
```

Run the solver. Use `-d` to give the word list, and give each row of the board as an argument:

```sh
build/linux-gcc-debug/bin/sns-cli -d words.txt CAT ORE DGS
```

```powershell
build\windows-msvc-debug\bin\sns-cli.exe -d words.txt CAT ORE DGS
```

```text
CARE                1   r1c1 r1c2 r2c2 r2c3
ARE                 1   r1c2 r2c2 r2c3
CAR                 1   r1c1 r1c2 r2c2
CAT                 1   r1c1 r1c2 r1c3
COD                 1   r1c1 r2c1 r3c1
DOG                 1   r3c1 r2c1 r3c2
ROD                 1   r2c2 r2c1 r3c1
TAR                 1   r1c3 r1c2 r2c2
TEA                 1   r1c3 r2c3 r1c2
9 words, 9 points
```

Each line shows a word, its score and the tiles that spell it. For example, `r2c3` is row 2, column 3. The highest
scores come first. If two words have the same score, the longer word comes first, then alphabetical order applies.

Tiles touch horizontally, vertically and diagonally. A word can use each tile only one time. The solver does not
find `CATS` and `REST`, because the S does not touch the T. It does not show `AT`, because the default minimum is
three letters.

A tile can have more than one letter, for example the "Qu" face of a Boggle die. To use such a tile, put spaces or
commas between the tiles and put quotation marks around the row:

```sh
sns-cli -d words.txt "Qu I T" "A B C" "D E F"
```

[docs/developers.md](docs/developers.md#using-the-command-line-solver) gives the options, the exit codes and the
board format.

## Layout

```text
libs/
  core/           sns:: the game logic: board, dictionary, scoring, solver, dice,
                  the game session, the store, the parent gate, feedback policy
  scan/           sns::scan, the board reader (camera frame to letters)
  platforms/      everything that differs between operating systems
    interfaces/     one header per OS service (sns/platform/*.hpp)
    windows/ linux/ macos/ ios/ android/ posix/
                    implementations, and each platform's platform.cmake
apps/
  cli/            sns-cli
  app/            the Qt Quick application (SnapAndSpell; SNS_BUILD_APP=AUTO):
    qml/            the screens (lagoon/ is the design system), home/, solo/, scan/, parent/
    src/            the C++ behind them: solo/, scan/, parent/, feedback/, goal/, scene/
                    (the profiler seam), camera/, variants/
    translations/   the eight interface catalogues (Qt Linguist .ts)
cmake/            Platform.cmake (the one place the OS is chosen), Vcpkg.cmake,
                  warnings, sanitizers, coverage, Tracy, Qt discovery,
                  translations, installation and CPack (Packaging.cmake), the
                  third-party notices (Notices.cmake)
assets/ data/     fonts and sounds; the dictionary, the dice and the word lists
notices/
  fragments/      one plain-text section each of NOTICES.txt
  licences/       the licence texts those sections reproduce
tests/            the repository's own checks: system/, checks/ (the quality
                  tier's registrations) and the topic directories the checks read
                  (platform/, privacy/, package/, notices/, ...)
                  The tests of the code are beside it: libs/core/tests/unit,
                  libs/core/bench (work budgets), libs/scan/tests,
                  apps/app/tests/unit (the application's models), apps/app/ui-tests (Quick Test)
tools/
  checks/         check_platform_isolation.ps1
  coverage/ data/ the coverage gate; the word-list, dice and phonics checks
  hooks/          git hooks (commit-msg, pre-push); see CONTRIBUTING.md
  package/        check_package.ps1, the packaged programs' check
  policy/         check_text_policy.ps1, the rule for commit and PR text
  release/ repo/  signing, SBOM and release checks; the repository rulesets
  design/ scan/   the fonts and sounds; the scanner's corpus renderer
.github/          CI workflows, rulesets and pinned requirements
docs/             this documentation (mkdocs-material)
```

CMake selects the operating system, not the source code. Outside `libs/platforms`, the source code has no `#ifdef`
and no operating system header. A check makes sure of this.
See [docs/platform-isolation.md](docs/platform-isolation.md).

## Documentation

| | |
| --- | --- |
| [docs/developers.md](docs/developers.md) | What the project is, and how to use `sns-cli` |
| [docs/building.md](docs/building.md) | Presets, options, vcpkg, Qt, packages and platform notes |
| [docs/testing.md](docs/testing.md) | The test suites, the checks, the coverage and the performance tests |
| [docs/profiling.md](docs/profiling.md) | How to use the Tracy profiler |
| [docs/architecture.md](docs/architecture.md) | The library, the platform layer and how they connect |
| [docs/platform-isolation.md](docs/platform-isolation.md) | The rule for operating system code, and its check |
| [docs/licensing.md](docs/licensing.md) | The licence, the dependencies and the word list |
| [docs/ci.md](docs/ci.md), [docs/branch-protection.md](docs/branch-protection.md) | What CI runs, and the rules that protect the branches |
| [docs/roadmap.md](docs/roadmap.md) | The plan |
| [docs/requirements.md](docs/requirements.md) | Each requirement, its code, its test and its gaps |
| [docs/product-requirements.md](docs/product-requirements.md) | The product brief |
| [docs/design/index.md](docs/design/index.md) | The design of the game, the board, the application, the parent area and the scanner |
| [docs/ios-install.md](docs/ios-install.md) | How to install the iOS build from TestFlight |
| [docs/faq.md](docs/faq.md) | Short answers |

The developer documentation is at <https://iainchesworthlabs.github.io/snapandspell/>. The pages for parents are at
<https://iainchesworthlabs.com/snap-and-spell/>. [docs/ci.md](docs/ci.md#documentation-site) tells you how CI builds
and publishes them.

## Verifying a release

The GPG key of the organisation signs the release files. The fingerprint of the key is
`FD13CB8CAC8316648CD974D08149254C41894DBE`, and the key expires on 2028-10-21. Each release also has a `SHA512SUMS`
file, a software bill of materials and build-provenance attestations.
[SECURITY.md](SECURITY.md#verifying-a-release) tells you how to check a download.

## Contributing

You are welcome to contribute. Read [CONTRIBUTING.md](CONTRIBUTING.md) for the branches, the rule for platform code
and the review of pull requests. All contributors must obey the [code of conduct](CODE_OF_CONDUCT.md). To report a
security problem, follow the [security policy](SECURITY.md) and do not make the problem public.

## Licence

The project's own code has the GPL-3.0-or-later licence. The project uses Qt under the
LGPL. The `NOTICES.txt` file in each package and the About screen give the licences. See [LICENSE](LICENSE) and
[docs/licensing.md](docs/licensing.md).

The English word list is ENABLE. It is a separate work, and its authors released it into the public domain
([data/README.md](data/README.md)).

Snap and Spell is a project of Iain Chesworth Labs.
