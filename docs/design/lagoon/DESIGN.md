# Lagoon

Status: **signed off by the owner, 2026-12-11. Built, and the only look the program has since
2026-12-12**, when Toybox, the old kit and free play were deleted. It supersedes
[Toybox Pixel](../toybox/DESIGN.md), which is kept as history. The choices made at sign-off are in [section 14](#14-decided-at-sign-off).

Lagoon is the look of Snap and Spell 1.0: soft, rounded letter tiles with weight on deep teal water, motion on
springs, and a small jewel creature called Pip who asks for the words and cheers them.

* [Gallery of every screen](gallery.html)
* [Play the motion](motion.html), with the [motion specification](motion.md)
* [Sound brief](sound.md)
* Values: [lagoon-tokens.json](lagoon-tokens.json)

![The playing screen, a word found](screenshots/play-found--tp.png){ width="320" }
![A word in progress on a phone](screenshots/play-tracing--pp.png){ width="190" }

## 1. Principles

1. **The board is the game.** It is the largest thing on every screen it is on, and nothing covers a letter.
2. **Every touch answers back**, at once, with movement and sound.
3. **A five-year-old needs no instructions.** Pip says what to do; shapes and pictures say it again.
4. **There is always a next small goal.** Empty slots on the board, empty sockets in the collection.
5. **Nothing is lost, failed or hurried.** No buzzer, no red cross as a verdict, no streak, no countdown. (The parent's
   board clock this line once allowed went with free play on 2026-12-12.)
6. **Kind to every child.** State is never colour alone; text passes 4.5:1; targets are large; motion can be turned
   down without losing meaning.

## 2. What changes and what stays

Changes: every screen's look; the type (no pixel faces anywhere); motion (stepped becomes sprung); a helper
character; the playing screen, which now shows the goal words; the jewels, which now stand for word families; the
app icon; the sounds ([brief](sound.md)).

Stays:

* Andika for the dice letters and every word and number a child reads.
* Touch targets of 48 (grown-up), 64 (child) and 96 (main action).
* The Motion, Text size and Colour scheme settings; eight languages with right to left; the board never mirrors.
* No network, no recording, no export, no stored duration. The parent gate.
* The camera scanner, *Play with a real board*.
* The solver, the dictionary, the dice, the store.

## 3. The core loop on screen

Each board shows **3 to 8 goal words** as empty slots, one dot a letter. Any other real word is a **bonus** find.
**Help** is a category clue ("It cleans the floor.") plus the start tile, and the second tile when the parent allows
two letters. A grown-up picks the **level**; the child sees it and cannot change it.

| Level | Chip | Goal words | Playing screen |
| --- | --- | --- | --- |
| Starter | one pebble | three letters (three or four from 5x5) | slots |
| Explorer | two pebbles | four and five letters (four to six from 5x5) | slots |
| Open | three pebbles | none: any dictionary word | a list of the words found ([mockup](screenshots/play-open--tp.png)) |

Slots lay out by count: up to five in one column beside the board (tablet landscape) with the bonus row under them;
otherwise a grid of two (phone, desktop) or three (tablet portrait) columns whose last cell is the bonus words. With
six or more goal words the landscape column becomes the two-column grid.

On a **real board** the goal words are those from the family lists that can be traced on it, at the parent's level
([the rule](../game.md#goal-words-on-a-real-board)). A board with fewer than the usual number has that many slots.
One with none shows the Open layout, and Pip says "No hidden words here. Find any word!"

The rules, the lists and the stored data are the library's, designed elsewhere; this page only says how they look.

## 4. Colour

A screen names a role, never a value. Day and night have the same roles.

| Role | Day | Night | Used for |
| --- | --- | --- | --- |
| `groundTop`, `groundBottom` | `#0F7C88` to `#0B5568` | `#0E3743` to `#071E29` | the water behind everything |
| `groundGlow` | `#149AA6` | `#124857` | light from above; never behind text |
| `onGround` | `#FFFFFF` | `#EAF7F5` | text on the water |
| `panel` | `#DDF6F3` | `#143F4E` | panels and sheets |
| `paper` | `#FFFFFF` | `#1C4D5E` | cards, slots, buttons, Pip's bubble |
| `text`, `textSoft` | `#17324D`, `#3F5A70` | `#EAF7F5`, `#A9CDD2` | text on panels and cards |
| `edge` | `#3E7580` | `#86B8BF` | a control's outline on a light surface |
| `tile`, `tileShade`, `tileInk` | `#FFF9EC`, `#E6D8BC`, `#17324D` | `#F4EAD3`, `#CDBD9C`, `#17324D` | the dice |
| `primary`, `primaryShade`, `onPrimary` | `#FFC83D`, `#D9971A`, `#17324D` | same, shade `#C2850F` | the one main action; a tile in the path |
| `selected`, `onSelected` | `#6444E0`, `#FFFFFF` | `#B9A8FF`, `#17324D` | a chosen option |
| `success`, `successShade`, `onSuccess` | `#54E0AE`, `#2AAE80`, `#17324D` | same, shade `#229A70` | a found word |
| `alert` | `#B92D62` | `#FF8FB3` | destructive edge, the not-a-word ring |
| `tray`, `shadow`, `scrim` | `#08414F`, `#04242E`, `#04242E` | `#031219`, `#010A0E`, `#010A0E` | under the board; shadows; behind a sheet |

Two brand colours were deepened from the sketch so white text passes: the ground starts at `#0F7C88`, not
`#149AA6` (3.39:1), and grape is `#6444E0`, not `#7A5AF8`.

### Contrast

`python3 docs/design/lagoon/source/contrast.py` checks every ratio in the tokens and exits 1 on a wrong or failing
one. The ones that matter most:

| Pair | Day | Night | Needs |
| --- | --- | --- | --- |
| A letter on a tile | 12.51 | 10.97 | 4.5 |
| Text on a panel | 11.60 | 10.33 | 4.5 |
| Secondary text on a panel | 6.38 | 6.67 | 4.5 |
| Text on the water, at its lightest | 4.93 | 11.62 | 4.5 |
| Main button, tile in the path | 8.49 | 8.49 | 4.5 |
| Found tile | 7.91 | 7.91 | 4.5 |
| Chosen option | 6.10 | 6.32 | 4.5 |
| A control's edge on a panel | 4.57 | 5.20 | 3 |
| Tile against the tray | 10.65 | | 3 |

Mango is a fill, never text on the water (3.19:1).

![Colour and type](screenshots/ref-colour-type--sheet.png){ width="520" }

## 5. Type

Two faces. **Andika** (SIL OFL, already bundled) for dice letters, every word and number a child reads, and
sentences. **Fredoka** (SIL OFL, new, [`fonts/`](https://github.com/iainchesworthlabs/snapandspell/tree/develop/docs/design/lagoon/fonts)) for titles,
headings, buttons and labels.

### Why Fredoka

* Round ends and open shapes match the pebble tiles; it reads as a toy without being a novelty face.
* Large x-height and distinct digits: 5 and S, 6 and G are different shapes. (The pixel face made "5 words" read
  "S words".)
* **It covers Hebrew** as well as Latin. Baloo 2, the face in the first sketch, and Nunito have no Hebrew at all
  (checked in the font files), so Hebrew headings would have changed face.
* One variable file of 156 KB. Version taken from `google/fonts`, `ofl/fredoka`.

Its weakness: capital I and lower-case l are both plain strokes. That is why no word a child is asked to read, and
no letter on a die, is ever set in it.

![The three candidates](screenshots/face-choice.png){ width="700" }

### Scripts

| Language | Titles and buttons | Reading text | Notes |
| --- | --- | --- | --- |
| English, French, Spanish, German | Fredoka | Andika | |
| Hebrew | Fredoka | Noto Sans Hebrew (bundled subset) | |
| Yiddish | Noto Sans Hebrew Bold | Noto Sans Hebrew | Fredoka lacks U+05F0 and U+05F2, which the catalogue uses |
| Chinese | Noto Sans SC Bold (bundled subset) | Noto Sans SC | |
| Japanese | Noto Sans JP Bold (bundled subset) | Noto Sans JP | |

Dice letters, found words and numerals are Andika in every language. The Noto subsets are rebuilt by
`tools/design/make_noto_subsets.py` when the new strings are translated.

### Roles

Sizes in px at 100 % text; the phone size applies below 600 px wide. Nothing is under 14.

| Role | Face and weight | Size | Phone | Used for |
| --- | --- | --- | --- | --- |
| display | Fredoka 700 | 48 | 34 | the summary's headline |
| title | Fredoka 600 | 32 | 26 | screen titles |
| heading | Fredoka 600 | 24 | 20 | panel headings |
| buttonL, buttonM, buttonS | Fredoka 600 | 30, 22, 18 | 24, 19, 18 | the 96, 64 and 48 buttons |
| label | Fredoka 500 | 16 | 16 | small labels |
| speech | Andika 700 | 26 | 20 | Pip's bubble |
| word | Andika 700 | 30 | 22 | words in slots |
| numeral | Andika 700, tabular | 36 | 36 | statistics |
| body | Andika 400 | 18 | 18 | sentences |
| caption | Andika 400 | 15 | 15 | hints |
| tile | Andika 700 | 0.56 x tile (0.44 for "Qu") | | dice |

## 6. Shape, space and depth

* **Radius:** 8, 12, 18, 24, 32, pill. A tile's radius is 26 % of its side.
* **Space:** 4, 8, 12, 16, 24, 32, 48, 64. Screen edge 24 (phone 16).
* **Board:** tray padding 4.2 % of its side, gap 3.6 %.
* **Depth** is a solid lip below an object (its thickness) plus a soft drop (its height). No hard ink outlines.

| Level | Lip | Drop (y, blur, opacity) | For |
| --- | --- | --- | --- |
| 0 | none | none | flat, disabled |
| 1 | 3 | 4, 8, 22 % | chips, small buttons |
| 2 | 6 | 8, 14, 30 % | tiles, buttons, panels |
| 3 | 8 | 16, 32, 40 % | sheets, a tile under a finger |

In Qt Quick the lip is a second rectangle under the item and the drop a pre-drawn nine-patch image, not a live
blur.

## 7. Components

[Component sheet](screens/ref-components--sheet.html).

![Components](screenshots/ref-components--sheet.png){ width="520" }

| Component | Specification |
| --- | --- |
| Top bar | 80 high (phone 68), no fill: it sits on the water. Round Back (64) on the leading edge; the level chip; quiet actions on the trailing edge. A child's action in it (Finish, New board) is 64 high; the grown-ups' entry is 48 |
| Button, primary | Mango, lip in `primaryShade`. **One a screen.** Sizes 48, 64, 96 (phone main action 72) with radius 18, 22, 32 |
| Button, secondary | `paper`; on a light surface a 2 px `edge` outline and lip |
| Button, quiet | On the water only: a dark wash and a pale 2 px outline |
| Button, danger | `paper`, 3 px `alert` outline and lip, a bin or cross mark. Never an alert fill |
| Button, disabled | On the water: a flat dark block, no lip, paler label. On a panel: `disabledFill` with a dashed outline. The missing lip says it without colour. Never reduced opacity |
| Pressed, focused | Sinks 4 px; focus is a 4 px ring, 3 px out, after a key press |
| Choice | A row of 48 or 64 options. Chosen: `selected` fill, 4 px outline **and a check mark** |
| Level picker (parent) | Three radio cards, at least 64 high: pebbles, name, one line of explanation |
| Tabs (parent) | 48 pills; chosen is filled and underlined |
| Level chip | A dark pill with three pebbles (one, two or three lit) and the level's name. It only says; it is no button |
| Level choice (child) | In the box, under the board size: three cards, pebbles over the name, the chosen one with the selected fill and a check, and under them a line saying what it asks for on the board picked |
| Panel, card, sheet | `panel` radius 24; `paper` radius 18; sheets radius 32 over a 68 % scrim, 560 wide at most |
| Goal slot | 52 high (phone 38). Empty: dashed edge, the jewel's dashed socket, a dot a letter. Found: solid edge, jewel, word, check. Just found: mint fill |
| Bonus cell | A gold star and the bonus words as chips; on a phone, a count after two |
| Pip's bubble | `paper`, radius 24, a tail toward Pip. One sentence |
| Jewel | One shape for each word family, so the family is told without colour (below) |
| Parent gate | One 300 px press-and-hold target (phone 236) with a ring that fills; replaces the 20-step bar |
| Stepper (scanner) | Three numbered badges: done is a check, the current one mango and underlined |
| Viewfinder (scanner) | Rounded 32, a 6 px frame and four white corner guides |

Jewels, from the ten lists in `data/lexicon/categories`:

| Family | Shape | Family | Shape |
| --- | --- | --- | --- |
| animals | pentagon | food | circle |
| body | heart | home | cushion |
| clothes | diamond | nature | leaf |
| colors | drop | shapes | triangle |
| family | oval | transport | hexagon |

A bonus word is a star.

## 8. Tile states

![Tile states](screenshots/ref-tile-states--sheet.png){ width="520" }

| State | Fill | What says it without colour |
| --- | --- | --- |
| Normal | cream | thick lip |
| Pressed | cream | shrinks to 93 %, lip thins |
| In path | mango | lifted to 104 %, its number in a dark disc, the ribbon under it |
| Start hint | cream | a **solid** ring and a play mark |
| Second hint | cream | a **dashed** ring and a "2" |
| Found | mint | a check disc |
| Not a word | cream | tilted, a dashed inner ring, a cross disc |
| Doubtful (scan) | cream | a dashed inner ring and a "?" disc |
| Disabled | flat | dashed outline, no lip |

**The path never hides a letter.** The ribbon is drawn under the tiles, 46 % of a tile wide, and shows in the gaps.
(Today's trail crosses the dice.) The tile states carry the path even where no ribbon is visible.

## 9. Pip

Pip is a small pink jewel with big eyes. Drawn in code on a 100-unit grid (`source/art.py`); each state is also an
SVG in [`pip/`](https://github.com/iainchesworthlabs/snapandspell/tree/develop/docs/design/lagoon/pip).

![Pip's states, down to 32 px](screenshots/ref-pip--sheet.png){ width="520" }

At 48 px the face, the eyes' direction and the mouth still read; at 32 px the open, closed and happy eyes still
differ. Below 48 Pip is a picture, not a speaker.

### Where Pip appears

| Screen | Pip | Size (tablet, phone) |
| --- | --- | --- |
| Home | greets | large, in the Play card |
| The box | says what to do | 104, 72 |
| Playing, the real-board game | asks, watches, spells, gives clues, cheers | 104, 72 |
| Summary | the headline is Pip's | large |
| Empty collection | invites a first game | large |
| No camera | a small thinking picture | 64 |
| Parent gate, parent area, camera, check | **nowhere**: these are the grown-up's | |

### What Pip may say

* One sentence, **eight words or fewer**, in words a six-year-old knows.
* What to do, what just happened, or a clue. Nothing else.
* Never a judgement of the child: no "wrong", no "bad", no "you should".
* Never pressure: nothing about time, streaks, coming back, buying, or Pip being sad.
* Never a claim to be a person, and never a question that needs an answer other than playing.
* Every line is translated, spoken aloud when Sound is on, and a polite live announcement for a screen reader
  (which closes today's gap for WCAG 4.1.3). The voice is one of the interface's language. Where the device has none,
  the line is only written: another language's voice would read it by the wrong rules.
* A line is said once, when it is shown. A press on Pip or on the bubble says it again. A line waits for the found word
  to be said, and only the latest line waits.
* The letters of a trace are written and not spoken: a voice gives their names, not their sounds.
* A clue never contains the word it is a clue for.

| Moment | Pip's face | Line |
| --- | --- | --- |
| Home | happy | Hello! Do you want to play? |
| The box | idle | Choose one. Then shake! |
| Shaking, lid, drop | happy, look | Shake, shake, shake! / Ooh, look inside! / Here come the letters! |
| New board | idle | Can you find my 5 words? |
| Tracing | look | the letters so far |
| First game | happy | Slide your finger over the glowing letters! / Now tap the big tick! |
| First game, no word to light | happy | Slide over letters to make a word! |
| Goal word | cheer | You found an animal! (its family; "You found it!" for a word in none) |
| Bonus word | happy | Tin! A bonus word! (the word is said by the English voice, the rest by Pip's) |
| Not a word | thinking | Hmm, not that one. |
| Help | thinking | the category clue |
| Open level | happy | How many can you find? |
| Real board | happy | Your board hides 5 words! |
| Cleared | cheer | You found all 5 words! |
| Finished early | happy | You found 3 words! |

## 10. Screens

Window sizes: tablet portrait 834 x 1112, tablet landscape 1112 x 834, phone portrait 393 x 852, desktop 1160 x 740.
The inventory was the 31 captures of the Toybox app of the time ([Testing, Screenshots](../../testing.md#screenshots)).

| Today's capture | Lagoon screen (in the [gallery](gallery.html)) | What is new |
| --- | --- | --- |
| 01, 02 home | `home` | One big Play card with Pip; My jewels and Earlier boards under it; the real board marked for grown-ups |
| 19, 20, 21, 24, 26 home variants | `home-text150`, `-hebrew`, `-chinese`, `-night`, `-japanese` | |
| 03 solo box | `box` | A treasure chest; board size; Shake |
| 27 to 31 scene frames | `box`, `box-shaking`, `box-lid`, `box-drop`, `play-empty` | |
| 04, 05, 06 playing | `play-empty`, `play-found`, `play-tracing` | Goal slots, level, Pip |
| (new states) | `play-hint`, `play-not-a-word`, `play-bonus`, `play-open`, `play-hebrew` | |
| 25 playing, dark | `play-night` | |
| 07 summary | `summary-cleared`, `summary-finished` | A full screen; the words and their jewels |
| 08 My jewels | `jewels`, `jewels-empty` | A shelf for each family |
| (earlier boards) | `history` | |
| 09 gate | `parent-gate`, `parent-gate-holding` | A filling ring |
| 10 dashboard | `parent-dashboard` | Level, and goal words found by family |
| 11 settings | `parent-settings`, `-more`, `-german`, `parent-reset` | Level is the first setting |
| 12, 13 about, licences | `parent-about`, `parent-licences` | |
| 14, 15, 16 scanner | `scan-no-camera`, `scan-camera`, `scan-check`, `scan-letter-picker` | |
| 22, 23 assistant | `assist`, `assist-tracing` | The same playing screen, with the real board |
| 17, 18 kit gallery, sheet | `ref-components` and the other reference sheets | |

### Layout rules

* **Portrait:** top bar, Pip, goal words, board, actions. The board is as wide as the screen allows (560 on the
  tablet, 361 on the phone) and the actions are under the thumbs.
* **Landscape and desktop:** the board takes the full height on the leading side; Pip, goal words and actions in a
  column beside it. Right to left swaps the sides; the board's contents do not mirror.
* **The column beside the board fits the board's height** (an iPad on its side is 776 high once the status bar and
  the home indicator are taken, with eight goal words and large text to hold). When Pip, the words, Help me and
  Clear and Done are taller than that, the words and Done take the compact sizes, and then Pip is 48; the column
  never runs below the board or off the screen.
* **Short windows** (a phone on its side) follow landscape with Pip at 48 and the compact slots. Not mocked.
* Safe areas pad the top bar and the bottom row.
* The main action never scrolls out of view.

## 11. From the old `Theme.qml`

*History: `apps/app/qml/kit/Theme.qml` (Toybox's) was deleted on 2026-12-12, and `apps/app/qml/lagoon/LagoonTheme.qml`
is the one token source. The table is the mapping the implementation followed. The guard rails are now `quick.lint`
(which holds `LagoonTheme` and `LagoonLabel` to the literal rule), `quick.lagoon.tokens`, `quick.lagoon_kit` and the size
matrix.*

| Theme property today | Lagoon |
| --- | --- |
| `sunshine` … `tealDark` (the palette) | removed; the brand colours of the tokens |
| `page`, `boardArea` | a gradient: `groundTop`, `groundBottom` (new `groundGlow`) |
| `surface`, `card`, `panel` | `panel`, `paper`, `panel` |
| `surfaceDim`, `track` | `disabledFill` |
| `ink`, `inkSecondary` | `text`, `textSoft`; new `onGround` for text on the water |
| `line`, `outline` | `edge` |
| `shadow`, `scrim` | `shadow`, `scrim` at 68 % |
| `accent` | `primary` |
| `accentText`, `goldInk` | `text` |
| `accentSoft`, `gold`, `goldSoft`, `hintCard` | `primary` |
| `chipInk`, `hintCardInk` | `onPrimary` |
| `buttonFill`, `buttonInk` | `primary`, `onPrimary` (the primary button); new `paper`, `text` for the rest |
| `focusRing` | `focus`, and `focusOnGround` on the water |
| `hoverWash`, `pressWash` | the fill mixed 8 % and 16 % toward `shadow` |
| `selectedFill`, `selectedEdge`, `selectedInk` | `selected`, `text`, `onSelected` |
| `disabledFill`, `disabledInk`, `disabledEdge` | `disabledFill`, `disabledInk`, `disabledInk` |
| `danger`, `dangerFill`, `dangerInk` | `alert`, `paper`, `text` |
| `restPage`, `restShape`, `restDetail` | removed (the resting screen was deleted) |
| `tray`, `well`, `wellCell`, `trayEdge`, `trayLine`, `lid` | `tray` alone: one soft well, no checker, no frame |
| `die`, `dieInk`, `dieEdge` | `tile`, `tileInk`, no edge; new `tileShade` for the lip |
| `dieLit`, `dieLitInk` | `primary`, `onPrimary` (in path); new `success`, `successShade` (found) |
| `bevelLight`, `bevelShade` | removed |
| `pathCasing`, `pathCore`, `ribbon*`, `trail*`, `path*Width` | one ribbon: `primary`, 0.46 x tile, under the tiles |
| `jewelDead`, `jewelColors` | the `jewel` table: a fill, an edge and a shape per family |
| `uiFont` | `Fredoka` (`nativeFont` still overrides for Chinese, Japanese and Yiddish; Hebrew keeps Fredoka) |
| `eyebrowFont`, `monoSize` (eyebrow) | removed: no upper-case labels |
| `fontFamily`, `textFont`, `monoFont` | unchanged |
| `typeScale` and the size properties | the roles of section 5 |
| `minTextSize`, `target*` | unchanged (14; 48, 64, 96) |
| `space*` | unchanged, plus 24 as the screen edge |
| `outline*`, `shadow*` (widths), `pressDepth`, `dashLength` | `edgeControl` 2, `edgeSelected` 4; elevation levels; `pressDepth` 4 |
| `radiusXs` … `radiusLarge` | 8, 12, 18, 24, 32, and the tile share |
| `appBarHeight` | 80, phone 68 |
| `letterShare`, `quShare` | 0.56; "Qu" 0.44 of the tile |
| `tray*Inset`, `trayOutset()` | shares of the board's side (section 6) |
| motion (`quick` … `sparkle`) | the `motion` tokens ([motion.md](motion.md)); `ms(full, reduced)` stays |

## 12. The app icon

Pip's face on the lagoon. No text. The master is [icon/icon.svg](icon/icon.svg): square, every pixel opaque.

![The icon at its sizes](screenshots/ref-icon--sheet.png){ width="520" }

Beside it: [an Android foreground](icon/icon-android-foreground.svg) (Pip alone inside the safe zone) and
[a macOS tile](icon/icon-macos.svg) (rounded, with its own margin).

The copies the builds read are in `assets/icon/`, and `python tools/package/make_icons.py` writes every icon
from them. What was planned for it:

| File | Change |
| --- | --- |
| `assets/icon/` | Add the three SVGs, and PNGs rendered from them: the master at 1024, 512, 256 and 64, the foreground at 1024. Pillow cannot read SVG, so the PNGs are committed, with the command that renders them |
| `make_ios_icon.py` | Drop the crop, `INSET`, `FRAME` and the upscale. Open the 1024 PNG, convert to RGB, save as `AppIcon-1024.png` |
| `make_android_icon.py` | Scale the foreground PNG to 432 x 432 (it is already inside the safe zone). In `res/values/colors.xml` set `sns_icon_background` to `#0F7C88` |
| `make_icns.py` | Read the macOS PNGs, and add the `ic10` (1024) chunk |
| Windows `.ico`, web favicon | Rebuild from the master |

## 13. Accessibility

* Contrast as section 4; state never colour alone (sections 7 and 8).
* Targets: 48, 64, 96 (72 for the main action on a phone, full width). The smallest board tile stays 48.
* Reduced motion has a form for every effect ([motion.md](motion.md)).
* Text size 100, 125, 150 and 200 % ([Home at 150 %](screenshots/home-text150--pp.png)).
* Nothing loops past 5 seconds; nothing flashes more than three times a second.
* Pip's bubble is the live region.

## 14. Decided at sign-off

The owner signed off the package with every recommendation on 2026-12-11.

| # | Question | Decided | Not taken |
| --- | --- | --- | --- |
| 1 | **Display face** | Fredoka | Baloo 2 or Nunito (neither has Hebrew) |
| 2 | **Night scheme** | Kept: dark water, the same cream tiles | Dropping the Colour scheme setting |
| 3 | **Pip: the name and the look** | "Pip", the pink five-sided jewel | Another name, colour or creature |
| 4 | **Scores on the child's screens** | Gone: jewels only, with no points, stars, best boards or weekly bars on the summary and the collection. The dashboard keeps its lines. Nothing is deleted from the store | Stars on the summary |
| 5 | **Collection shelves** | Five places a family; the sixth word starts a second row | A shelf for every word of the list |
| 6 | **Goal words on a real board** | As section 3 | The real board as today, with no goals |
| 7 | **Dashboard** | Goal words by family replace "The vault" and "Best" | Keeping both as well |
| 8 | **Music** | A calm bed on Home, off by default ([sound](sound.md)) | On by default, or none |

## 15. Not mocked, and what is open

Not mocked, each reusing a component that is: the scanner's reading state and its camera-refused, camera-broken and
read-failed messages; a blank typed board; the "Check the tiles with a ring?" question; Help on a real board; the
store-error notes and the empty dashboard; the school-font row (no font is bundled); a phone on its side; boards of
5 x 5 and 6 x 6.

Open for the implementing sessions:

* How **Level** relates to the **Board** setting (Standard, Phonics) and **Board size**. All three were shown; since
  2026-12-12 the Board setting (with Phase, Focus sounds and the clock) is no longer shown, and the store keeps its value
  untouched.
* The new strings need wording review and translation into the seven other languages. Those in the mockups are
  mechanical.
* `notices/fragments` had to drop Pixelify Sans and Silkscreen and add Fredoka; done on 2026-12-12.
* Nothing here has been seen on a device or by a child.

## 16. Rebuilding the package

```text
python3 docs/design/lagoon/source/make_mockups.py   # lagoon.css, screens/, gallery.html, motion.html, SVGs
python3 docs/design/lagoon/source/render.py         # screenshots/ (headless Edge or Chrome, Pillow)
python3 docs/design/lagoon/source/contrast.py       # the ratios
```
