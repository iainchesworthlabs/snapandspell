# Licensing

An engineering inventory of what the project is licensed under, what it uses,
and what is still open. It is not legal advice, and it does not change the
licence.

How to read the evidence marks:

- **[V]** verified against a file in this repository, an installed package or
  the git history.
- **[I]** inferred, or taken from the sibling project Cubeulator's licensing
  paper, which checked Qt 6.12's licences against Qt's own SBOMs. Treat as a
  lead, and re-check before relying on it.
- **[L]** a lawyer should confirm it before anyone relies on it.

## Summary

1. **The project is GPL-3.0-or-later** [V: `LICENSE`, `vcpkg.json`]. Each source
   file carries an SPDX identifier line, `REUSE.toml` states the licence of
   every other file, and `reuse lint` checks both in CI.
2. **The history has one author**, so as far as it shows there is one
   copyright holder, and the choice of licence is theirs [V: `git shortlog`].
3. **A Windows package ships Qt's runtime**, and now carries the third-party
   notices and the GPL text beside the programs (`NOTICES.txt`, `LICENSE.txt`).
   The command-line package carries no third-party code; the rest of what is
   used today is a build tool (vcpkg) and a test framework (Catch2), neither of
   which is in a package.
4. **Qt 6.12 is used by the application** (the optional window; the library and
the CLI do not use it). The window links Qt under the LGPL-3.0 and draws its board in 2D, so a
   build of the window is **GPL-3.0-or-later**, like the sources (see [Qt](#qt)). Until 2026-10-24
   the board was 3D, with Qt Quick 3D, which Qt offers only under the GPL-3.0 or commercially, and
   the binary was GPL-3.0 only; the 2D board that replaced it removed it. A package of the
   window says what it is in its notices.
5. **The English word list is ENABLE**, a separate public-domain work kept
   unmodified in `data/dictionaries/` (see [The word list](#the-word-list)).
6. **The history begins with the author's own 2013 program**, written before
   this licence was chosen. Third-party files committed then (a vendored OCR
   build tree and prebuilt libraries, build output, and a word list whose origin
   was not recorded) were removed from every commit before the repository was
   published (see [History](#history)).

## The project's own licence

Snap and Spell is licensed under the GNU General Public License, version 3,
or (at your option) any later version. The text is in `LICENSE` and is the
unmodified GPLv3. `vcpkg.json` says `GPL-3.0-or-later`, and so does this page.

- **Authorship.** Every commit is by Iain Chesworth, under several email
  addresses, from 2013 and from 2026 [V: `git shortlog -sne`]. A copyright
  holder may add permissions, dual-license or re-license their own code [I][L].
- **Contributions** are accepted under the same terms, GPL-3.0-or-later. There
  is no contributor agreement.
- **Not covered by that statement:** the third-party components below, and the
  code from before the licence was chosen ([History](#history)).
- **App stores.** Nothing has been released to a store yet. The release workflow can send an iOS build
  to TestFlight and make a signed Android bundle, and the owner has cleared the licences for it ([App stores](#app-stores)).

## App stores

**Closed 2026-12-24 by the owner:** the GPL, Qt and the App Store have been checked and are fine, so the licences do not
hold back external testing or a public release on the App Store. This replaces the decision of 2026-12-12 to take advice
first. The facts and the questions that were asked stay here as the record.

Facts:

- GPLv3 forbids adding restrictions to the rights it gives (sections 10 and 12), and, for software conveyed in
  a consumer device, asks that the recipient can install a modified version (section 6) [V: `LICENSE`].
- Apple distributes App Store and TestFlight apps under its own terms and code signing. The Free Software
  Foundation's published position is that the App Store's terms conflict with the GPL, and apps have been
  removed after a copyright holder complained (VLC, 2011) [I][L].
- A copyright holder may license their own code on other terms, or add a permission for app stores (GPLv3
  section 7). The history has one author for this project's code [V: `git shortlog`].
- Qt is not the author's code. On iOS it is linked **statically** into the app
  (`libs/platforms/ios/platform.cmake`). It is offered under LGPL-3.0, GPL-2.0, GPL-3.0 or a commercial
  licence [I].
- The word list is in the public domain, and the typefaces are under the SIL Open Font License; neither adds to
  the question [V], [I].

The questions that were asked (1 to 3 are closed by the owner's answer above; 4, on Google Play, was not part of it):

1. **May this program go on the App Store as it is?** As the only author you cannot infringe your own
   copyright, but the terms you publish it under tell others what they may do. Do you want to add an app store
   permission (GPLv3 section 7) to the licence notice?
2. **What about outside contributions?** They are accepted as GPL-3.0-or-later with no contributor agreement, so a
   permission added now does not cover another person's earlier code, and later contributors would need to
   agree to it.
3. **Does Qt's licence allow it?** Your permission cannot cover Qt. Under the LGPL-3.0 a statically linked app
   must let a user relink it with a changed Qt (section 4) and, on a consumer device, install the result. The
   source is public and anyone with a Mac and a developer account can rebuild it; whether that satisfies the
   licence on iOS is disputed. The alternatives are a commercial Qt licence or no iOS release.
4. **Google Play** has no code signing barrier to installing a modified build from outside the store, and its
   terms are generally thought compatible [I][L]. Do you want legal confirmation for it too?

The analysis behind these for a sibling project is in Cubeulator's
[LICENSE-NOTE.md](https://github.com/iainchesworthlabs/cubeulator/blob/main/LICENSE-NOTE.md) and
[licensing paper](https://github.com/iainchesworthlabs/cubeulator/blob/main/docs/licensing.md).

## Inventory

| Component | Licence | Role | In a build you distribute |
| --- | --- | --- | --- |
| Snap and Spell (`libs/`, `apps/`, `tests/`, `tools/`, `cmake/`, `docs/`) | GPL-3.0-or-later [V] | This project | Yes |
| `apps/app/translations/*.ts` (the interface's catalogues) | GPL-3.0-or-later, the project's own text [V] | The eight languages' wording | Yes, compiled into the application |
| vcpkg (the labs' fork, a separate clone found through `VCPKG_ROOT`) | MIT, Copyright Microsoft Corporation [V: `LICENSE.txt` in the vcpkg clone] | Fetches and builds dependencies | No: a build tool |
| vcpkg helper ports `vcpkg-cmake`, `vcpkg-cmake-config` | MIT [V: installed `share/*/copyright`] | Build helpers | No |
| Catch2 3.15.3 | BSL-1.0 [V: installed `share/catch2/copyright`] | The test framework (`tests` vcpkg feature) | No: tests only |
| Qt 6.12 (Core, Gui, Qml, Quick, Quick Controls 2, Quick Shapes) | Commercial, LGPL-3.0, GPL-2.0 or GPL-3.0 [I] | The optional Qt Quick window; not built by vcpkg. A build of the window is GPL-3.0-or-later | Yes, in a Windows package: the DLLs, plugins and QML modules the window loads, with the LGPL text in `NOTICES.txt` |
| Qt 6.12 Multimedia, Sensors and TextToSpeech | LicenseRef-Qt-Commercial OR LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only [V: `<qt>/sbom/qt{multimedia,sensors,speech}-6.12.0.spdx` in the shared kit] | The feedback engines: short sounds, the device's speech, the accelerometer/gyroscope. Optional at build time (silent variants) | Yes, in a Windows package when the kit has them: the DLLs and their plugins, under the LGPL option |
| The project's sounds (`assets/sounds/*.wav`) | GPL-3.0-or-later, the project's own work, synthesised with no recorded or third-party sample [V: `tools/design/make_sounds.py`] | The cues and the music bed | Yes, embedded in the application |
| Tracy 0.15.1 (a vcpkg port) | BSD-3-Clause, with BSD-2-Clause and MIT code inside it (the queues, LZ4) and libbacktrace (BSD-3-Clause) outside Windows [V: the port's installed `copyright`, reproduced in `notices/fragments/tracy.txt`] | Profiling, in the Debug and `*-profiling` presets only. It opens a TCP listener ([Profiling](profiling.md#the-profiler-listens-on-the-network)) | **Never in a release.** The release presets build without it and `cpack` refuses a Tracy build; a development package (a Debug build, which is what CI uploads) carries `TracyClient` and a Tracy section in its notices, added to `NOTICES.txt` only when the build has Tracy |
| The camera: Qt Multimedia (above); the letter reader | Qt Multimedia as above; the reader is the project's own code | Mode A's live picture on the desktops, and the reader | Yes: the Multimedia DLLs and plugin with the rest of Qt, and the project's code. No OpenCV, Vision or trained model is used yet |

Ports are listed with the licence in their installed `copyright` file. The
notices a package carries are assembled from what actually ships
([Notices](#notices)), not from this table.

## Notices

Every package carries `NOTICES.txt` beside the programs, and the application
embeds the same text as `:/notices/NOTICES.txt`, which its About screen shows
under Licences. The GPL text is installed beside it as `LICENSE.txt` (the
project's `LICENSE`, unmodified).

The file is assembled at configure time by `cmake/Notices.cmake` from the
fragments in `notices/fragments/`, so the versions it names are the ones the
build used and a package cannot be made without it. Its layers:

- the project's own licence, GPL-3.0-or-later, and where the source is;
- **the application binary is GPL-3.0-or-later**, as the sources are: it links Qt under the LGPL
  ([Qt](#qt)). The notice says so in capitals;
- Qt 6.12: the modules used under the LGPL (Core, Gui, Qml, Quick, Quick
  Controls 2, Multimedia, Sensors and TextToSpeech), the options Qt also offers
  them under (GPL-2.0/3.0 or commercial), the LGPL-3.0 text, how the libraries
  can be replaced (they are linked dynamically and found beside the program
  through `qt.conf`), where Qt's corresponding source is published, and that no
  Qt translation catalogue is installed;
- ENABLE, the public-domain word list ([below](#the-word-list)), with its
  SHA-256 and the pointer to `data/README.md`;
- the interface's translations, which are this repository's own text;
- the bundled light probe, the project's own, and the five bundled typefaces
  (Fredoka, Andika, and Noto Sans SC, JP and Hebrew), each under the SIL Open Font License with
  its copyright and licence text reproduced in the notices;
- Catch2, BSL-1.0, used to build and test and **not shipped**.

The `notices.sections` test holds the generated file to those sections in every
build, and fails if a placeholder is left in it. The fragments are the place to
change a sentence; the generated file is not edited. A third-party component
that starts shipping means a new fragment, its licence text in
`notices/licences/` if the terms ask for it, and the phrase the test asks for.

## Qt

Qt is a prebuilt dependency found through `CMAKE_PREFIX_PATH` or `QT_ROOT_DIR`;
it is not part of the repository and is not built by vcpkg. Today only the
optional window (`SNS_BUILD_APP`) uses it. The modules it links are Core, Gui,
Qml, Quick, Quick Controls 2, Quick Shapes, Multimedia, Sensors and TextToSpeech, which Qt
offers under the LGPL-3.0 as well as the GPL (2 or 3) and a commercial licence. The board
scene was 3D until 2026-10-24, with **Quick 3D**, which Qt offers only as commercial or
GPL-3.0-only, and the binary was GPL-3.0 only; the owner chose a 2D board
(DESIGN.md, 12.1) and the "or later" is back. Qt Quick 3D is not linked, deployed or listed
in the package any more. The three
feedback modules are optional at configure time: a kit without them builds the
silent variants, so no package claims a module it does not carry. The kit's
`sbom/qtmultimedia-6.12.0.spdx`, `qtsensors-...` and `qtspeech-...` are the
record of their licence expressions.

The rule for adding another module is still to check how Qt offers it first, in
"Qt licensing" in the Qt 6.12 documentation, and to avoid modules that are
offered only as **GPL-3.0-only** (or commercially) in anything that is to keep
the "or later". There is no such exception now: Qt Quick 3D and Qt Quick 3D Physics, on the
GPL-only list, are not used.
A module offered under the LGPL does not raise it. `<qt>/sbom/*.spdx.json` in a
Qt install holds the licence expression of every module in that install.

Qt's build tools (`moc`, `rcc`, `windeployqt` and others) are GPL-3.0 with
Qt's GPL exception, and are not shipped; the exception covers their output [I].

A package of the window on Windows ships those LGPL modules, and meets the
obligations that come with them: the LGPL-3.0 text travels in `NOTICES.txt`
([Notices](#notices)), the libraries are linked dynamically and can be replaced
with a binary-compatible Qt 6 (they are loaded from beside the program through
the `qt.conf` the install-time deploy writes), and Qt's corresponding source is
named where it is published. The application embeds the notice, so the About
screen shows it without a file to find. The Linux `.deb` and `.rpm` are the
command-line solver only and carry no Qt; the Linux application is an AppImage that
bundles Qt, and the macOS application is a bundle with Qt deployed into it. Both are
built by `release.yml` and **have never run**, so how they meet the replaceability
and notice obligations is unverified ([CI](ci.md)).

## The word list

The solver needs a word list. The one in the repository is **ENABLE**
(`enable1.txt`, 172,823 words), kept unmodified as `data/dictionaries/en.txt`.
Its originators released it into the public domain; where it was fetched from,
when, and its SHA-256 are in [data/README.md](https://github.com/iainchesworthlabs/snapandspell/blob/main/data/README.md).
That the notice is genuine is taken from the list's published statement and has
not been independently verified [I][L]. `sns-cli` and the window look for
`dictionaries/en.txt` beside the executable, and a build copies it there.

The sentences that follow are why the choice of list was a decision at all, and
what any replacement list has to satisfy.

Why it matters: a word list is data with its own licence, separate from the
program's. Some lists are in the public domain or under permissive licences;
others forbid redistribution or carry terms that do not fit a GPL-3.0-or-later
program shipped with its source. The decision has to settle, at least:

- that the licence allows redistributing the list alongside this program, and
  its source, and that the licence text and any attribution travel with it;
- where the list came from, written down;
- whether a list made for a word game for adults is the right list for a child
  of five or six playing with an adult (a long list is full of words neither
  of them has seen, and a short one will say that a real word is not a word);
- which English: spellings differ between countries.

The word list the original 2013 program used is not part of this repository:
nothing recorded where it came from.

Rules for word lists:

- **do not add a word list without recording its source, date and licence** in
  `data/README.md`, and keep a list that is someone else's work unmodified so its
  hash can be compared;
- the child-facing category and tier lists under `data/lexicon/` are written for
  this project and are subsets of the dictionary, checked by
  `tools/data/check_wordlists.ps1`;
- the tests use lists of a dozen words written in the test itself;
- a list you supply with `-d` is yours, under its own terms; the program reads
  it and does not copy it anywhere.

## Fonts and the interface's languages

**Five typefaces are bundled** (eleven files), all under the SIL Open Font License 1.1:

- **Fredoka** (Medium, SemiBold, Bold), The Fredoka Project Authors, for the titles,
  headings, buttons and labels (static instances of the upstream variable font, made
  by `tools/design/make_fredoka.py`; the licence names no Reserved Font Name);
- **Andika** (Regular, Bold), SIL Global, for the reading text, the dice and the numerals;
- **Noto Sans SC** and **Noto Sans JP** (Regular, Bold), Adobe (the Source Han Sans
  family, published by Google under these names), for Chinese and Japanese text;
- **Noto Sans Hebrew** (Regular, Bold), The Noto Project Authors, for Hebrew and
  Yiddish text.

The three Noto files are subsets of the upstream variable fonts, cut to the characters
of the interface's translations and made into two static weights by
`tools/design/make_noto_subsets.py` (0.86 MB in all). The upstream copyright line of
the Source Han files reserves the name "Source"; the families here keep the names
Noto Sans SC and Noto Sans JP that upstream publishes them under, and use no reserved name.

Their copyright lines and full licence texts are in
`notices/fragments/fonts.txt`, which is reproduced in the generated
`NOTICES.txt`; the original OFL files stay beside the typefaces in
`assets/fonts/`. The files are compiled into the application's resources as
`:/fonts/...` and are not installed separately.

Nothing of Microsoft's or Apple's is copied into the repository or a package, and no platform font is
relied on for Hebrew, Yiddish, Chinese or Japanese: the Noto subsets above carry them, which the web build
needs because a browser has no system fonts
([Application design](design/application.md#languages-right-to-left-and-fonts)).

**The interface's translations** (`apps/app/translations/*.ts`) are this project's own text, under
the project's licence, like the English wording they translate. No third-party
translation file is used. Qt supplies the catalogue mechanism (`QTranslator`,
`lupdate`, `lrelease`) but no translated strings of its own; the Qt translation
catalogues (`qtbase_*.qm` and friends) are **not** installed or merged.

## Camera input and letter recognition

Both are built (`libs/scan`) and add **no third-party code beyond Qt**: the desktops'
camera backend is Qt Multimedia (already recorded above), and the reader is the
project's own C++23 over a byte buffer, with no trained model and no data file. It
matches glyphs against the project's own stroke font and against the outlines of A to
Z and Qu from three typefaces, compiled in: Noto Sans JP Bold and Fredoka Bold
(OFL-1.1) and DejaVu Sans Bold (Bitstream Vera licence). Each generated file in
`libs/scan/src/faces` carries its copyright and licence, the package says so in
`notices/fragments/scan-letters.txt`, and
[Scanner design](design/scanner.md#typefaces) lists them. An OpenCV-backed reader, a
Vision reader on the iPad, or a font or model trained from the real dice would each add
a licence to record ([Scanner design](design/scanner.md#no-image-dependency)). When
one is added:

- record the licence of every library, and also of any trained model or data
  file: they often carry terms of their own, different from the code's, and
  some are not redistributable at all;
- fetch such files at build or first run rather than vendoring them. The
  `.gitignore` already excludes `*.traineddata` and `*.onnx` on that footing;
- a picture of a person must never be committed, and this application is meant
  to be pointed at a game played with children. `/tests/data/captures/` and
  `/docs/evidence/` are git-ignored for that reason, and a test that wants a
  recording must find it outside the tree and skip when it is not there.

## History

The history begins on 2013-06-05 with the original Windows program, which is
the author's own code, written before this licence was chosen. Third-party
files committed in that period (a vendored OCR build tree with prebuilt
libraries, build output, and a word list whose origin was not recorded) were
removed from every commit before this repository was published, so none of them
is in the history or in any release. The tag `legacy-win32-2026-10-15` marks
the last commit of the original Win32 and DirectShow program.

## What a lawyer should confirm

- That distributing a build of this program together with Qt's LGPL modules,
  under GPL-3.0-or-later, meets both sets of terms, in the packaging that is
  eventually chosen.
- The origin and terms of the 2013 word lists, and, if the history were ever
  published with them in, whether it may be.
- Google Play, if confirmation is wanted for it too. The App Store is closed ([App stores](#app-stores)).
