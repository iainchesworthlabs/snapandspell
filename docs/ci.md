# CI, text policy and local hooks

This page is what runs on every change, what each job proves, and what keeps
the rules when GitHub cannot. The settings that sit above the workflows
(rulesets, required checks, the merge queue) are in
[Branch protection](branch-protection.md).

## What enforces what

The repository is public and its rulesets are applied ([Branch
protection](branch-protection.md)), so GitHub blocks a merge or a push that
breaks a rule. The same rules are also kept before a push, locally, by the
hooks in `tools/hooks`.

| Rule | Kept by | Also kept locally by |
| --- | --- | --- |
| Builds, tests, formatting, platform isolation | the `ci.yml` jobs, as required checks | `ctest` (includes the isolation and word-list checks) |
| Branch names | the Policy job, and the `branch-names` ruleset refuses the push | `tools/hooks/pre-push` |
| No attribution in commits and PR text | the Policy job | `tools/hooks/commit-msg` |
| Pull request required, no direct push, no force push | the `develop-protection` and `main-release-only` rulesets | - |
| Merge queue in front of `develop` | the `merge-queue-develop` ruleset | - |

Install the hooks once per clone with `git config core.hooksPath tools/hooks`.

## Workflows

| Workflow | Purpose | Runs on a private copy? |
| --- | --- | --- |
| `ci.yml` | the shared Policy job, `clang-format`, `platform-isolation`, the Windows / Linux / macOS build-and-test legs, a coverage report, the performance work budgets, ThreadSanitizer and a Release package check on Windows; which of them run depends on the event ([What runs when](#what-runs-when)); by hand, the profiling builds too | yes |
| `fuzz.yml` | the libFuzzer harnesses of the readers ([Fuzzing](fuzzing.md)): 60 seconds a target on a push to `develop`, 10 minutes a target nightly (03:47 UTC) with the corpus kept between runs; a nightly crash opens the `nightly-analysis` issue; not required | yes |
| `osv-scanner.yml` | nightly (04:17 UTC) and by hand: OSV-Scanner over the repository's lockfiles and manifests ([Known vulnerabilities](#known-vulnerabilities)); a finding fails the run, goes to code scanning and opens the `nightly-analysis` issue; not required | no - skipped (the SARIF upload needs code scanning) |
| `analysis.yml` | nightly, on `develop`: `clang-tidy`, MSVC `/analyze` and a Clang AddressSanitizer + UBSan build and test; no required checks | yes (the SARIF upload is skipped) |
| `release.yml` | on a `v*` tag: Release packages for Windows, Linux and macOS, the iOS build for TestFlight when `SIGN_IOS_UPLOAD` is true and, when its signing secrets are set, the signed Android APK and AAB, source archive and SBOM, then the shared publish job (checksums, GPG signatures, attestations, a GitHub Release, `main`); by hand or weekly: the packages without publishing ([Releasing](releasing.md)) | yes (the build, test and signing steps; publishing needs a tag; the iOS job needs the Apple secrets, the Android job its own four) |
| `android-build.yml` | the debug-signed Android APK, built and looked inside, only when what Android reads changes; no secret, not required ([Android](#android)) | yes |
| `ios-build.yml` | an unsigned compile of the application for an iPhone/iPad, only when what iOS reads changes; no secret, not required ([iOS](#ios)) | yes |
| `web-build.yml` | the web application (WebAssembly) built, looked inside and started in a headless Chrome, only when what the web build reads changes; no secret, not required ([Web](#web)) | yes |
| `docs.yml` | the product's part of the company website: on a pull request that touches it, the pages built and checked and a preview; on a push to `site`, the pages and the web version of the game, deployed to iainchesworthlabs.com ([The website](#the-website)) | yes (the build; deploying needs the AWS secrets) |
| `site-release.yml` | by hand only: a site release, which puts the current site files of `develop` on `site` with no approval, after the page checks ([Publishing the site between releases](#publishing-the-site-between-releases)) | no |
| `dev-docs.yml` | `mkdocs build --strict` of the developer documentation, and its publication to GitHub Pages on every push to `main` that changes the docs ([Documentation site](#documentation-site)) | yes (the build; the publication needs Pages) |
| `release-tooling.yml` | lints the workflows (actionlint, ShellCheck) and self-tests the release scripts with a throw-away key; only when those files change (anything under `.github/`, `tools/release`, `tools/package`, a platform's `packaging/`, `tests/package`, the packaging CMake, the version files) | yes |
| `codeql.yml` | nightly CodeQL static analysis of the C++, a call of the shared `codeql.yml` of icl-common-infra | no - skipped |
| `dependency-review.yml` | fails a PR that adds a moderate-or-worse vulnerable dependency | no - skipped |
| `scorecard.yml` | OpenSSF Scorecard score and badge: on a push to `main`, weekly (Monday 04:00 UTC) and when branch protection changes | no - skipped |
| `zizmor.yml` | static analysis of the workflows and composite actions (zizmor, from `icl-common-infra`); fails on medium severity and above; on a pull request that touches `.github/` and nightly; not required | yes |
| `strip-footers.yml` | removes the attribution footer that a tool adds to a pull request body, an issue, a comment or a review, just after the text is saved; the shared workflow of `icl-common-infra` ([Commit and PR text policy](#commit-and-pr-text-policy)); not required | yes |
| `dependabot-auto-merge.yml` | enables auto-merge on Dependabot's non-major updates of Actions and CI tooling, using the Dependabot secret `MERGE_QUEUE_TOKEN`; vcpkg and major updates stay for a person | no |
| Dependabot (`.github/dependabot.yml`) | Actions pins, the pinned CI tooling, the vcpkg baseline | yes |

Every workflow declares `permissions: {}` at the top and gives each job only
what it names; every checkout sets `persist-credentials: false`; every
third-party action is pinned to a full commit SHA with its version in a
trailing comment; pull request data reaches scripts through `env:`, never by
interpolating `${{ }}` into a shell.

### Public-only workflows

`codeql.yml`, `dependency-review.yml` and `scorecard.yml` need a public
repository (or a paid plan). Each of their jobs carries
`if: ${{ !github.event.repository.private }}`, so they run now that the
repository is public and would be **skipped, not red**, if it were ever made
private again. `Scan dependency diff` is staged into the required checks after
its first report (see the staging table in
[Branch protection](branch-protection.md)).

The MSVC analyzer in `analysis.yml` runs on a private copy too; only its
`upload-sarif` step is skipped there, because uploading to code scanning needs a
public repository (or a paid plan), so its findings stay in the job log.

### Time limits

Every job has a `timeout-minutes`, so a hung step cannot hold a runner for
GitHub's default. The limits, by workflow:

| Workflow | Job (display name) | Limit, minutes |
| --- | --- | --- |
| `ci.yml` | `clang-format`, `platform-isolation` | 10 each |
| `ci.yml` | `Plan build legs` | 5 |
| `ci.yml` | the build-and-test legs: `Windows (MSVC)`, `Linux (GCC)`, `macOS (AppleClang)` and the dispatch-only profiling legs | **75** |
| `ci.yml` | `Performance (Linux, GCC)`, `Coverage (Linux, GCC)`, `ThreadSanitizer (Linux, Clang)` | 45 each |
| `ci.yml` | `Package (Windows, Release)` | 60 |
| `analysis.yml` | `clang-tidy` / `MSVC /analyze` / `Sanitizers (Linux, Clang)` | 30 / 60 / 45 |
| `codeql.yml` | `CodeQL / Analyze (cpp)` (the shared workflow's job) | 90 |
| `release.yml` | `Prepare the release` / the four `Build ...` legs / `Build the iOS App Store IPA for TestFlight` / `Build the signed Android packages` | 10 / 90 / 120 / 120 |
| `release.yml` | `SBOM, checksums and signatures` / `Attest provenance and SBOM` / `Publish the release` | 20 / 10 / 20 |
| `ios-build.yml` | `iOS (device, unsigned compile)` | 90 |
| `android-build.yml` | `Android (arm64-v8a, debug-signed APK)` | 90 |
| `web-build.yml` | `Web (WebAssembly, one thread)` | 60 |
| `docs.yml` | `Build site` / `Get the released game` / `Build site for the domain` | 15 / 10 / 20 |
| `dev-docs.yml` | `Build the documentation (strict)`, `Publish to GitHub Pages` | 20 / 10 (the shared workflow's) |
| `release-tooling.yml` | `Lint the workflows and release scripts` / `Release tooling self-test` | 10 / 15 |
| `scorecard.yml` | `Analyze` | 15 |
| `zizmor.yml` / `dependabot-auto-merge.yml` | `zizmor` / `Enable auto-merge` | 15 / 5 (the shared workflows') |
| `strip-footers.yml` | `Strip the footer` | 5 (the shared workflow's) |
| `dependency-review.yml` | `Scan dependency diff` | 10 |

The 75 minutes of the build-and-test legs is the Windows leg's: it builds the
application with the sanitizers on and then runs about a
thousand tests, which takes about 40 minutes on a hosted runner; 45 minutes once
cancelled it in its last step.

Every `ctest` call in `ci.yml` also has `--timeout 900`, the default for a test
that sets none of its own, so one hung test fails within 15 minutes and is
named in the log, not found after the job limit.

## The jobs in `ci.yml`

The required checks are `CI Status` and `Scan dependency diff`. The other
job names are free to change, as `CI Status` waits for them by job id.

| Job (display name) | Runs on | What a green run proves |
| --- | --- | --- |
| `Policy` | ubuntu-24.04 | The shared static checks from `icl-common-infra` (`policy.yml`): branch name, commit and pull request text, preprocessor policy where a baseline exists, action pinning, the changelog fragment, the vcpkg baseline and REUSE where `REUSE.toml` exists. It runs every check even after one fails and lists them all. Not run by a manual dispatch. |
| `Vendored CMake modules` | ubuntu-24.04 | `cmake/icl/` is the copy of the modules in `icl-common-infra` at the commit `ci.yml` pins (`cmake/icl/SOURCE` names it). A bump of the pin fails here until `python3 tools/ci/repin.py --infra ../icl-common-infra --version vX.Y.Z` has been run. Not run by a manual dispatch. |
| `clang-format` | ubuntu-24.04 | Every `.cpp`/`.hpp` (and sibling extensions) under `libs/`, `apps/` and `tests/` is exactly what the repository's `.clang-format` produces, with one pinned clang-format release (`.github/requirements/lint.txt`). Any difference fails; the log names file and line. |
| `platform-isolation` | ubuntu-24.04 | `tools/checks/check_platform_isolation.ps1`: no preprocessor conditional, no OS header or OS-querying API outside `libs/platforms/`, no OS test in CMake outside the selector, no `#define`, every platform source wired. Fast, and deliberately not behind the build legs. |
| `Plan build legs` | ubuntu-24.04 | `tools/ci/plan.py` (its tests run first) reads the changed paths with the shared `plan_gate.py` and `.github/ci/plan.json` and decides which of the jobs below run ([What runs when](#what-runs-when)). An unknown leg name in a manual run fails here, with the list. The build, coverage, performance, package and TSan jobs wait for it. |
| `Windows (MSVC)` | windows-2025-vs2026 | Preset `windows-msvc-debug` configures, builds warning-free (`/W4 /WX`) with ASan, and all of ctest passes (one test per core on every leg; the cases that need the machine alone are `RUN_SERIAL`). Its objects come from a compiler cache ([below](#the-compiler-cache-windows)). The leg also builds the Qt application and the scene prototype, runs the application's offscreen smoke, and packages its Debug build as a **development** ZIP whose contents and packaged programs it verifies (the `snapandspell-windows-x64-debug-dev` artifact: Tracy and the ASan runtime are in it by design; the package that ships is the `Package (Windows, Release)` job's). |
| `Linux (GCC)` | ubuntu-26.04 | Preset `linux-gcc-debug`: GCC 16 (`setup-gcc`; a pre-release snapshot until Ubuntu packages the release, which counts as meeting the floor) builds warning-free (`-Wall -Wextra -Wpedantic -Werror ...`) with ASan and UBSan, and all of ctest passes. The library, platform layer, CLI and scanner are built, not the Qt application (`-DSNS_BUILD_APP=OFF`). |
| `macOS (AppleClang)` | macos-26 (Apple silicon) | Preset `macos-clang-debug`: AppleClang from Xcode builds warning-free with ASan and UBSan, and all of ctest passes. As on Linux, without the Qt application. |
| `Coverage (Linux, GCC)` | ubuntu-26.04 | Preset `linux-gcc-coverage` builds and runs the unit, integration and system tiers, and gcovr reads the library, scanner, platform layer and command line. `coverage_gate.py` (from `icl-common-infra`) **fails the job below a component's floor** in `tools/coverage-floors.json`, or for a file in no component; the table is in the job summary and the HTML and JSON are the `coverage-report` artifact ([Testing](testing.md#coverage)). |
| `Performance (Linux, GCC)` | ubuntu-26.04 | Preset `linux-gcc-release` (the one push leg that builds and tests a Release preset; `-DSNS_BUILD_APP=OFF`) builds warning-free and passes all of ctest, which in an optimised build includes the [work budgets](testing.md#performance-tests): visits, words and trie nodes over a fixed corpus, and a digest of every solution. The wall-time checks (`ctest --preset linux-gcc-perf`) run only in a manual run. In the merge queue and on a push; `CI Status` holds the run to it when the plan asked for it. |
| `Package (Windows, Release)` | windows-2025-vs2026 | Preset `windows-msvc-release` (the Qt application on, tests off, Tracy and the sanitizers off, the same Qt kit as the Windows leg) builds, then `tools/package/check_package.ps1` makes the ZIP and proves it carries no `TracyClient`, AddressSanitizer runtime or `.pdb`, unpacks it, solves a board with the packaged `sns-cli` and runs the packaged window's offscreen smoke, and `tools/release/check_release_build.ps1` checks the cache and the package. The ZIP and `SHA256SUMS` are the `snapandspell-windows-x64` artifact (14 days). It is the proof, in the merge queue and on a push, that a Release package is clean. |
| `ThreadSanitizer (Linux, Clang)` | ubuntu-26.04 | Preset `linux-clang-tsan` (`-O1`, Tracy off, the Qt application not built) builds the solver, the scanner and the command line and runs their unit, integration and system tests with `halt_on_error` and the suppressions in `tools/sanitizers/tsan.supp`. The image's Clang and its sanitizer runtime are used, as in `analysis.yml`. In the merge queue and on a push. |
| `Fuzz regression (Linux, Clang)` | ubuntu-26.04 | Preset `linux-fuzz` (Clang, libFuzzer, AddressSanitizer and UBSan, the libraries and the harnesses only) builds the harnesses of `libs/core/fuzz` and `libs/scan/fuzz` and `ctest --preset linux-fuzz` replays each over its seed corpus and the inputs that once crashed it, in seconds. In every pull request that builds, the merge queue and on a push. |
| `Update the quality history` | ubuntu-24.04 | Only on a push to `develop`, after `Coverage (Linux, GCC)` passed: writes the coverage badges and trend to the `quality-history` branch ([Quality history](#quality-history)). Not part of `CI Status`. |
| `CI Status` | ubuntu-24.04 | The aggregate of every job above. It fails when any of them failed, was cancelled, or was skipped although the plan asked for it, or has no result at all although the plan asked for it (a job that never got a runner). The rulesets require this job in place of the legs by name. A manual dispatch skips it. |

### What runs when

`Plan build legs` chooses from the event and the changed paths. `Policy`,
`Vendored CMake modules`, `clang-format` and `platform-isolation` always run,
drafts included.

| Event | Build and test | Also |
| --- | --- | --- |
| Draft pull request | none | |
| Pull request that changes only documentation, the changelog fragments, issue and PR templates, or files no build reads (`CODEOWNERS`, `dependabot.yml`, `REUSE.toml`, the hooks) | none | |
| Pull request that changes anything else | Linux (GCC) | Coverage, fuzz regression |
| Pull request with the `deep` label | all three desktop legs | Coverage, fuzz regression, performance, package, TSan |
| Merge queue entry, same rule for what changed | Linux and Windows; macOS too when the change touches `libs/platforms`, `cmake/`, the top-level CMake and manifest files or the workflows | Coverage, fuzz regression, performance, package, TSan |
| Push to `develop` or `main`, same rule | all three desktop legs | Coverage, fuzz regression, performance, package, TSan |
| Manual run | the legs named in `legs` (default `all`) | `tsan` and `fuzz` are leg names; the profiling legs run only by name |

A path that `.github/ci/plan.json` does not list, a diff that cannot be read
and a change to the workflows or `tools/ci` all count as "can alter the build".
Run `gh workflow run ci.yml --ref <branch>` (or add the `deep` label) before
queueing a change to threads, the standard library, platform code or CMake, so
the Windows and macOS legs are not first seen in the queue. A pull request
marked ready runs again with the full pull request rule.

What a build-and-test leg's ctest contains: the four tiers of
[Testing](testing.md#the-tiers) - the unit suite, the integration suite (the
scanner on every leg; the window's model and the Quick Test suites where Qt is
built), the system suite (`system.cli.*` runs `sns-cli` itself and
`system.install` runs `cmake --install` into a throw-away prefix and executes
the installed solver on every leg; `system.app.*` runs the application's
start-up where the window is built) - and the repository checks, which carry
the `quality` label:

- `platform.fragments`: every platform fragment satisfies the platform
  contract, on whichever host this is, including that every interface header in
  `libs/platforms/interfaces` has an implementation in the fragment's sources.
- `platform.web`: the web target held together (files only, so on every host): the
  persistent directory has one name in the fragment, the boot script and `paths_web.cpp`; every
  QML module the application imports is named in `qml_plugins_web.cpp` and linked by the
  fragment (the web build turns Qt's import scan off); the `web-*` presets and the
  Emscripten and Qt kit pins agree with `web-build.yml`; and the fragment names the
  single-threaded kit, the 2D scene and no Quick 3D. Run against changes made on purpose to
  each of those, it names the one that is wrong.
- `platform.isolation`: the same script as the `platform-isolation` job; it
  needs `pwsh`, which every hosted image has.
- `profiling.shipped_presets` (no preset that ships has Tracy in it),
  `profiling.zone_names`, and `profiling.tracy_portable` (the repository's
  Tracy port passes `NO_ISA_EXTENSIONS`, so a cached Tracy tool runs on every
  runner: [The vcpkg binary cache](#the-vcpkg-binary-cache)).
- `profiling.perf_budgets_ran`: an optimised leg really ran the performance
  tier's work cases. They skip themselves in a Debug build, so the Debug legs
  prove only that the tier compiles on all three compilers; the `Performance`
  leg runs it.
- `analysis.config`: the nightly `analysis.yml` presets exist with their
  settings, and the CodeQL workflow is nightly.
- `toolchain.versions`: `ci.yml` and `analysis.yml` pin the CMake and Ninja of
  `.github/toolchain-versions.json`, `ci.yml` installs Qt as it says,
  `analysis.txt` pins its clang-tidy, and the vcpkg pins agree ([What CI
  pins](#what-ci-pins)). `toolchain.version` (with its
  self-test): `project(VERSION)`, `vcpkg.json` and the newest `CHANGELOG.md`
  release are one number.
- `notices.sections` (the generated third-party notices state every section a
  package must), `package.config` (CPack names this project, and the install
  rules carry the programs the build makes, their data and the notices),
  `privacy.sources`, `parent.wording` and `requirements.matrix` (each with a
  self-test of its own; the last holds [the requirements
  matrix](requirements.md) to the tests that exist).
- `data.sounds` (the checked-in WAVs are what
  `tools/design/make_sounds.py` writes; needs Python 3), `data.dice`, `data.wordlists`,
  `data.phonics` and its checker, and the phonics review gate.
- `release.tooling`: `tests/package/test_release_tools.sh`, the tag checks, the
  signing and verification with a throw-away key and the SBOM, and that
  `release.yml` and the iOS workflow keep the toolchain pins. It needs bash,
  gpg, jq, git and `pwsh`, and reports itself skipped (exit 77) without them;
  `release-tooling.yml` runs it where they are.

Two system cases, `profiling.trace_cli` and `profiling.trace_app`, run the
programs with Tracy's capture tool attached and read the trace
([Profiling](profiling.md)). They need a build with Tracy and its tools, which
every Debug leg has, and report themselves skipped otherwise; a capture tool
that will not run on the machine is a failure that says so.

The **Windows leg**, the one that builds the Qt application, also runs its
smoke mode after ctest (`SnapAndSpell.exe --smoke 60`, offscreen with the
OpenGL RHI backend): the window, its screens and the game start up and present
frames, and the run fails if they do not (docs/profiling.md, "The smoke mode").
The window may present no frame offscreen, so this is the start-up path and the 2D graph;
the frame budget is a desktop check.

It also **takes a picture of every screen** (`cmake --build --target sns_screenshots`, offscreen;
docs/testing.md, "Screenshots") and keeps the PNG files for 14 days as the run's `screenshots`
artifact, so a change to the look can be seen from the pull request. The step never fails the leg.

That leg then **packages what it built** and proves the package is usable:
`tools/package/check_package.ps1` (docs/building.md, "Checking a package") runs
`cpack -G ZIP`, checks the archive carries the two programs, Qt's DLLs, plugins
and QML modules (the multimedia plugin and
`qml/QtMultimedia` the camera's live view needs), the dictionary, the dice, `NOTICES.txt` and
`LICENSE.txt`, writes `SHA256SUMS`, unpacks it, solves a board with the packaged
`sns-cli` and its installed dictionary, and runs the packaged
`SnapAndSpell --smoke 10` offscreen. The ZIP and `SHA256SUMS` are uploaded
as the `snapandspell-windows-x64-debug-dev` artifact. This is the Debug
build, so the package is a development one with `TracyClient.dll` and the ASan
runtime in it, and the script tells CPack so (`-ForbidTracy Auto`; CPack refuses
a Tracy build otherwise, [Building](building.md#packaging)). The package that
ships is the Release one, checked by `Package (Windows, Release)`. The script is
the same one a developer runs, so a broken install rule is red here on every
push rather than at release time.

That leg also carries the **interface's languages**: each of the eight
catalogues is checked for completeness, the QML screens are loaded in all eight
(including Hebrew and Yiddish, with the layout mirrored), the glyph check runs
on the platform's fonts, and `i18n.catalogues` regenerates the catalogues with
the kit's `lupdate` and fails when a checked-in one differs. The last is the
drift gate: a `qsTr()` added without regenerating `apps/app/translations/*.ts` is a red leg, not
a silent untranslated string. It is a ctest, so it skips itself (exit 4) on a
machine without Qt's Linguist tools, but the Windows leg installs them (below).

The same leg runs **the interactive QML at run time**: the `quick.*` suites, one per `apps/app/ui-tests/tst_*.qml`
([Testing](testing.md#the-interactive-qml-qt-quick-test)), start
`sns_quick_tests` once each under `QT_QPA_PLATFORM=offscreen`, with Qt's
software renderer and no display, and a Qt warning fails the suite. They are
ordinary ctest entries (label `gui`), so they are part of the leg's `ctest`
like every other test: there is nothing extra to run. Their target's
`windeployqt` step deploys the `QtTest` QML module and the modules the suites
import beside the binary, as the application's own deploy does for its screens.

### Quality history

On every push to `develop` the `Update the quality history` job of `ci.yml` writes the figures of the
coverage job that just ran to the `quality-history` branch (standard decision D11), using the gcovr
report the job uploaded as `coverage-report` and `coverage_gate.py` from icl-common-infra to measure it,
so a badge and the gate are the same arithmetic. `tools/ci/quality_history.py` writes:

| File | What it is |
| --- | --- |
| `coverage-line.json`, `coverage-branch.json` | shields.io endpoint badges (statements and branches of all the components in `tools/coverage-floors.json`); the README shows them with `https://img.shields.io/endpoint?url=...` |
| `coverage.json` | the latest figures, overall and for each component, with the commit and the date |
| `history.jsonl` | one line a commit, newest last, the last 500 kept |

The branch is created by the first run and nobody edits it by hand. It is a branch name the
`branch-names` ruleset allows and no other ruleset covers, which is why the job's `GITHUB_TOKEN` (the one
`contents: write` in the file) can push it. The job is not part of `CI Status` and not a required check:
a failure leaves the badges a commit behind. Performance figures are not on the branch yet. The script is
this repository's; it takes the gate as an argument so that it can move to icl-common-infra when a second
repository wants it.

### Toolchain choices

- **No compiler install.** The code needs `<expected>` and `<format>`, which
  libstdc++ has from GCC 13 and Apple's libc++ has in current Xcode, so each
  leg uses the compiler its image ships. The `Show the toolchain` step puts
  the exact version in the log.
- **Debug presets.** The three build-and-test legs build the Debug presets
  because they carry the sanitizers (and Tracy, which a Debug build has on by
  default: [Profiling](profiling.md)). Release builds come from the
  `Performance` leg (Linux, GCC), `Package (Windows, Release)` and `release.yml`;
  a Release-only warning on macOS (`-Wnull-dereference`, for one) would first
  show up in a release rehearsal or locally.
- **Qt on the Windows leg.** The Windows leg installs the prebuilt Qt 6.12.0
  kit with `jurplel/install-qt-action` (pinned to v4.5.0 by commit SHA) and
configures with `-DSNS_BUILD_APP=ON`, so the
  Qt Quick application, the app tests, the `quick.*`
  suites, `i18n.catalogues`, `app.qml_lint` and `quick.lint` all run on
every push. The install names the modules `qtshadertools qtmultimedia qtsensors
  qtspeech` (see `aqt list-qt windows desktop --modules 6.12.0
  win64_msvc2022_64`): the shader tools are a module of their own
  in the 6.12 repository (Qt Multimedia builds with them); the
  base kit itself carries `lupdate`, `lrelease` and Qt Linguist (from 6.12
  `qttools` is an archive of the base package, and naming it as a module makes
  aqtinstall fail), and the modules are the application's sound, camera, motion and speech, so this is
  the leg that proves the real engines rather than their silent variants. The
  action's `aqtsource` input installs aqtinstall from a git commit rather than
  from PyPI, because Qt split the Windows repository per architecture from 6.11
  (`qt6_6120/qt6_6120_msvc2022_64/` instead of `qt6_6120/qt6_6120/`) and
  aqtinstall 3.3.0 — the last PyPI release — cannot read it: every 6.12.0
  install on Windows failed with "Failed to locate XML data" on a doubled
  `qt6_6120/qt6_6120/Updates.xml` path. aqtinstall PR #1000 fixed that on master
  and no release has carried it since, so the pin is the master commit that was
  installed and verified (2026-10-13, the same one the sibling `iclforge`
  project uses). Drop the key, which makes the action fall back to PyPI, once a
  release newer than 3.3.0 includes the fix. `cache: true` keeps the kit
  between runs. `Package (Windows, Release)` installs the same kit. The other push
  legs build the library, platform layer, CLI and scanner alone
  (`-DSNS_BUILD_APP=OFF`) and install no Qt: the desktop application has been
  built only on Windows. `release.yml` installs the Linux and macOS kits
  (`qt.kits` in `.github/toolchain-versions.json`) for its first builds of it
  there, and the iOS jobs install Qt's iOS kit; of those only the unsigned iOS
  compile has run ([Releasing](releasing.md#not-verified-until-it-runs-on-github)).
  `QT_QPA_PLATFORM=offscreen` lets the screens run on a runner with no display.
- **The feedback and camera modules are optional.** `apps/app/src` finds Multimedia,
  Sensors and TextToSpeech with `OPTIONAL_COMPONENTS` and selects a silent
  backend for a missing one (the variant pattern), so a contributor's kit still
  configures and builds; the camera uses the same choice, with a `camera-none`
  backend when Multimedia is missing. The Windows CI leg installs them on
  purpose, so the package check can expect `Qt6Multimedia.dll`,
  `Qt6Sensors.dll` and `Qt6TextToSpeech.dll` beside the window, and the camera's
  `plugins/multimedia` and `qml/QtMultimedia` in its package.
- **A compiler cache on the two Windows MSVC jobs** ([The compiler
  cache](#the-compiler-cache-windows)).
- **CMake 4.4.2 and Ninja 1.13.2** from `lukka/get-cmake`; the same pins the
  sibling projects use.
- **One place for the pins.** `.github/toolchain-versions.json` lists CMake,
  Ninja, clang-tidy, the Qt version, architecture, modules, the `install-qt-action` pin and
  the `aqtsource` commit, and names the vcpkg pin file. The workflows are held
  to it: the `toolchain.versions` ctest fails if a workflow pins another version,
  if the `install-qt-action` step stops naming the file's action, version,
  architecture, modules or aqtsource, if it stops asking for `cache: true`, if
  the old PyPI `aqtinstall==` line comes back, or if `vcpkg.json`'s
  `builtin-baseline` is not the commit in `cmake/vcpkg-commit.txt`. The two
  vcpkg pins move together ([The vcpkg binary cache](#the-vcpkg-binary-cache)).
  The file also names a Qt kit per host (`qt.kits`: `win64_msvc2022_64` on
  Windows, `linux_gcc_64`, `clang_64` on macOS, and the iOS kit with its macOS
  host kit); `toolchain.versions` reads `ci.yml` and `analysis.yml`, and
  `release.tooling` (`tests/package/test_release_tools.sh`) holds `release.yml`,
  `ios-build.yml` and their kits to the same file.
- **Local composite actions are referenced as `./.github/actions/...`.** The
  sibling projects use the `$/.github/actions/...` form (resolved against the
  workflow's own commit, runner 2.336.0 or newer); `./` works on every runner
  and is understood by actionlint. Every job that uses one checks the
  repository out first.

### Running some legs by hand

A push, pull request or queue run always runs every leg. A manual dispatch can
name just the ones it needs - useful in a fork or private copy, where hosted
minutes are limited and macOS minutes are billed at a multiple:

```sh
gh workflow run ci.yml --ref <branch> -f legs=macos
gh workflow run ci.yml --ref <branch> -f legs=clang-format,linux
```

`legs` is comma-separated with no spaces: `clang-format`, `platform-isolation`,
`windows`, `linux`, `macos`, `coverage`, `perf`, `package` (`Package (Windows,
Release)`), or `all` (the default).
Three more legs exist only for a dispatch and are **not** part of `all`: the
profiling builds (`windows-msvc-profiling`, `linux-gcc-profiling`,
`macos-clang-profiling`: RelWithDebInfo with Tracy, [Profiling](profiling.md)),
named `profiling-windows`, `profiling-linux` and `profiling-macos`, or
`profiling` for all three. They configure, build warning-free against the real
Tracy headers, and run all of ctest, which includes the test that the real
variant of `sns/profiling.hpp` is the one in use. A push does not pay for them
as well as for the debug legs, which build Tracy by default (a Debug build is
instrumented: [Profiling](profiling.md)): the client opens a network port, and
vcpkg builds Tracy's tools for the host in every Linux leg (there that is a
chain of ports that needs autoconf and Python's venv). An unknown name fails
the run rather than running nothing. Jobs of a dispatched run are named
`dispatch - <leg>`, deliberately not the names of the required checks: a run
that skips legs would otherwise report "skipped" (which counts as a pass)
under a required check's name on the branch's head commit.

A branch other than `main` and `develop` gets no CI from a push; open a pull
request, or dispatch the workflow on it.

A dispatch on a branch is **cold**: an Actions cache is readable from its own
ref, a pull request's base branch and the default branch (`main`), and a
dispatched run is none of the last two, so its first run installs Qt from the
network, builds Tracy's tools and compiles every object. Its second run on the
same branch restores what the first one saved, so to time a change, dispatch
twice and read the second (the numbers in "Where the time goes" are such pairs).
A merge-queue entry is cold in the same way (below).

### Where the time goes

Measured from the Actions API on the runs of 2026-10-20 and 21 (every job's and
every step's start and end), and again on this change's own runs. Minutes.

**A pull request run** is its longest leg plus the wait for runners. The legs,
before the speed-up (serial ctest, no compiler cache; the Windows numbers
include the vcpkg cache and Qt cache hits):

| Job | Run time | Where it went |
| --- | --- | --- |
| `Windows (MSVC)` | 31 to 59 | Qt 0.7, Configure 0.6-1.3 (warm; 14-19 cold), **Build 6.7-16**, **Test 21-37** (serial), smoke and package 1-2 |
| `Package (Windows, Release)` | 6.5 to 14 | Qt 0.6-1.6, **Build 4.6-10.5** |
| `macOS (AppleClang)` | 11 to 13 | Build 1, **Test 9-11** (serial) |
| `Linux (GCC)` | 10 to 13 | Build 1-1.6, **Test 8-11** (serial) |
| `Coverage`, `Performance` | 2 to 4 | unit tier 1.5, Test 1.2 |
| `clang-format`, `platform-isolation`, `Plan build legs` | under 0.3 | |

and after (the second dispatch of the branch, `legs=all`, so with the caches a
pull request restores from develop; all 1129 tests of the Windows leg and all
767 of the Linux and macOS legs pass):

| Job | Run time | Build | Test |
| --- | --- | --- | --- |
| `Windows (MSVC)` | 24.2, on the slower of the two hosted CPUs below | 2.1 (was 6.7-16) | 17.2 there, 8.9 on the faster CPU (was 21-37 serial; the `-j` is the previous change's) |
| `Package (Windows, Release)` | 3.7 (was 6.5-14) | 1.0 (was 4.6-10.5) | none built |
| `Linux (GCC)` | 5.1 (was 10-13) | 1.1 | 3.4 (was 8-11) |
| `macOS (AppleClang)` | 4.8 (was 11-13) | 0.6 | 3.5 (was 9-11) |
| `Coverage (Linux, GCC)` | 2.1 | 1.2 | unit tier 0.3 (was 1.5) |
| `Performance (Linux, GCC)` | 3.4 | 1.1 | 0.9 (was 1.2) |

The Windows leg on the faster CPU, with every cache cold, was 27.7 minutes
(Configure 5.5, Build 10.1, Test 8.9); with the Configure and the Build of the
warm run it would be about 15.

**Hosted runners are not uniform.** The same Windows step took half as long on
one run as on the next: two runner image builds (with two MSVC builds) and two
CPU models (an EPYC 9V45 and an EPYC 7763) were handed out at the same time. The
1129 tests took 532 s on the first and 1030 s on the other, and a cold build 10.1
and 17.8 minutes. Compare runs by their `Total Test time` and by the CPU the job
printed, not by the job's total. A cache made under one compiler is not a hit
under the other (vcpkg's ABI hash and ccache both include the compiler), so a
change of image costs one cold run on it.

**The wait for a runner is the largest number there is.** In a busy hour a job
waited a median of 10 minutes (90th percentile 41-57) before it began, for a
three-second job as much as for a build, and the longest waits were 36 to 120
minutes. The build legs used to need the `plan` job's output, so they queued
twice: on the pull request run that raised this the Windows leg started 29
minutes after the run, behind a three-second job on `ubuntu-24.04`, and the
release package job, which has no dependency, started after 1.4. They now start
at once. The pool is the account's: this workflow's own parallelism (nine jobs
and a dozen steps for a run) competes with every other run in flight.

**What a push to `develop` repeats.** Its runs queue behind each other
(`cancel-in-progress` is off, a pending run is replaced by a newer one): one
waited 122 minutes behind another that itself took 59, and two in that window
were cancelled while pending. Each is the tree the merge queue (or the pull
request) already built, plus it stores the caches pull requests restore from;
that last part now happens in the first minutes (the vcpkg archives after
Configure, ccache after Build), so the rest of the run is verification. It is
kept, because a merge made with the administrators' bypass has no queue entry
and this is then the only run of the merged commit.

**A merge-queue entry is cold.** It reads none of develop's caches ("The vcpkg
binary cache"), so it installs Qt from the network (about 2 minutes), builds
Tracy's tools (4 minutes) and compiles every object (10 to 18 minutes). The Windows
job of a cold run was 27.7 minutes on the faster CPU and 47 on the slower one.

What changed, and what each was worth:

| Change | Measured |
| --- | --- |
| ctest runs one test per core on every leg (the Windows leg's was the previous change) | Linux Test 535-640 s to 201-249; macOS 602-680 to 212-274; coverage unit tier 88 to 19; performance 71 to 56 |
| ccache on the two Windows MSVC jobs | Windows Build 567-960 s to 115-126 (448 of 480 objects hit); Release package Build 599 s (a cold ccache run: 379-391) to 58 (212 of 232 hit) |
| Tracy's tools built without link-time optimisation | cold Tracy build 13 min (3.9 min now) on the hosted Windows runner, 13 to 4.4 on a 32-core machine locally; the cold Windows Configure from 14-19 min to 5.5 |
| The build legs no longer wait for `plan` | their start moves from after the `plan` job's wait to the run's own start: 25-30 minutes in the runs that raised it, nothing on a quiet hour |

What was looked at and not done:

- **A larger runner.** The organisation is on the free plan and the API answers
  "GitHub hosted runners are not supported for this organization" (public
  repositories are free on standard runners, which are 4 vCPU and 16 GB for
  Windows and Linux; larger ones need a paid plan and are billed per minute).
  The organisation's self-hosted runner groups are not used: on a public
  repository they would run code from pull requests.
- **Splitting the Windows suite across two runners.** Each shard would need
  Qt, the vcpkg archives, a configure and a build of its own (about 5 minutes
  warm) before it could run half of an 9-17 minute test step, and a build tree
  is too big to hand over as an artifact; there is nothing to gain, and two
  more jobs queue for a runner.
- **Precompiled headers and unity builds.** ccache cannot cache a compile that
  uses a precompiled header, and a unity build hides a warning's file and
  line; the 480 objects that miss on a change are, with ccache, the changed
  ones.
- **Skipping the push-to-`develop` run, or cancelling a running one.** Both
  would remove a check of the merged commit; see above.
- **Qt's archives, a blobless vcpkg clone, `apt`.** The Qt restore is 40 to 114
  seconds of the Windows job and a subset of the kit would save less than 30;
  the vcpkg clone is 11-19 seconds; `apt` is 11. None is on the critical path.
- **Defender.** Real-time protection is already off on the hosted Windows
  image, and `C:\` and `D:\` are excluded.
- **Merging the three small Ubuntu jobs.** Their names are required checks.

## Nightly analysis

Full static analysis is too slow to put in front of every push, so it runs once
a night in `analysis.yml` (02:17 UTC) and `codeql.yml` (02:47 UTC), and on
demand from the Actions tab. **None of these is a required check**: a red run is
a report for the next morning, not a blocked pull request.

| Job | Runs on | What it does |
| --- | --- | --- |
| `clang-tidy` | ubuntu-26.04 | Configures `linux-gcc-analysis` for the compile database only (Debug, no tests, no Qt application, Tracy and sanitizers off, so vcpkg installs nothing; C++ module scanning off because GCC 15's `-fdeps` flags are not clang-tidy arguments) and runs the pinned clang-tidy (`.github/requirements/analysis.txt`) over it with `.clang-tidy`'s checks and **warnings as errors**. The database is checked to be non-empty first, so a misconfigured run cannot pass with nothing analysed. |
| `MSVC /analyze` | windows-2025-vs2026 | Preset `windows-msvc-analysis` builds the library, platform layer, scanner and CLI with `/analyze /analyze:external- /W4 /WX`. The C6xxx findings are errors, so a finding is a red build; the SARIF each translation unit writes is merged into one log (`tools/ci/merge_sarif.py`; the upload refuses several runs in one category) and goes to **Security → Code scanning** (category `msvc-analyze`). |
| `Sanitizers (Linux, Clang)` | ubuntu-26.04 | Preset `linux-clang-debug`: the image's `clang++` builds the tree with AddressSanitizer and UBSan, and the whole ctest suite runs under them. The push legs cover GCC, AppleClang and MSVC; this is the nightly Clang build. |
| `CodeQL / Analyze (cpp)` | ubuntu-26.04 | `codeql.yml` calls the shared CodeQL workflow of icl-common-infra with the `security-extended` query suite over the lean library/platform/CLI build (`linux-gcc-analysis`) and uploads to code scanning. The calling job grants `security-events: write`, `contents: read`, `actions: read` and `issues: write`; a run that is short of one does not start. A failed analysis opens or updates one `nightly-analysis` issue. Public-only, as above. |

The push legs already run ASan and UBSan: `linux-gcc-debug` (GCC),
`macos-clang-debug` (AppleClang) and `windows-msvc-debug` (MSVC's ASan). The
nightly Clang leg is the fourth compiler, and the one that gives Clang's
sanitizer runtimes the whole ctest suite without waiting for a push.

### Known vulnerabilities

`osv-scanner.yml` calls the reusable workflow of `google/osv-scanner-action` (pinned to a commit, as every
action is) over `-r ./` each night, and on a dispatch of any branch. It reads what OSV-Scanner knows how to
read: the pinned Python tools of the CI jobs, each file of `.github/requirements/` named in the workflow
(the scanner only recognises a file called `requirements.txt` by itself, so a new file has to be added to
`scan-args`), and any lockfile that is added.
**vcpkg manifests are not a format it reads**, so the C++ dependencies are covered by
`dependency-review.yml` on a pull request that changes them (a moderate or worse advisory blocks the pull
request), and by the SBOM of a release. A finding fails the run, is uploaded to Security, Code scanning
as SARIF, and on the schedule opens or updates the `nightly-analysis` issue. It is not a required check.
To silence a finding that does not apply, dismiss the alert with a reason; to fix one, bump the pin.

### Running the same analysis locally

```sh
# clang-tidy: the pinned wheel and the compile database
pip install -r .github/requirements/analysis.txt
cmake --preset linux-gcc-analysis
run-clang-tidy.py -p build/linux-gcc-analysis -config-file "$PWD/.clang-tidy" \
  -warnings-as-errors '*'

# MSVC's analyzer: the SARIF is written beside the objects
cmake --preset windows-msvc-analysis
cmake --build --preset windows-msvc-analysis

# Clang with AddressSanitizer and UBSan
cmake --preset linux-clang-debug
cmake --build --preset linux-clang-debug
ctest --preset linux-clang-debug
```

`.clang-tidy` is deliberately explicit about the checks it does **not** run:
the new bounds checks, designated initializers, extra arithmetic parentheses,
ranges rewrites, the easily-swapped-parameter check and the enum-size suggestion
are disabled with the reason beside each in the file. The gate is the rest of
`bugprone-*`, `cppcoreguidelines-*`, `modernize-*`, `performance-*`,
`readability-*` and `clang-analyzer-*`, with warnings as errors. The pinned
version is the one the disabled list was written for; Dependabot's bump is the
moment to re-read it.

A scheduled run, and the workflow it runs, is read from the default branch,
`develop`. `MSVC /analyze` uploads to code scanning with `ref` and the
checked-out `sha`, so its alerts belong to the code that was analysed; CodeQL
needs neither, because the default branch is `develop` and its scheduled run
analyses `develop`'s own commit. To analyse another branch, dispatch `analysis.yml` or `codeql.yml` on
it from the Actions tab.

Every Debug preset has Tracy on, so a Debug configure on Linux has vcpkg build
Tracy's tools for the host, which needs autotools. The composite action
`.github/actions/linux-tracy-tools` installs them: `ci.yml`'s Linux leg and the
nightly `Sanitizers (Linux, Clang)` job (`linux-clang-debug` is a Debug preset) use
it before Configure. The action is one `apt-get install`; the tools it makes
buildable are cached by the vcpkg binary cache, and built without ISA extensions
([The vcpkg binary cache](#the-vcpkg-binary-cache)). `Performance`, `Coverage`,
`Package (Windows, Release)`, `clang-tidy` and CodeQL do not need it: they
configure presets with Tracy off (`linux-gcc-release`, `linux-gcc-coverage`,
`windows-msvc-release`, `linux-gcc-analysis`), so there is nothing to install or
to cache (the shared CodeQL workflow configures under the tracer, which costs nothing
with Tracy off).

## Releases

`release.yml` builds and packages on a `v*` tag, and the shared release workflow of
`icl-common-infra` signs, attests and publishes. How to cut a release, what it holds, the one-time set-up, how
to check a download and what turns a run red are in [Releasing](releasing.md). The two sections that follow are
the mobile builds.

### iOS

The iPhone/iPad application is distributed through **TestFlight** (decisions D1 and D11 in
[the roadmap](roadmap.md#4-decisions-that-gate-the-plan) were for a private ad-hoc build; this repository is public, and an
ad-hoc IPA carries the identifiers of its devices, so it is TestFlight now). Installing it, the owner's set-up and renewing the
signing are in [Installing on an iPhone or iPad](ios-install.md). Here is how it is built.

**What is in the tree.** A platform section, `libs/platforms/ios/` (`platform.cmake`,
its paths implementation, `packaging/Info.plist.in`, the asset catalogue with the
icon and the launch colour, and `packaging/verify_ipa.sh`), selected by
`cmake/Platform.cmake` before `APPLE` (the one edit the isolation rules allow); and
the `ios-release` preset: Release, an Xcode project, `arm64-ios`, no tests, no
`sns-cli`, Tracy and the sanitizers off like every Release preset. The haptics are
the desktops' shared no-op and the board reader the portable one, as the roadmap
has it; nothing buzzes yet.

**Two Qt kits.** A cross build needs Qt's iOS kit (static Qt) and a desktop Qt of
the same version for the host tools it runs (`moc`, `rcc`, `qmlcachegen`, `qsb`,
`lrelease`). `jurplel/install-qt-action` with `host: mac`, `target: ios`, `arch: ios`
installs both, the second through aqtinstall's `--autodesktop` with the same
modules, and the jobs name them `QT_ROOT_DIR` (`.../Qt/6.12.0/ios`) and
`QT_HOST_PATH` (`.../Qt/6.12.0/macos`), which the preset reads. Checked with the
pinned aqtinstall (`aqt list-qt mac ios`): Qt 6.12.0 has an `ios` architecture with
the modules the application uses (`qtshadertools qtmultimedia
qtsensors qtspeech`), and the macOS desktop kit has them too. The versions are
`.github/toolchain-versions.json`'s (`qt.kits.ios`). The iOS kit is several
gigabytes, so the jobs do not cache it: a cache of that size would evict the
builds that run on every push.

**The deployment target is iOS 18.0** (`CMAKE_OSX_DEPLOYMENT_TARGET` in `ios-base`),
the minimum Qt's documentation gives for 6.12. With none set, Xcode would build for
the newest SDK and the app would refuse to install on anything older.

**`ios-build.yml`: the unsigned compile check.** `iOS (device, unsigned compile)`
configures and builds `ios-release` on `macos-26` and then looks inside the
`.app` with `verify_ipa.sh` (identifier, executable, version, icon, camera text, launch
screen, the data beside the executable, arm64, links only the system). It needs no
secret, and has run green on pull requests and on pushes to `develop` since
2026-10-21, in about a quarter of an hour. It runs on pull requests and pushes to `main`/`develop` that touch what iOS
reads (`libs/`, `apps/`, `cmake/`, `data/`, `assets/`, the root `CMakeLists.txt`,
presets and vcpkg manifest, the toolchain pins, the `vcpkg-setup` action, the workflow itself) and by hand
(`gh workflow run ios-build.yml --ref <branch>`). It is not a required check, for the
reason every path-filtered workflow here is not, and because a macOS runner is billed
at a multiple.

**`release.yml`, job `Build the iOS App Store IPA for TestFlight`.** It runs only when the repository variable
`SIGN_IOS_UPLOAD` is `true`. In order:

1. *Require the Apple secrets.* The six secrets, by name, before anything is downloaded: the organisation's
   `IOS_DIST_CERT_P12_BASE64` and `IOS_DIST_CERT_PASSWORD` (one Apple Distribution certificate signs every app of the team) and
   `APPSTORE_API_KEY_ID`, `APPSTORE_API_ISSUER_ID` and `APPSTORE_API_PRIVATE_KEY` (the App Store Connect key), which the
   organisation restricts to the repositories that build for iOS, and this repository's own `IOS_PROVISIONING_PROFILE_BASE64`.
   Any missing is a red job with one message naming them and where they come from. The team ID and the profile's name are not
   secrets: they are read out of the profile.
2. vcpkg (the presets' toolchain file chains to Qt's; the manifest has no dependency without the tests or Tracy, so nothing
   is built through it), CMake and Ninja at the pins, and the two Qt kits.
3. *Import the signing certificate and the provisioning profile*, with `icl-common-infra`'s `import-ios-signing` action
   (`docs/ios-signing.md` there) and `method: app-store`: a keychain made for the job (removed at the end, whatever happened),
   the `.p12` imported into it, the profile installed under its UUID. The profile is held to the bundle identifier
   (`com.iainchesworthlabs.snapandspell`: its App ID is `<team>.<that>`), to its expiry, and to listing **no devices**.
   Its team ID and name come out as the step's outputs. Only counts and names are printed.
4. *Configure (signed):* `cmake --preset ios-release` with `-DSNS_IOS_SIGNING_TEAM` and `-DSNS_IOS_SIGNING_PROFILE`, which sign the
   application target alone (the preset turns signing off for every other Xcode target: static libraries and Qt's resource
   targets have no bundle identifier and cannot be signed), and `-DSNS_IOS_BUILD_NUMBER`, the number of the workflow run:
   `CFBundleVersion`, which App Store Connect requires to be higher than every earlier build's for the version.
5. *Archive and export* with the `export-ios-ipa` action (`xcodebuild archive`, scheme `SnapAndSpell`, the CMake target's
   name; then `xcodebuild -exportArchive` with method `app-store`, the team, manual signing, `Apple Distribution` and the
   profile by name). The file is `SnapAndSpell-<v>-ios-appstore.ipa`.
6. *Check the IPA* with `verify_ipa.sh --signed --store --version <v> --build <n>`: as the build check, plus the signature, the
   embedded profile, that it names no devices and does not allow a debugger to attach, that it is for this bundle identifier,
   that `ITSAppUsesNonExemptEncryption` is false and that `CFBundleVersion` is the run number.
7. *Validate with Apple, and upload*, with the `upload-testflight` action (`xcrun altool` and the App Store Connect key).
   Apple's validation checks the icon, the property list, the signature and the privacy declarations of the libraries. On a
   branch, or a manual run that does not tick `upload_testflight`, it is `validate-only`: Apple's check and nothing uploaded.
   A tag, or a manual run with `upload_testflight` ticked, uploads the build; TestFlight shows it a few minutes later.
8. Remove the keychain and the profile (always), keep the IPA 7 days as the workflow artifact `ios-appstore` (an App Store IPA
   lists no devices; it is not a release file, because Publish takes only `package-*`), and write what happened to the run's
   summary.

**Why not ad hoc.** An ad-hoc IPA carries its provisioning profile, which lists the UDIDs of the devices, and neither a release
asset nor a workflow artifact is private in a public repository. So this repository has no ad-hoc path at all: no
`manifest.plist`, no `itms-services` link, no install page, no `IOS_IPA_ON_RELEASE` and no `RELEASE_WITHOUT_IOS`. A release
carries no iOS file; its notes say that the version is in TestFlight (the `Add the install notes` job, when the iOS job ran).

**The pin.** The three actions are `icl-common-infra`'s, pinned like the rest of the workflows to a tag
(`python3 tools/ci/repin.py`, which moves every reference together, `release-publish.yml` included). A rehearsal does not
run the `Publish` job, so a new version of that workflow first runs at a tag.

**When it runs.** A `v*` tag runs the job when `SIGN_IOS_UPLOAD` is `true` and skips it, with nothing said, when it is not; the
weekly rehearsal never does (it would spend a macOS runner and a signing identity every Sunday). A manual run builds it unless
its `ios` input is unticked, and `desktop` unticked leaves out the Windows, Linux and macOS packages, the source archive and
the SBOM, so the iOS (or the Android) build can be tried alone in a quarter of an hour. The `assemble` job tolerates a skipped
iOS job and refuses a failed one: a tag release is not published when iOS was asked for and failed. If iOS is broken and a
desktop release cannot wait, unset `SIGN_IOS_UPLOAD` (`gh variable delete SIGN_IOS_UPLOAD`) for that release and set it again
afterwards.

#### What iOS has and has not shown

Verified here, without a Mac: the platform fragment satisfies the contract (`platform.fragments`), the isolation check passes
with the new platform in the selector, the presets' Tracy policy (`profiling.shipped_presets`) holds for `ios-release`, the
workflow files (actionlint with ShellCheck) and the self-test of the pins (`test_release_tools.sh`: the six secrets and where
they go, the kit, SHA pins, no secret in the compile check, one bundle identifier, the camera text equal to macOS's, the
build number, the encryption key, the icon without alpha, and no ad-hoc path), `Info.plist.in` through `configure_file`, and the
documentation build. Qt 6.12.0's iOS kit and its modules exist for the pinned aqtinstall.

Verified on GitHub: by `ios-build.yml` (green on pull requests and on pushes to `develop` since 2026-10-21) the configure
(vcpkg's toolchain chaining to Qt's iOS toolchain, `arm64-ios`, `find_package(Qt6)` with the host kit), the Xcode generate, the
compile and link against the static Qt kit with the warnings as errors, and the unsigned checks of `verify_ipa.sh` on the
bundle Xcode makes; and by a rehearsal of this repository's earlier ad-hoc job (2026-10-26, run 40279691000) the keychain and
profile handling of `import-ios-signing`, the archive and the export with Xcode on `macos-26`, and the signed checks of
`verify_ipa.sh`, for an ad-hoc profile.

Not verified, because nothing has run it: **the App Store signing and export, Apple's validation, the upload, and everything
that runs on a device.** Specifically, and in the order it is likely to fail:

- the profile checks for an App Store profile (no devices) and `xcodebuild -exportArchive` with `app-store`;
- Apple's validation of the static Qt libraries' privacy declarations and of the icon (`altool --validate-app` names what is
  wrong), and the upload with the organisation's App Store Connect key;
- TestFlight accepting the build number (the run number only grows, so it should);
- the app starting on a device: the window on Metal, the shake, the camera and its permission prompt, the data directory in the
  container. **Nothing built for iOS has run on a device.**

A red `Build the iOS App Store IPA for TestFlight` job blocks a tag release when `SIGN_IOS_UPLOAD` is `true` (by design: a
release should not quietly lack the iOS build it was asked to make), which is why the rehearsal, with `upload_testflight`
unticked, comes first.

### Android

The Android application is built for tablets and phones that run Android 9 (API 28)
or later, in one architecture (arm64-v8a). Two packages come out of it: an **APK**, which
installs on a device that allows apps from outside the store, and an **AAB** (Android App
Bundle), which is what Google Play takes if a Play listing is ever made. Building it
locally is in [Building, Android](building.md#android); here is how CI and the release
make it.

**What is in the tree.** A platform section, `libs/platforms/android/` (`platform.cmake`,
the paths and fatal-error implementations, and `packaging/`: the manifest and resources
Qt packs, and `verify_apk.sh`), selected by `cmake/Platform.cmake` before `UNIX` (the NDK's
toolchain sets `UNIX` too); the presets `android-arm64-release` and
`android-arm64-debuggable`; `tools/release/new_android_keystore.sh`; and
`tests/platform/check_android.cmake`. The packaging is Qt's own: `qt_add_executable` makes
the application a shared library on Android and writes the deployment settings, and the
`apk` and `aab` targets run `androiddeployqt`, which gathers Qt's libraries, plugins and
the QML modules the application imports, and Gradle makes the package.

**Choices worth knowing.**

- *The data is unpacked, not installed beside an executable.* The word list and the dice
  are read from files by path, and nothing inside an APK is a file. `sns_platform_configure_app`
  compiles them into the application's resources, and `paths_android.cpp` lays them down
  in the application's private directory once (a file that already matches is left
  alone) and answers `executable_path()` with where an executable would be in it, which
  is how the program finds them. These are the program's own read-only files, not the
  person's data; the privacy scan (`privacy.sources`) does not name this call, and this
  paragraph is where the exception is written down.
- *The manifest asks for the camera and nothing else.* Qt's core module asks for
  `INTERNET` and storage permissions at its manifest template's permissions
  placeholder, whatever the program uses, so the manifest leaves the placeholder out;
  `tests/platform/check_android.cmake` fails if it comes back or any other permission
  appears, `verify_apk.sh` checks the finished package (the merged manifest is what a
  device sees), and the privacy scan reads the source. The camera and the accelerometer
  are optional features, so a tablet without either still installs it. Android's backup
  is off, so the store is not copied to a cloud account.
- *No Tracy.* Its client listens on the network. The Android presets set it off, which is
  why the debuggable preset is not named `*-debug`: `tests/profiling/check_presets.cmake`
  reads that name as "Tracy on".
- *No haptics.* The only engine is the Vibrator service, which has no Qt API: it means
  JNI and the `VIBRATE` permission, a second permission this build does not ask for.
  `vibrate()` answers false, as on the desktops. The camera is Qt Multimedia's
  (shared with the desktops and iOS), the shake is Qt Sensors' accelerometer.
- *The QML debugger plugins are in the package.* Qt's Android dependency rules bundle the
  whole `plugins/qmltooling` directory with any program that has a QML module (13 files:
  the TCP debug server and the profilers, which the Windows deploy
  leaves out). Excluding them through the plugin list does not work (`qt_import_plugins(...
  EXCLUDE_BY_TYPE qmltooling)` changes the list `androiddeployqt` is given and not what it
  copies) and the one way left is a replacement for Qt's `build.gradle` that tracks Qt's
  own. They are inert unless QML debugging is compiled into the program (`QT_QML_DEBUG` is
  not defined anywhere here), which has not been checked on a device. The licence is
  not the issue it might be for a desktop package (the application is GPL-3.0-or-later); the open
  question is whether a release should carry a debug server at all.
- *The platform levels:* minimum 28 (what Qt 6.12 supports), target and compile 36 (what
  Google Play requires of new apps and updates since 31 August 2026).
- *The version code* is the version (major, two digits of minor, two of patch) followed by four
  digits of build number: run 57 of version 1.0.0 is `100000057`. The release job passes
  `-DSNS_ANDROID_BUILD_NUMBER=$GITHUB_RUN_NUMBER`, so a release candidate and the release of one
  version differ and Play takes both; a build without it ends in `0000`.
  `-DSNS_ANDROID_VERSION_CODE=<n>` replaces the whole code.
- *One application id,* `com.iainchesworthlabs.snapandspell`, the iOS bundle identifier.

**The toolchain.** A Qt for Android kit (arm64-v8a) and, for the host tools a cross build
runs (`moc`, `rcc`, `qmlcachegen`, `qsb`, `androiddeployqt`), a desktop Qt of the same
version; the Android SDK (platform 36, build-tools 36.0.0); the **NDK the kit was
built with** (r27c, `27.2.12479018`: the kit's own toolchain file names it); and a JDK 17
or later for Gradle. The pins are `.github/toolchain-versions.json`'s (`qt.kits.android`
and `android`); `tests/platform/check_android.cmake` holds both workflows to them.
`jurplel/install-qt-action` installs Qt with `host: all_os`, `target: android`,
`arch: android_arm64_v8a`: from Qt 6.7 the Android repository is `all_os`, not the
host's name (`aqt list-qt all_os android --arch 6.12.0` lists `android_arm64_v8a`, and
`aqt list-qt all_os android --modules 6.12.0 android_arm64_v8a` lists the four
modules the application uses, `qtshadertools qtmultimedia qtsensors qtspeech`),
and the action adds `--autodesktop`, which installs the Linux kit beside it (`gcc_64`).
`aqt list-qt linux android` finds nothing for 6.12 with the pinned aqtinstall. The kits are
several gigabytes, so the jobs do not cache them. The runner image already has the SDK, so
`sdkmanager` adds only the exact NDK, platform and build-tools; the JDK is the image's own
17 (`JAVA_HOME_17_X64`), so no action is added to the supply chain for it.

**`android-build.yml`: the debug-signed APK.** `Android (arm64-v8a, debug-signed APK)` runs
on `ubuntu-24.04`: the toolchain above, `cmake --preset android-arm64-debuggable`, the
build (which runs the `apk` target), then `verify_apk.sh` on what came out (the application
id and version, `minSdkVersion` 28 or later, `targetSdkVersion` 36 or later, the camera as the
only permission, the camera and accelerometer not required, `arm64-v8a` only, the program's
library inside, a launcher icon and activity, a valid signature) and an upload of
`SnapAndSpell-<v>-android-arm64-debug-signed.apk` as `android-apk-debug-signed`
(14 days). Gradle signs it with Android's own debug key, so it installs on any device
that allows it and cannot be updated by a package signed with another key. It needs no secret and runs on
pull requests and pushes to `main`/`develop` that touch what Android reads, and by hand
(`gh workflow run android-build.yml --ref <branch>`). It is not a required check, for the
reason every path-filtered workflow here is not. There is no emulator job: a hosted
emulator needs hardware acceleration and an image download, neither reliable enough to
stand behind a green tick, and it would still not have a camera or an accelerometer worth
trusting.

**`release.yml`, job `Build the signed Android packages`.** The signing key is the
author's upload key, in four repository secrets. In order:

1. *Look for the Android signing secrets.* All four (`ANDROID_KEYSTORE_BASE64`,
   `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`) set: go on.
   None set: say so (a notice, not an error), do nothing else, and the release goes on
   **without an Android file**. Some but not all: fail with the missing names, since
   that is a mistake and not a choice. Nothing is built with a throw-away key: such a
   package could not be updated.
2. vcpkg, CMake and Ninja, the JDK, the SDK parts and the Qt kits, as above.
3. *Write the upload keystore* from the base64 secret into a file in the runner's temporary
   directory (`umask 077`); the file is removed at the end whatever happened.
4. *Configure* `android-arm64-release` with `-DQT_ANDROID_SIGN_APK=ON
   -DQT_ANDROID_SIGN_AAB=ON -DSNS_ANDROID_BUILD_NUMBER=<run number>`, then *build* the `apk` and `aab` targets, with the keystore's
   path, alias and passwords in `QT_ANDROID_KEYSTORE_PATH`, `QT_ANDROID_KEYSTORE_ALIAS`,
   `QT_ANDROID_KEYSTORE_STORE_PASS` and `QT_ANDROID_KEYSTORE_KEY_PASS`, which
   `androiddeployqt` reads. The files are
   `SnapAndSpell-<v>-android-arm64.apk` and `.aab`; `jarsigner -verify` proves the AAB is signed.
5. *Check the APK* with `verify_apk.sh --release --signed --version <v>`: as above, plus not
   debuggable and not signed with the debug key.
6. Upload `package-android`.

`Source archive and SBOM` downloads `package-*`, so the APK and AAB get the same checksums, GPG
signatures, attestations and SBOM entry as everything else (an `.apk` and an `.aab` count as
carrying Qt, like an AppImage). `Add the install notes` adds an install note when there is an APK.

**When it runs.** A `v*` tag and a manual run (unless its `android` input is unticked). The
weekly rehearsal does not (it would download several gigabytes of Qt kits every Sunday). The
`assemble` job accepts a skipped Android job, which is also what a run without the secrets
looks like, and refuses a failed one.

#### What the author does once for Android

1. Make the upload keystore, on your own machine, outside the repository (it prints no
   secret; it refuses a folder inside a git working tree; it needs `keytool`, which any JDK has):

   ```sh
   tools/release/new_android_keystore.sh        # ~/sns-android-keystore by default
   ```

   It writes the keystore, its password, the alias and the certificate's SHA-256 into the
   folder, opens the keystore again with the password it wrote, and prints the four commands:

   ```sh
   gh secret set ANDROID_KEYSTORE_BASE64   --repo iainchesworthlabs/snapandspell < <folder>/upload-keystore.p12.base64
   gh secret set ANDROID_KEYSTORE_PASSWORD --repo iainchesworthlabs/snapandspell < <folder>/store-password.txt
   gh secret set ANDROID_KEY_ALIAS         --repo iainchesworthlabs/snapandspell < <folder>/key-alias.txt
   gh secret set ANDROID_KEY_PASSWORD      --repo iainchesworthlabs/snapandspell < <folder>/key-password.txt
   ```

   (The key's password is the keystore's: a PKCS12 store has one.) Keep a copy of the keystore and
   the password in a password manager, then delete the files. **A package signed with this key can be
   updated only by a package signed with it**: losing the keystore ends updates to installed copies
   (an upload key registered with Google Play can be replaced by Google on request; a key that
   signed an APK people installed from GitHub cannot).
2. Dispatch `android-build.yml` (and then a `release.yml` rehearsal) before the first tag.
3. Put the APK on a tablet and try it (below).

#### What Android has and has not shown

Verified here, on a Windows machine with the Android SDK, NDK 28.2 (not the r27c the kit was
built with), JDK 21 and the author's Qt 6.12.0 Android kit from the shared tree: the platform
fragment satisfies the contract (`platform.fragments`); the isolation, privacy, toolchain-pin and
Tracy-policy checks pass with the new platform and presets; `platform.apk` (the Android target's checks) and its
self-test; `android-arm64-debuggable` and `android-arm64-release` **configure, compile, link and
package** (the debug-signed APK is 107 MB, the release one 94 MB, the AAB 39 MB), and
`verify_apk.sh` passes on the signed release APK; a signed release build was made with a
throw-away keystore (made by `new_android_keystore.sh`, which ran, and deleted afterwards) to
prove the signing path (`apksigner` and `jarsigner` verify the signatures; the signer is not the
debug key); the manifest in the finished package asks for the camera and nothing else; the
workflow files (actionlint with ShellCheck) and `test_release_tools.sh`.

Not verified, because nothing here has an Android device, and the author's kit has none of the
three optional modules:

- **Anything that runs on a device.** The program has never started on Android. Whether the
  window comes up (Qt Quick on the device's GPU, `QtQuick.Controls` styles and the fonts),
  the data unpacking and the store in the private directory, rotation, the camera's
  permission prompt and live view, the shake, the speech engine, sound, the launcher icon and
  theme, and the settings it shows under *App info*: all unseen. `verify_apk.sh` says what is
  in the package, not that it runs.
- **Qt Multimedia, Qt Sensors and Qt TextToSpeech on Android.** The shared kit was built without
  them, so the local build used the silent camera, motion and speech variants. The real
  backends (`camera-multimedia`, `motion-sensors`, `speech-texttospeech`) compile against
  Android only in CI, and `QtMultimedia`'s QML module has to arrive in the package through the
  import scan: this is the first place either happens.
- **The CI job itself**: aqtinstall resolving `all_os` with `--autodesktop` to
  `.../Qt/6.12.0/android_arm64_v8a` and `.../gcc_64`, `sdkmanager` installing NDK 27.2.12479018
  (the build here used 28.2), the runner's `JAVA_HOME_17_X64`, Gradle downloading its
  distribution and AndroidX in CI, the Ninja build on Linux, and the release job's signing steps
  with the real secrets (the local signing run set the same `QT_ANDROID_KEYSTORE_*`
  variables, not the workflow around them).
- Google Play: nothing was tried, and a listing needs a developer account, a store entry and
  the privacy declarations (docs/design/application.md, "Privacy, built in and checked").

On a device, try in this order: install (`adb install -r SnapAndSpell-<v>-android-arm64-debug-signed.apk`,
or open the file on the tablet), the window and Home, Solo Play (shake, the box, the path), the
camera prompt and Mode A, rotation and split-screen, the parent area and that its progress
survives closing the app from the recents list, the settings *App info → Permissions* (the camera
alone, no network access listed), and uninstall.

### Web

`web-build.yml` is the web counterpart of `android-build.yml`: not a required check, not on the merge
queue, run only when something the web build reads changes (`libs/`, `apps/`, `cmake/`, `data/`,
`assets/`, the translations, the presets, the pins file, the vcpkg setup, the workflow), and by hand
(`gh workflow run web-build.yml --ref <branch>`). It needs no secret and publishes nothing. In order:

1. vcpkg, CMake and Ninja at the pins. The vcpkg toolchain is the CMake toolchain file here too, chaining
   to Qt's, which chains to Emscripten's; the manifest has no dependency without tests or Tracy, so
   nothing is built through it.
2. **Emscripten 5.0.5**, with `icl-common-infra`'s `setup-emscripten` action at the commit and version
   `emscripten.*` in `.github/toolchain-versions.json` name. 5.0.5 is the version Qt 6.12.0's
   WebAssembly kit asks for (`QT_EMCC_RECOMMENDED_VERSION`); the action's own default is a newer one, which
   the kit refuses. A step compares the two and fails with both numbers if they ever differ.
3. **Qt 6.12.0 for WebAssembly** (`wasm_singlethread`) and the Linux host kit it needs, installed by the
   pinned `install-qt-action`. No module is added: the web build has no Qt Quick 3D, Multimedia, Sensors or
   Speech. About 360 MB of kit, not cached.
4. `cmake --preset web-release` and `cmake --build --preset web-release`: the bundle is
   `build/web-release/web-bundle`.
5. **Check the bundle** with `libs/platforms/web/packaging/verify_web.sh`: the files the page needs are
   there and it names only those; the page and its scripts fetch nothing from another site; the program is
   a WebAssembly module with no `SharedArrayBuffer` (single-threaded) and without Quick 3D, Qt Multimedia
   or Qt Test in it; it is inside its size budget (40 MB as built, 14 MB gzipped; about 32 and 11 when last measured, before the Toybox removal of 2026-12-12 took the old design out of the build: to be measured again);
   the manifest is JSON and names icons that are there; and the program carries the project's version.
6. **Start it in Chrome** with `libs/platforms/web/packaging/smoke_web.sh`: the runner image's Google
   Chrome, headless, with software WebGL, loads the bundle from a throw-away local server for a minute
   of page time and the script reads the page back. The game came up if the page's loading panel is hidden
   (the boot script hides it when Qt reports the program loaded) and the page is not marked failed. No
   browser driver and no package is installed for this.
7. **Start the website's copy**: `site_bundle.py` compresses the program as the website serves it
   ([Playing in a browser](web.md#putting-it-on-an-address)), and `smoke_web.sh` starts that copy from the folder
   `snap-and-spell/play` of the local server.
8. Zip the bundle as `SnapAndSpell-<version>-web.zip` and upload it as the `web-bundle` artifact
   (14 days). `release.yml` calls this workflow as its `web` job, with the artifact named `package-web`
   and the release's pre-release suffix in the zip's name, so that the shared Publish job attaches the zip
   to the release; the web has not been through a release rehearsal yet.

[Playing in a browser](web.md) says what the page keeps, what it lacks and what hosting it needs.

#### What the web has and has not shown

Verified here, on a Linux machine with Emscripten 5.0.5 and Qt 6.12.0's `wasm_singlethread` kit
installed without a module: `platform.web` (and the mutations above), `platform.fragments` and the
other fragment checks pass; the program **configures, compiles, links and bundles** (31 MB, 11 MB gzipped;
43 and 15 MB before the import scan was turned off), also against a kit with no module added;
`verify_web.sh` passes and fails on a bundle with a file removed or a URL added; and in a headless
Chromium (Playwright's, software WebGL, 1100 x 700) the program started, drew Home with the bundled
fonts, opened Solo Play's box screen, shook, dropped the dice of the 2D scene and settled on the board,
opened the parent gate (held for two seconds), the dashboard and Mode A's setup (which says "No camera"
and offers typing the board), and wrote its store under `/persist` (the directory's name then), which was there, with the same
size, after a reload (IndexedDB). `smoke_web.sh` passed against Chrome's headless shell.

On a hosted runner (`ubuntu-24.04`, run 40280996137, the pull request that added the workflow): the
Emscripten and Qt installs, the configure and the build, the bundle check and the start in the
runner's Google Chrome all passed, in about 10½ minutes; the program was 31 MB and 11 MB gzipped
there too.

**Not shown:** Safari, Firefox and any phone or tablet browser; a real GPU; touch
input; a game played to the end; the frame rate and the first-load time on a slow device; the install as a
home-screen app; that GitHub Pages compresses a `.wasm`. The `smoke_web.sh` run cannot draw a picture
(a headless Chrome's screenshot is taken before the canvas has painted), so a person has to look at the page
once per release.

## The website

<https://iainchesworthlabs.com/snap-and-spell/> is the product's part of the company website: the landing page, the
privacy policy at `privacy/` (the address the app stores are given), the support page at `support/`, and the web
version of the game at `play/`. It is built from `mkdocs.yml`: `docs/index.md`, `privacy.md`, `support.md`,
`theme.css`, `icl-app.json` (the tile the company site shows for the product) and `docs/assets/`. Every other file of
`docs/` is in `exclude_docs`. The words of the landing page are written first in `docs/site/landing.md`.

The shell of the pages is a pinned copy of the company's kit in `tools/docs/site-kit/v1/`. The composite action
`.github/actions/docs-site` builds the pages with `--strict` and runs:

- `tools/ci/check_site_kit.py`: the kit copy matches its own checksums, and `docs/theme.css` passes the company's
  contrast check (Node 20 or later);
- `tools/ci/check_site_pages.py`: titles, links and anchors, pictures, no script and nothing loaded from another host,
  and the words of the copy deck;
- `tools/ci/test_site_wiring.py`: the workflows below and `tools/docs/site_paths.json` agree.

To run the same at home: `pip install -r .github/requirements/docs.txt`, `mkdocs build --strict --site-dir site`,
then `python3 tools/ci/check_site_kit.py` and `python3 tools/ci/check_site_pages.py --site site`.

`docs.yml` does this on a pull request into `develop` that touches the site, and puts a preview at
`https://iainchesworthlabs.com/_preview/snap-and-spell/pr-<n>/` (removed when the pull request closes). On a push to
the branch `site` it first checks what the push changed (the shared `site-guard.yml`), takes the web version of the
game from the latest final release (`tools/docs/fetch_released_game.sh`), puts it under `play/` and deploys the whole to
the bucket's `snap-and-spell/` folder with the shared `docs-deploy-aws.yml`. **The site never builds the game.** The
script downloads `SnapAndSpell-<version>-web.zip` of the latest final release (`releases/latest`: not a pre-release, not a
draft), and trusts it only after the zip's SHA-512 matches `SHA512SUMS`, `SHA512SUMS` verifies against
`docs/signing-key.asc`, and `gh attestation verify` passes. `site_bundle.py` then makes the website's copy. Before the first
final release there is none: `tools/docs/play_placeholder.py` writes a page under `play/` that says the game is coming,
so the buttons that link to `play/` still work. Without the four `DOCS_*` secrets the deploy and preview jobs skip their
steps and say so. None of `docs.yml` is a required check.

What the owner sets up once is in [Releasing](releasing.md#the-website).

### Publishing the site between releases

There are two kinds of release ([Releasing](releasing.md)). A **code release** (a `v*` tag) keeps the owner's approval
(the `release` environment of the shared `release-publish.yml`); its job `site` then moves `site` to the tag, and
`docs.yml` publishes the pages and the game of that release. A **site release** (`site-release.yml`) publishes the
pages alone and needs nobody's approval. Both end the same way: the release bot's App token moves `site`, and the push
runs `docs.yml`.

`site-release.yml` runs by hand (`gh workflow run site-release.yml --ref develop`), and only from `develop`. A merge to
`develop` does not start it. Its jobs:

1. `checks`: the composite action `docs-site` (strict build, `check_site_kit.py`, `check_site_pages.py`,
   `held_sections.py check`, the wiring tests). A failure publishes nothing.
2. `bootstrap`, only while the branch `site` does not exist: creates `site` at the checked commit of `develop`, with the
   release bot's token. This is what makes the pages publishable before the first code release.
3. `publish`, once `site` exists: the shared `publish-site.yml`. It lists what would change, then makes one commit on top
   of `site` that holds the files matching `tools/docs/site_paths.json` and nothing else, and pushes it.

Where the approval went. The shared `publish-site.yml` waits for a GitHub environment, by default `site-release`. This
repository passes `environment: site-publish` instead, an environment with no required reviewer, so the job runs at
once. The checks above stand in for the approval: the build checks, the shared construction of the commit (only site
paths are copied), the job `guard` of `docs.yml` (a push to `site` that changes any other file is refused before
anything is built, unless it moves `site` to a release tag), and the game, which `docs.yml` takes from the latest
release and never builds. The only approval left in the website path is the `release` environment of a code release.

What a site release cannot change: the game, the build files, the workflows (`docs.yml` and the `docs-site` action
included) and the changelog. They reach `site` with a code release, so a change to the way the site is deployed needs a
code release before it takes effect. A site release can change `tools/docs/` (the placeholder, the held-section tool and
the fetch script), because those are site paths.

#### Holding a section of a page

A page is published from `develop`, the game from the last release, so a page can get ahead of the game. To hold a
section until a release, wrap it in the source of the page:

```html
<!-- held-until 1.1.0 -->

The words that need release 1.1.0.

<!-- /held-until -->
```

For words that a release makes out of date, such as "Coming soon", use `<!-- only-before 1.1.0 -->` and
`<!-- /only-before -->`. The page has that section until release 1.1.0, and not from then on.

`tools/docs/held_sections.py strip` runs in the assembly of `docs.yml`: a held section is removed from the built page
while the released version is older than 1.1.0 (or there is no release), and kept, without the markers, from 1.1.0 on.
`held_sections.py check` (in every build) fails on a marker that is not closed, a nested one, or a version that is not
`MAJOR.MINOR.PATCH`. The words are checked in the full build before the removal, so a held section in the home page
still has to match `docs/site/landing.md`. Nothing holds a section automatically: someone has to add the markers, and
a page that needs no marker is the owner's discipline, as before. A pull request preview shows the sections of
both kinds, because it shows the pages of the branch. The home page uses both for release 1.0.0.

## Documentation site

The developer documentation: `dev-docs.yml` builds it with `mkdocs build --strict --config-file mkdocs-dev.yml` and
publishes it with the shared `docs-deploy.yml` of `icl-common-infra`. The `validation` block
of `mkdocs-dev.yml` raises MkDocs' own checks from information to warnings, which
`--strict` turns into failures: a link to a page, a heading or a target that does
not exist is a red build. Pages that exist but are not in the nav stay
information (`docs/` holds design notes that are not meant for the menu). MkDocs
and the Material theme are pinned in `.github/requirements/docs.txt`, MkDocs below
2.0. The job runs only when something under `docs/` or the docs tooling changes,
so it is not a required check.

The repository's Pages source is "GitHub Actions" (`admin/apply.sh` sets it). A
push to `main` that changes the docs deploys the site.

The site is at `https://iainchesworthlabs.github.io/snapandspell/` (`site_url`
in `mkdocs-dev.yml`). The release that fast-forwards `main` is what first makes it exist. A build of a pull request is never deployed.

## Required checks and their staging

The rulesets from `icl-common-infra` require two checks on `develop`: `CI Status`
and `Scan dependency diff` (`dependency-review.yml`). `CI Status` waits for the
jobs of `ci.yml` by id, so a leg can be renamed or added without touching the
ruleset. The other jobs are not required by name:

| Job | Workflow | Reached through |
| --- | --- | --- |
| `Policy`, `Vendored CMake modules`, `clang-format`, `platform-isolation`, `Plan build legs` | `ci.yml` | `CI Status` |
| `Windows (MSVC)`, `Linux (GCC)`, `macOS (AppleClang)`, `Coverage (Linux, GCC)`, `Performance (Linux, GCC)`, `ThreadSanitizer (Linux, Clang)`, `Fuzz regression (Linux, Clang)`, `Package (Windows, Release)` | `ci.yml` | `CI Status`, when the plan asked for the job |
| `iOS (device, unsigned compile)` | `ios-build.yml` | not required: path-filtered, and a macOS minute is billed at a multiple |
| `Android (arm64-v8a, debug-signed APK)` | `android-build.yml` | not required: path-filtered, and the Qt kits are a download of several gigabytes |
| `CodeQL / Analyze (cpp)`, `clang-tidy`, `MSVC /analyze`, `Sanitizers (Linux, Clang)` | `codeql.yml`, `analysis.yml` | not required: nightly, informational |

`Build the documentation (strict)` (`dev-docs.yml`), the jobs of `docs.yml`, the two `release-tooling.yml` jobs,
`iOS (device, unsigned compile)` and everything in `release.yml` are not required and
cannot be: each is
path-filtered or is a tag, schedule or manual run, and a required check that a
filter keeps from running never reports, which would hold every unrelated pull
request.

The three `analysis.yml` jobs and `CodeQL / Analyze (cpp)` are deliberately absent from
the shared rulesets: they are a nightly report, and a required check that
only reports once a day would hold every pull request.

Every workflow that produces a required check also triggers on `merge_group`,
because the merge queue evaluates the required checks on its temporary
`gh-readonly-queue/...` ref and GitHub only runs workflows that opt in there.
A workflow that produces **no** required
check must not carry `merge_group`, or every queue entry burns a run of it for
nothing: that is why `analysis.yml` and `codeql.yml` do not have it.

## The vcpkg binary cache

Dependencies come from vcpkg (the labs' fork, manifest mode): Catch2 behind
the `tests` feature, and Tracy (the repository's own overlay port in
`cmake/vcpkg-ports/tracy`, with its command-line capture tools built for the
host) behind `profiling`, which a Debug build turns on. Every job that runs
vcpkg uses the same two composite actions,
`.github/actions/vcpkg-cache/restore` and `/save`, which wrap vcpkg's `files`
binary-cache provider around `actions/cache`:

| Step | What it does |
| --- | --- |
| restore | Points `VCPKG_BINARY_SOURCES` at `$RUNNER_TEMP/vcpkg-cache` and fills it from the newest entry whose key starts `vcpkg-binary-cache-<triplet>-<ports hash>-` (made for these ports), else the newest that starts `vcpkg-binary-cache-<triplet>-`. |
| *(build)* | vcpkg restores every archive whose ABI hash matches and builds only the rest. |
| save | Runs twice in a build leg: right after Configure, which is when vcpkg has built whatever was missing, and with `if: always()` as the last step, so a red or timed-out leg keeps what it built. Stores the directory under `vcpkg-binary-cache-<triplet>-<ports hash>-<hash of its file listing>`, only if an archive was added since the restore and the key is not already readable from this ref. |

The key carries the **triplet** (`x64-windows`, `x64-linux`, `arm64-osx`) and a
**hash of `vcpkg.json`, `cmake/vcpkg-commit.txt` and `cmake/vcpkg-ports/**`**.
vcpkg's ABI hash already covers what changes the binaries, and every archive
holds both the debug and the release variant, so the hash is not what decides
whether an archive is reused (the second restore key takes the newest entry of
the triplet whatever its hash, and vcpkg reuses every archive that still
matches). It decides which entry is tried first: one made for these ports, from
develop, before an older one a pull request saved into its own scope before a
port changed. `Linux (GCC)` and `Coverage (Linux, GCC)` share `x64-linux`.

An Actions cache entry is readable from its own ref, the base branch of a pull
request and the default branch, nothing else. So `develop` is where the cache
every pull request starts from is made: a push to `develop` (or `main`) is
never cancelled by the next push once it is running (`cancel-in-progress` is
off for them; a run still waiting is replaced by a newer one), and the first
run on a new branch is cold. A cold Windows run builds Tracy's capture tools
from source, which took 13 to 18 minutes of a 75-minute job (the overlay port
now builds them without link-time optimisation: with `/GL` each of the seven
tools' links did the code generation of the same server sources on its own,
side by side; compiled once they take under 4 minutes, 3.9 measured on a hosted
runner), so a pull request that
changes a port, or starts before develop has stored the new archives, pays for
it once; develop's runs run one after the other, so an entry made by a leg that
saved only at its end reached the pull requests an hour or more after the
merge, and that is why the save also runs right after Configure. An entry a
pull request saves is readable only from that pull request, so a pull request
cannot warm develop for the next one.

Two kinds of run never see that cache, because they are neither on `develop`,
nor a pull request into it, nor on `main`: a **merge-queue entry** (its ref is
`gh-readonly-queue/develop/pr-N-<sha>`; an entry's `Cache not found` was seen on
the first queue run after the Windows application was added) and a **manual
dispatch** on a feature branch. Both start with no vcpkg archives, no Qt kit and
no ccache directory, whatever develop holds. Making `develop` the default
branch, or a job on `main` that builds and saves the caches (a scheduled run
always runs on `main`), would fix the queue; neither is done here.

**Tracy is built for any machine of its architecture.** The cache is shared between
hosted machines that need not have the same CPU, and Tracy's own CMake compiles for
the machine it is built on (`-march=native` on x86, `-mcpu=native` on arm). A
`tracy-capture` built on one runner and restored on another with an older CPU died with
an illegal instruction, and `profiling.trace_cli` failed at random on the Linux legs. So
the repository carries the fork's `tracy` port as an overlay (`cmake/vcpkg-ports/tracy`,
named in `vcpkg-configuration.json`, kept byte for byte by `.gitattributes`) that adds
`-DNO_ISA_EXTENSIONS=ON`, and `vcpkg.json` pins `tracy` to the version the overlay is.
`profiling.tracy_portable` holds the overlay, the option and the pin; the platform
isolation check leaves the overlay ports out of its OS-test rule, since they are
vendored third-party build files. When the fork's port passes the option itself, the
overlay, the check and the `.gitattributes` line go ([Profiling](profiling.md)).

The same directory holds a second overlay, `libmount`, for a reason of a different kind. The
Linux legs build libmount (util-linux) as a dependency of Tracy's host tools, and the port in
the pinned baseline downloads util-linux only from `mirrors.edge.kernel.org`, which now
answers 404 for the release; vcpkg does not retry a 404, so any Linux leg that missed the
binary cache failed at Configure without a change of ours to blame. The overlay is the
baseline's port, byte for byte (`vcpkg.json`, the patch, the SHA-512), with `cdn.kernel.org`
and `www.kernel.org` tried before the edge mirror. `toolchain.libmount_source` holds the
overlay, its first source and the `-text` line. An overlay is a port the baseline cannot
move: when a baseline's `libmount` has working hosts, delete `cmake/vcpkg-ports/libmount`,
its REUSE annotation and the check, or the overlay keeps libmount at 2.41.3.

vcpkg is not a submodule: the vcpkg-using jobs run the composite action
`.github/actions/vcpkg-setup`, which clones the fork into `$RUNNER_TEMP/vcpkg`
at the commit in `cmake/vcpkg-commit.txt` and exports `VCPKG_ROOT`, which the
presets read. The clone is full, not depth 1: with a `builtin-baseline`, vcpkg
reads historical port versions out of its own git history. The same file is
what a local configure checks a developer's clone against.

## The compiler cache (Windows)

The Windows leg compiles about 480 translation units with AddressSanitizer on
four cores (the library, the Qt Quick application, its qmltc output
and every test), 7 to 16 minutes whenever anything was touched. The
`Windows (MSVC)` leg and the `Package (Windows, Release)` job therefore build
through [ccache](https://ccache.dev), with two composite actions that wrap it
the way `vcpkg-cache` wraps vcpkg's provider: `.github/actions/ccache/setup`
(install, point at a directory, restore) and `.github/actions/ccache/save`
(report, save).

| Piece | How |
| --- | --- |
| Install | The pinned release zip (`4.14.1`), checked against its SHA-256 before it goes on `PATH`. |
| Use | `-DCMAKE_CXX_COMPILER_LAUNCHER=ccache` on the CI configure only; a developer's build is unchanged. |
| Debug information | The Debug leg also passes `-DCMAKE_MSVC_DEBUG_INFORMATION_FORMAT=Embedded` (`/Z7`): ccache cannot cache a compile that writes a shared `.pdb` (`/Zi`, the Debug default), only objects that carry their own debug information. The Release job's objects already do (vcpkg's flags). Nothing reads a `.pdb` from the Debug build (the package script forbids them in a Release one). |
| Key | `ccache-<os>-<preset>-<run id>-<attempt>`; the restore takes the newest entry with the `<os>-<preset>` prefix. The cache directory is limited to 600 MB by ccache itself (the Debug directory is about 260 MB, the Release one about 50). |
| Who saves | A **push** or a **manual run** only, right after the Build step (so a superseded run still offers it), and only when the run compiled at least 100 objects: a build always misses the thirty-odd objects that include the version block, which carries the commit. A pull request and a queue entry restore and never save. |
| Who reads | A pull request reads develop's entry (its base branch); a dispatch reads its own branch's. A merge-queue entry reads **none** (below). |
| The compiler | `CCACHE_COMPILERCHECK` is the banner `cl` prints (`Version 19.51.36260`), not cl.exe's modification time, which is the default and differs between builds of the runner image: two images, with two MSVC builds, were in use at the same time, and the release job missed all 232 objects when it landed on the other one. |
| Paths | `CCACHE_BASEDIR` is the checkout, so the workspace path is not in the hash; the generated sources (moc, rcc, qmltc) hash like any other. |

On a hit the Windows build step went from 567-960 s to 115 s (448 of 480 objects
hit; the 32 misses are the objects that include the version block, which names
the commit) and the compiler output is the same objects, so the warning gate
(`/W4 /WX`) is unchanged: a hit replays the stored diagnostics, and nothing
that compiled with a warning was ever stored (a compile that fails is not
cached).

The job summary of every run has a line with the hits, the misses and whether
an entry was saved.

## What CI pins

| | Pinned to | Kept current by |
| --- | --- | --- |
| Every GitHub Action, and the composite actions in `.github/actions` | A full commit SHA, version in a trailing comment | Dependabot, weekly, grouped, 7-day cooldown |
| clang-format, gcovr, clang-tidy | `==` in `.github/requirements/*.txt` | Dependabot (`pip`), weekly |
| GCC (the Linux GCC jobs) | The major version in `.github/toolchain-versions.json` (`gcc`), installed by `setup-gcc` from `icl-common-infra`; the exact version is printed at the start of each leg | By hand |
| CMake and Ninja (`lukka/get-cmake`) | `cmakeVersion` / `ninjaVersion`, exact, and one the pinned action's catalog lists | By hand, with the action |
| Qt (`jurplel/install-qt-action`) | The action's commit SHA, the Qt version, the kit per host (`win64_msvc2022_64`, `linux_gcc_64`, `clang_64`, the iOS kit), the module list (`qtshadertools qtmultimedia qtsensors qtspeech`) and the `aqtsource` commit, in `.github/toolchain-versions.json` | By hand: run `aqt list-qt windows desktop --modules <version> <arch>` **and** a real install before bumping, as the action's README says |
| vcpkg and the ports | `cmake/vcpkg-commit.txt` and `builtin-baseline`; `tracy` is overridden to one version, and built from the overlay port in `cmake/vcpkg-ports`, which also holds a `libmount` port that downloads from kernel.org's own hosts | Dependabot moves `builtin-baseline` (`vcpkg`, monthly); the commit file is by hand, and the two move together; the overlay moves with the override, by hand |
| linuxdeploy and its Qt plugin (the AppImage tools) | A release tag and a SHA-256 each, in `libs/platforms/linux/packaging/linuxdeploy.pins` | By hand, with `pin_linuxdeploy.sh` |
| actionlint, ShellCheck, the SBOM schema validator | `==` in `.github/requirements/workflows.txt` and `sbom.txt`; the CycloneDX schema at the commit of its `1.6` tag, in `release-tooling.yml` | Dependabot (`pip`), weekly; the schema commit by hand |
| NSIS (the Windows installer tool) | `choco install nsis --version 3.13.0`, in `release.yml`, when the image does not carry it | By hand |
| ccache (the Windows compiler cache) | The release zip's version and SHA-256, in `.github/actions/ccache/setup/action.yml` (the digest GitHub lists for the asset) | By hand |
| Runner images | The label (`ubuntu-24.04`, `ubuntu-26.04`, `windows-2025-vs2026`, `macos-26`) | By hand |

The clang-tidy version is in `.github/toolchain-versions.json` as well as in
the requirements file; the `toolchain.versions` ctest holds the two together,
and reads the CMake and Ninja pins out of both `ci.yml` and `analysis.yml`.

Not pinned: the other compilers (each is what its image ships; MSVC and its analyzer are
that image's `cl.exe`, AppleClang is Xcode's, and the Clang sanitizer legs use the image's `clang++`), and
anything an image provides (`pwsh`, `jq`, `git`).

## Commit and PR text policy

**The rule.** Commit messages, pull request titles and pull request bodies
carry *no attribution of any kind*:

- no `Co-authored-by` trailers (or any mention of one);
- no "generated with / by / using ..." lines;
- no mention of a code-generation tool, an assistant, or the vendor behind one
  - its name, a model name, a noreply address, or a phrase crediting it with
  the work.

**Where it is applied.**

- The Policy job of `ci.yml` runs the shared text policy from
  `icl-common-infra` over the PR title, the PR body and *every* commit message
  in the PR range.
- `strip-footers.yml` removes the footer lines that a tool adds when it saves a
  pull request body, an issue, a comment or a review. Only whole attribution
  lines go, and a comment that holds nothing else is deleted. It does not touch
  commits, or the text of a pull request from a fork or from Dependabot. The
  Policy job can read a body before the footer is gone and fail: re-run the
  job, which reads the body again.
- `tools/hooks/commit-msg` applies `tools/policy/check_text_policy.ps1` to the
  message being committed. `tools/policy/test_check_text_policy.ps1` (ctest
  `policy.text`) proves the script still rejects what it must, so a broken
  pattern cannot quietly pass everything.

**The script.** `check_text_policy.ps1` takes text as `-Text`, `-Path` or
stdin and exits `0` (clean), `1` (violations) or `2` (bad invocation). Each
finding is one line, `<label>:<line>: <what> [<rule>]: <the line>`. In
`-GitMessage` mode it ignores `#` comment lines and everything below the
scissors line, as git's own cleanup does. The deny-list is assembled at run
time from short fragments, so the file itself contains none of the names it
forbids and passes its own check (the self-test runs it over itself).

**Rewording.** The generic "generated with/by/using" pattern is deliberately
blunt: a sentence such as "the header is generated by CMake" trips it. Say
"CMake writes the header" instead. The check looks at lines, so a markdown
heading is checked like any other line.

## Local hooks

The hooks live in `tools/hooks/` and are plain POSIX `sh` (they run under Git
for Windows' shell) that call `pwsh` where they need the policy script.
Enable them once per clone:

```sh
git config core.hooksPath tools/hooks
```

| Hook | Does | If `pwsh` is missing |
| --- | --- | --- |
| `commit-msg` | Runs the text policy over the message; refuses the commit on a violation. | Says so and lets the commit through - the Policy job applies the same rule. |
| `pre-push` | Refuses to push any branch whose name is not `main`, `develop` or `feature/`, `bugfix/`, `docs/`, `chore/`, `agent/` or `release/` plus a name. Tags and branch *deletions* are not checked (deleting is how a bad name is removed). | Not needed: it is pure `sh`. |

Both can be bypassed with `--no-verify`; they are a faster place to be told,
not the enforcement. The enforcement is the pull request checks and, once
public, the rulesets.

Two repository details the hooks depend on: they must keep **LF** line endings
(a CRLF checkout breaks the `#!/bin/sh` line), and they must be **executable**
in the index (git ignores a hook that is not, with a warning).

## When the first run goes red

The first run, on the pull request that introduced the build, was green on all
three desktops (Windows with MSVC 19.51, Linux with GCC 15.2, macOS with Apple clang
21: each leg uses whatever its image ships, and the `Show the toolchain` step prints
it). When a later run goes red on one of them, the usual suspects, in order of
likelihood:

1. **Warnings as errors** on a compiler version nobody has tried: `-Werror`
   with `-Wconversion`, `-Wsign-conversion`, `-Wold-style-cast` and friends
   will say exactly which line.
2. **A platform source on a changed image** (`libs/platforms/linux`,
   `libs/platforms/macos`): they compile on every push, so the leg's log names
   the line, and the usual cause is a runner image that moved to a newer SDK.
3. **The sanitizer runtime**: ASan/UBSan on the hosted image (on Windows, the
   ASan runtime DLL that `sns_deploy_sanitizer_runtime` copies next to the
   tests, found next to the compiler).
4. **The vcpkg clone**: one without enough history for the baseline (the
   setup action clones in full for that reason), or a `cmake/vcpkg-commit.txt`
   the fork does not have.
5. **Coverage**: gcovr refusing a counter, or the gate refusing the tree. The
   report step passes
   `--gcov-ignore-parse-errors negative_hits.warn_once_per_file` for the known
   gcov bug, and the coverage preset updates counters atomically. A failure
   that names a percentage and a floor is the gate, not the tool: the message
   lists the file and line in `summary.json`/the HTML report.
6. **clang-tidy**: a nightly finding names the check and `file:line`; run the
   same command from [Nightly analysis](#running-the-same-analysis-locally)
   against the same preset.
7. **MSVC `/analyze`**: a C6xxx warning is the error; the compile line names
   the SARIF file, and the code-scanning alert names the rule.

## Not here yet

Qt on the push legs of Linux and macOS. `release.yml` builds the application on
both (the Linux AppImage and the macOS bundle are its first non-Windows desktop
builds), but `ci.yml`'s Linux and macOS legs build the library, platform layer, CLI
and scanner alone. The desktop application has therefore never been built on Linux
or macOS on GitHub, and a regression in it would be red only in a release
rehearsal, which cannot start until `develop` has been merged to `main`. They should
get the kit once a rehearsal has built the application on them, so that a regression
is red in the pull request. (The iOS compile check is the exception: it builds the
application against Qt's iOS kit on macOS, [iOS](#ios).) Also not here: Android
(in progress on a separate branch; [Releases](#releases)), the iOS haptics (the
desktops and iOS answer with the shared no-op), a signed iOS build, an install or a
run on a device ([iOS](#ios) says what is unverified), a web build in a release package
([Web](#web): it is built and checked on every change that touches it, and is not a release file yet), and
sound and speech in the browser. The Windows clang-cl
coverage preset (`windows-clang-coverage`, with `coverage-unit` and `coverage-ui`) is
available for a local run but is not a CI job: the Linux GCC job runs the same unit
gate. Each remaining item is a new job or a flag flip, not a redesign.

SonarQube or SonarCloud is not wired: it needs a server (or a SonarCloud
organisation), a token and a quality-gate policy, and CodeQL, clang-tidy and
MSVC's analyzer already cover the C++ with no account to keep. The C++
compilation-database route is the one to add if a server appears: configure the
same lean `linux-gcc-analysis` database and point the scanner at
`build/linux-gcc-analysis/compile_commands.json`.

Packaging is built by `ci.yml` on the Windows leg only (above), as a Debug
development build, plus the `Package (Windows, Release)` job, and for real by
`release.yml` on all three desktops ([Releases](#releases)): the Windows ZIP and
NSIS installer, the Linux AppImage of the application and the Linux solver's ZIP,
tar.gz, deb and rpm, and the macOS disk image. The Linux and macOS application
builds, the AppImage, the bundle and the signing path have not yet run on GitHub.
iOS has a platform section, an unsigned compile check (which passes on GitHub) and a
TestFlight release job (its signing ran for an ad-hoc profile, the App Store export and the upload have not run); nothing has run on a device
([iOS](#ios)). Android has none of these in this tree.
