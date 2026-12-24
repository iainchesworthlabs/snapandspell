# FAQ

**Does it solve a Boggle board today?**
Yes. Give `sns-cli` the rows of the board and a word list. It prints each word that you can trace on the board, with
its score and its tiles. The Qt Quick application finds the words of a board that you type or scan. It also has Solo
Play, a game for a child. See [Using the command-line solver](developers.md#using-the-command-line-solver).

**Does it use a camera?**
Yes, but it cannot yet read real boards reliably. Mode A shows the picture from the camera, and **Capture** reads one
frame. The reader finds the board and its letters. The grown-up then confirms or corrects the letters, or types the
board. The tests of the reader use drawn frames only ([scanner design](design/scanner.md)). The application reads a
picture in memory, and does not save it or send it. `sns-cli` does not use a camera.

**Is it ready for a five-year-old?**
We do not know, because no child has tested it. It is a learning aid for children of five and six who play with an
adult. Solo Play has large tiles, a child can play it without reading, and a child cannot lose. The phonics content
does not exist yet, because a literacy specialist must review it. The plan for the tests with children is in
[Application design](design/application.md#user-study-plan-open).

**Can a rude word get through?**
Yes. A short block list of swear words, slurs, sexual words and crude words applies at **every level**. The list
matches whole words only, so it cannot catch every word. See [Support](support.md#can-my-child-find-a-rude-word).

**Where is the word list? `sns-cli` says the dictionary file could not be opened.**
If you do not use `-d`, the program looks for `dictionaries/en.txt` beside the executable. A build copies the ENABLE
word list to that location ([Licensing](licensing.md#the-word-list)). If you move the executable, also move its
`dictionaries` folder. As an alternative, use `-d <file>` to give a text file with one word on each line.

**A word I expected is missing.**
These are the possible causes, with the most likely cause first:

1. The word is not in your word list.
2. The word is shorter than the minimum of three letters. Use `-m` to change the minimum.
3. The letters do not make a path of tiles that touch, or the path uses a tile two times. Tiles touch horizontally,
   vertically and diagonally.
4. The word has an apostrophe, a hyphen or a letter that is not A to Z. The program ignores these words when it reads
   the list.

**Why does `-m 2` list words with a score of 0?**
In the Boggle scores, a word with fewer than three letters scores zero. Use `-s rarity` to give a score to words of
every length.

**How do I write the "Qu" tile?**
Write it as a tile of two letters, for example `"Qu I T"`. Put spaces or commas between the tiles, and put quotation
marks around the row. A tile of `Q` is the letter Q only. A `Qu` tile counts as two letters for the minimum length
and for the score.

**Does it work with other languages, or accented letters?**
The menus and buttons are in eight languages. The words and the tiles use only the letters A to Z. The program ignores
a word in the list that has a different letter. A tile with a different letter causes a board error.

**Which platforms does it run on?**
The table shows what exists now. See [Building](building.md) for the details.

| Platform | State |
| --- | --- |
| Windows, Linux, macOS | CI builds and tests the library and `sns-cli` on all three. CI builds and tests the application on Windows. The release workflow builds the application for all three |
| iPhone and iPad | TestFlight has builds 20 to 32 of version 0.1.0 (December 2026) |
| Android | CI builds an APK with a debug signature. There is no signed package yet |
| Web browser | There is a web build ([Playing in a browser](web.md)) |

**Is this the 2013 program?**
It is the same project, but all the code is new. The 2013 program was for Windows only and used Win32 and DirectShow.
That code is only in the old commits of the git history. The new solver is a C++23 library with tests. The option
`-s rarity` keeps the letter-rarity scores of the 2013 program.

**Why is operating system code kept in its own directory, with no `#ifdef`?**
This rule keeps the program portable. All the differences between systems are in one directory, so they are easy to
find. See [Platform isolation](platform-isolation.md).

**Opening a file fails on Windows with a long path.**
This is a known problem, and there is no correction yet. Windows cannot open a file if its path is longer than
`MAX_PATH`, unless the executable is long-path aware. These programs are not long-path aware. Put the word list in a
folder with a shorter path.

**Is anything uploaded?**
No. The project's own code does not open a network connection. The command-line program reads the files that you give
it and writes to the console. The application keeps its progress in small files on the device. It reads the camera
picture in memory and does not save it. It does not record sound. Two build checks (`privacy.sources` and
`scan.privacy`) make sure of this.

There is one exception. A *profiling* build listens on a local TCP port, and we never release such a build
([Security](https://github.com/iainchesworthlabs/snapandspell/blob/develop/SECURITY.md)).

**Can I use the library in my own program?**
Only as part of this source tree. There is no install step and no exported package yet. The headers in
`libs/core/include/sns/` are its interface, and the [architecture](architecture.md#the-library) describes them. The
terms of the GPL-3.0-or-later apply to a program that includes the library.

**Why GPL-3.0-or-later?**
The related project Cubeulator has the same licence. The licence keeps the code free for each person who receives it.
See [Licensing](licensing.md#the-projects-own-licence). Some Qt modules have only the GPL-3.0-only licence. The
project does not use these modules, because they do not agree with "or later".

**How do I build without the tests?**
Configure with `-DSNS_BUILD_TESTS=OFF`. The build then does not include the tests and the platform checks, and vcpkg
does not install Catch2. See [Building](building.md#options).
