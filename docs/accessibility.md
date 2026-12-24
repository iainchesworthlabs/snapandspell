# Accessibility

What Snap and Spell does for people who use VoiceOver, TalkBack, Voice Control, a switch or a keyboard, who need larger
text, or who are helped by a dark screen, less motion, more contrast or no reliance on colour. It answers the App Store
Connect questionnaire "App Accessibility" (Apple's *Accessibility Nutrition Labels*) and says what is proved by a test and
what only a person with a device can prove.

Written 2026-12-16 from the code at `develop`. Apple's wording was read the same day on the
[overview](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels)
and the nine evaluation pages it links to; the App Store Connect form itself was not open, so check its labels there. The
design's view (WCAG 2.2 criterion by criterion) is [Application design, Accessibility](design/application.md#accessibility).

## What to answer in App Store Connect

Apple's rule: claim a feature only when a person can do **every common task** with it, and test it on each kind of device
the app runs on. The labels are voluntary today and will be required later. The app's common tasks, in Apple's sense (the
main functions, first launch, sign-in, purchase, settings), are: choose a board size and a level, shake the box, find the
words on the board, finish and play again, look at My jewels, set up a real board (camera or typed), and the grown-ups'
area (open the gate, change a setting, read the dashboard, About, licences). There is no account, no purchase and no
first-launch tour.

| Apple's feature | Answer | Why, in one line | What to do first |
| --- | --- | --- | --- |
| Sufficient Contrast | **Yes** | Text 4.5:1 and non-text 3:1, held by tests in day and night | Nothing |
| Dark Interface | **Yes** | The whole app follows the system's dark scheme, and a parent can force day or night | Open Home, a board and Settings once in Dark Mode |
| Differentiate Without Color Alone | **Yes** | Every state has a shape, mark or word as well as a colour; no screen is "the red one" | Optional: look at a board in the Grayscale filter |
| Reduced Motion | **Yes, after a two-minute device check** | The system's flag is followed and the parent can reduce further; the rule is tested, the delivery of the flag by Qt on a phone is not | Turn Reduce Motion on, shake the box, find a word: nothing falls, hops or flies |
| VoiceOver | **Not yet** | The reader's tree is complete and a whole board is played from it, but nobody has listened to it on a device | The VoiceOver pass below, on an iPhone and an iPad |
| Voice Control | **Not yet** | Every control has a name that holds its printed words, and the gate and the board have non-gesture ways; not tried with a voice | The Voice Control pass below |
| Larger Text | **No** | The in-app size stops at 150%, and Apple wants at least 200% | Needs a 200% size ([Larger Text](#larger-text)): the owner's decision |
| Captions | **Leave unchecked** | There is no video and no spoken story; see [Captions](#captions-and-audio-descriptions) | Nothing |
| Audio Descriptions | **Leave unchecked** | There is no video | Nothing |

If App Store Connect lets a feature be marked "not applicable" for an app with no video, use that for the last two rather
than "supported": Apple's pages do not say whether an app with no video may claim them.

## How it is tested

Three kinds of evidence, in order of how much they prove:

1. **The reader's tree, read from Qt** (`apps/app/ui-tests/tst_accessibility.qml`). The fixture's `accessibleTree`,
   `accessibleOf`, `accessiblePress` and `announcements` give a Quick Test the accessibility tree Qt builds for the
   window, the press action a screen reader sends and the sentences announced. This is what VoiceOver (through Qt's iOS
   bridge) and TalkBack (Qt's Android bridge) are handed, with no speech and no device. It found two faults on its first
   run (the parent area's tabs had no press action, and an empty square was named ", row 1, column 2").
2. **The layout and the colours as numbers**: the size matrix (`SizeMatrix.js`: 48 dp targets, no clipped or truncated
   text, 150% text, German, Hebrew and Japanese), `tst_lagoon_kit.qml` (text and non-text contrast in day and night,
   every tile state told without colour, reduced motion for each state) and `quick.lagoon.tokens`.
3. **A person with a device**, which nobody has done yet. The passes below say what to do.

The sweep proves the tree is complete and operable. It cannot prove it is pleasant to listen to, that a phone's bridge
passes it on correctly, or that a child can use it. Treat "Yes" in the table as "the code does it and a test holds it"
and the device passes as the proof Apple expects.

## Feature by feature

### VoiceOver (iOS) and TalkBack (Android)

Both read the same tree, through Qt's two platform bridges. Apple's bar: reach, hear and activate every element and
finish every common task without sight.

| Screen | What the reader finds | Evidence |
| --- | --- | --- |
| Home | The greeting, the game's heading, the four board sizes as radio buttons ("3 by 3 board"), Play on my own, My jewels, Earlier boards, Play with a real board, For grown-ups. The level is a plain line of text. | `tst_accessibility.qml::test_home` (day, night, right to left); `tst_lagoon_home.qml::test_theControlsAreNamedByWhatTheySay` |
| The box | Back, For grown-ups, the sizes and the levels as radio groups, Shake. Pip is a button, "Hear Pip again"; the chest is decoration and is not read. | `test_theBox` |
| A board in play | The board is a table of nine to thirty-six buttons named by letter ("D") and, once in the word, by place ("D, letter 2 of your word"); Pip's sentence is announced; the words to find are slots ("Animals, 3 letters, not found yet", then "Found: dig"); Help me, Clear, Done. | `test_theBoardInPlay` |
| Finding words | Each tile pressed adds to the word and the word so far is announced letter by letter ("d i g"); Done hands it in; the family of the find ("You found an animal!") or the bonus word's own sentence is announced; a miss says "Hmm, not that one." and nothing scolds. | `test_aWholeBoardCanBePlayedByTheReadersActionsAlone`, `test_aTileThatIsNotAWordIsToldAndNobodyIsScolded` |
| The summary | The words found, and Play again. | the last steps of the whole-board case |
| My jewels | Each shelf is a group with its count; each jewel is a button that reads the word aloud; Back. | `test_myJewels`; `tst_collection.qml` |
| The grown-ups' gate | One button, "Hold to enter". A touch needs a two-second hold; the reader's press opens it with no hold (the design's accessibility action). A plain tap does not. | `test_theGateOpensWithTheReadersPressAndNoHold`; `parent_gate_test.cpp` |
| The parent area | Four tabs that can be pressed and say which is selected; every setting row is a named radio button or check box with its state; About and Licences are plain text in order. | `test_theParentAreaPages` |
| Set up a real board | Steps as a list ("Step 2 of 3: Check, you are here"), the camera and Type in your board, the checked grid as buttons ("Empty, row 1, column 2" or "C, row 1, column 2, may be wrong"), the letter picker as a dialogue, Start playing. | `test_theScanScreens`; `tst_lagoon_scan.qml` |

**The one thing that does not carry over: tracing a word with a finger.** A drag across a grid of letters has no
VoiceOver equivalent; a swipe on a table of buttons moves the reader's cursor, it does not draw. The real alternative
is already the default: the board is tapped one letter at a time (the game's "tap in order" is always on), then Done.
For VoiceOver and TalkBack that is the way in: select a tile and double-tap, once per letter. For Switch Control and
Voice Control it is the same. For a keyboard, the arrow keys move over the board, Space adds a tile, Backspace takes
one off, Return hands the word in, Escape clears it. Shaking the box is the same: the Shake button does what the
gesture does, and the shake sensor can be turned off.

What a reader is **not** told, and why it is acceptable: the letters drawn on Pip's art and the chest, the jewels' colours
(decoration; a jewel's family is in the slot's name), the ribbon that joins the traced tiles (the tiles are numbered
by place).

**Not proved:** how it sounds. Things to listen for are in the device pass below. TalkBack's equivalents are the same
controls through `Accessible.onPressAction`; Qt's Android bridge offers a press only for a control that has one, which is
why the parent tabs had to be fixed.

### Voice Control

"Tap Play on my own", "tap Shake", "tap Done", "tap Hold to enter" all work only if the name a control gives the system
holds the words printed on it. `tst_accessibility.qml` checks that on every pressable control it sweeps, in English.

- **The board**: the tiles are named by letter ("D", then "D, letter 2 of your word"); a board with several of the same letter is reached with "show
  numbers". Spelling a word is a tap a letter, and Done.
- **The gate**: "tap Hold to enter" is a press, and a press opens the gate (a voice cannot hold).
- **No gesture is needed anywhere**: tracing, the shake gesture and scrolling the Licences have alternatives (the
  controls above; the licence text is read in order and the page scrolls with the system's own gesture).
- **No text field** is needed in a common task. The scanner's picker has "Other letters", a plain text field the
  system's dictation can fill.
- Names in the other seven languages are the translated visible texts, so they match the same way; the sweep runs in
  English only.

### Larger Text

Apple's bar: text can grow to at least 200% of the default, or to the system's largest, and the layout holds. Text-heavy
games may use their own in-app size instead of the system's.

What the app has: **Text size** in the grown-ups' area, 100%, 125% or 150% (`text_size_percents` in
`libs/core/include/sns/settings.hpp`), applied to every screen through `LagoonTheme.textScale`, with a floor of 14 px.
The size matrix holds 150% on the desktop sizes, the two tablet sizes and both phone shapes. The app does **not** read
the system's text size (Dynamic Type, Android's font scale): Qt 6.12 does not give QML the setting
([parent area](design/parent-area.md#integration)).

**Why the answer is No today:** 150% is below Apple's 200%. A trial run of Home, the box, a board in play, My jewels and
the parent area at 200% on four window shapes (900 x 620, 1024 x 768, 390 x 844, 844 x 390) found only four things to
fix: the box's size and level buttons and Shake are clipped at 900 x 620, and the headings of Home and My jewels
overflow a phone on its side. Everything else, including the board, held.

**To get to Yes** (a change to a saved setting, so the owner's call, [AGENTS.md](https://github.com/iainchesworthlabs/snapandspell/blob/develop/AGENTS.md)):
the draft pull request iainchesworthlabs/snapandspell#166 adds 200 to `text_size_percents`, fixes the four layouts
(the box, the scanner, and the titles of Home and My jewels) and adds 200% rows to the size matrix; it also ran the
parent area's pages, the gate and the scan screens at 200% by hand and found them clean. A stored 200 would not be read
by an older build, which falls back to 100%. Once it is merged, Apple's text-heavy-game allowance covers an in-app
setting; the system's own size is still ignored, and a parent has to find the setting behind the gate. If that is not
acceptable, the alternative is to leave Larger Text unchecked.

### Dark Interface

`LagoonTheme.dark` is true when the parent chose Night, or left the Colour scheme on System and the system is dark
(`LagoonTheme.systemDark`, from Qt's style hints). Every colour a screen uses is a token with a day and a night value,
and `quick.lint` forbids a hex colour or a pixel size anywhere else, so there is no screen with its own colours. The
dice stay the same cream toy by night. The launch screen of the iOS build has its own dark colour set so that the first
frame is not white; the Android build has a night theme.

Evidence: `tst_lagoon_kit.qml::test_nightFollowsTheSystemUnlessTheParentChoosesADay`,
`test_dayAndNightHaveTheirOwnColours`, `test_textPassesContrast`, `test_nonTextPassesContrast`;
`tst_accessibility.qml::test_home` (night); `quick.lagoon.tokens`. Apple also asks that a dark app stay dark for
common tasks: nothing in a common task is a white sheet (the scanner's camera view is the camera's own picture).

### Differentiate Without Color Alone

The design's rule: state is never colour alone ([Application design](design/application.md#colour-and-contrast)).
How it holds:

| What is told | By colour | And also by |
| --- | --- | --- |
| A tile in the path | The tile's fill | A raised, heavier edge, the ribbon, and its number in the word |
| A found word's tiles | Green | A hop, and the slot filling with the word and a tick |
| A word that is not a word | The tile's tilt | A wiggle and a "?" mark, and Pip's sentence |
| The start-tile hint | Gold | A pulsing ring, then a still ring |
| A chosen size, level or setting | Grape | A check mark, a heavier edge, and a name the reader says is checked |
| A goal slot filled or not | Green | The word and a tick or dots for the letters, and a jewel |
| A doubtful tile on the check screen | A ring | A "?" and "may be wrong" in its name |
| A level | Pebbles filled | The level's name and its description beside it |
| A jewel | Its colour | Its size and family; nothing is "the red one" |

Evidence: `tst_lagoon_kit.qml::test_everyStateIsToldWithoutColour` and the cases around it,
`tst_lagoon_home.qml::test_aSizeIsChosenThroughTheModel` (the check mark),
`tst_lagoon_goals.qml` (the slot states), `tst_collection.qml`. **Not proved:** a pass with the Grayscale filter on a
device, which Apple suggests; the contrast of the fills against each other is not measured (only that the state has a
second cue).

### Sufficient Contrast

Text is at least 4.5:1 and non-text (a control's edge, the focus ring, the state colours) at least 3:1, in day and
night, as numbers: `tst_lagoon_kit.qml::test_textPassesContrast` and `test_nonTextPassesContrast`, and the design's own
checker, `python3 docs/design/lagoon/source/contrast.py` (it checks every pair in the tokens and the pairs that must
**not** be used, such as white on the lightest water). Mango is a fill, never text on the water. Disabled labels are
held to 4.5:1 too, tighter than WCAG asks.

Apple says to test with Increase Contrast and Bold Text on. The app does not read either setting: the default already
meets the bar, in both schemes, which Apple's page accepts for an app that draws its own interface ("offer multiple
colour schemes that meet the minimums"). Text drawn over art (Pip's sentence, a heading on the water) is on its own
paper or the water token the ratio was checked on. The contrast checker is not a ctest today; `test_textPassesContrast`
and `test_nonTextPassesContrast` are.

### Reduced Motion

`LagoonTheme.reducedFor(setting, systemReduced)` is the rule, used by `Main.qml`: reduced when the parent set
**Reduced**, or when the Motion setting is **System** (the default) and the system asks for it (`SystemMotion`, over
Qt's `QAccessibilityHints::motionPreference`). The system's wish is never overridden to *more* motion.

With it on, nothing falls, hops, flies or rocks: dice appear, a found word's tiles and slot are simply there with a short
cross-fade, there is no confetti, Pip stands still and the pages cut or fade. There is no parallax, no depth blur and no
auto-advancing carousel in the app at all, and nothing loops for more than five seconds in either mode. Apple asks that
meaningful motion be replaced by a dissolve or a highlight, not removed: the finds and the cleared board are still shown
(`test_withReducedMotionEveryStateIsSimplyThere`, the confetti and Home cases).

Evidence: `tst_lagoon_kit.qml::test_motionFollowsTheSystemAndTheParentOnlyReducesMore`,
`test_reducedMotionPicksTheShortForm`, `test_withReducedMotionEveryStateIsSimplyThere`; `system_motion_test.cpp`; the
reduced-motion case in each screen suite (`tst_lagoon_goals.qml`, `tst_lagoon_home.qml`, `tst_collection.qml`,
`tst_parent_lagoon.qml`, `tst_lagoon_play.qml`). **Not proved:** that Qt delivers the flag on a phone. Qt reads the
platform's setting, and the app's unit test feeds it a fake. That is the device check in the table.

### Captions and Audio Descriptions

The app has **no video, no cut scene and no spoken story**. Its sounds are short cues (a tile, a find, a cleared board),
a music bed on Home that is off by default, and the found word and Pip's sentences read aloud by the device's voice. Every cue has a picture beside it (a tile pops, a slot fills, Pip says a sentence, the summary shows),
and the spoken word is also written. The game can be played with the sound off, which a parent can set, and with
Sound off nothing is lost. There is therefore nothing to caption and nothing to describe, and the honest label is
neither. R-AUD-13 ("everything announced by sound is also shown") is held by the play cases that assert Pip's sentence
and the slot after each cue (`tst_lagoon_play.qml::test_a_board_from_the_box_to_cleared`,
`test_not_a_word_marks_the_tiles_and_scolds_nobody`, `test_another_real_word_earns_a_star`); no case asserts it for every
cue.

### Switch Control, Full Keyboard Access and others

Not Apple labels, and not claimed, but they come from the same work:

- **Switch Control** and **Voice Control** drive the same press actions the sweep presses.
- **A hardware keyboard** (iPad, Android, desktop, web): every screen takes Tab in a sensible order, a focus ring shows
  after a key (not after a touch), Return presses, Escape and Back go back, and the board has its own arrow-key play.
  `tst_lagoon_play.qml::test_the_keyboard_makes_a_word`, `tst_parent_lagoon.qml::test_theKeyboardHoldsTheGate`,
  `tst_lagoon_kit.qml::test_theReturnKeyPresses`.
- **Touch targets** are 48 dp or more everywhere the size matrix looks (64 for a child's controls, 96 for the main
  button); the exception is the 6 x 6 check-screen tiles on a small phone (35 to 46 dp), which fit the board on the
  screen and have a typed alternative through the letter picker.
- **Increase Contrast, Bold Text, Reduce Transparency, Button Shapes** are not read; none is needed to meet the table.

## Device passes (what a person has to do)

None of this has been done. Each is about fifteen minutes. Write the result (date, device, OS, what failed) under the
heading when it is done, and change the table above.

**VoiceOver, iPhone and iPad** (Settings, Accessibility, VoiceOver; `triple-click` side button is the quickest switch).
Without looking: (1) start the app and reach Home; (2) choose a 4 x 4 board and the Explorer level; (3) shake the box with
Shake and hear that the board has arrived; (4) find one goal word by double-tapping its tiles and Done, and hear it said
and the slot read; (5) get a word that is not a word and hear no scolding; (6) clear the board and reach Play again;
(7) open My jewels and read a jewel; (8) open For grown-ups, open the gate (double-tap Hold to enter), change Text size and
Sound, read the dashboard, About and Licences; (9) type a board in Set up a real board and start it. Listen for: a name
read twice, a name that is only a letter, a control that has no hint, the order of a screen, and a change nobody says.

**TalkBack, an Android phone** (Settings, Accessibility): the same nine steps, and the Accessibility Scanner app on each
screen (it flags targets under 48 dp and low contrast).

**Voice Control, iPhone** (Settings, Accessibility, Voice Control, then "Show names", "Show numbers"): say each step above
as "tap Play on my own", "tap Shake", "tap 5" for a tile, "tap Done", "tap For grown-ups", "tap Hold to enter".

**Reduced Motion**: turn on Settings, Accessibility, Motion, Reduce Motion; shake the box and find a word; nothing falls,
hops, flies or rocks. Turn it off and see that it does.

**Dark Interface**: turn on Dark Mode; look at Home, a board, My jewels and the grown-ups' area; nothing white.

## What is not covered or not decided

- **The 200% text size** (above) and, behind it, whether the app should one day follow the system's own text size.
- **A found goal word is not in the announcement**, only its family ("You found an animal!"); the word is in the slot (the next thing a reader
  reaches) and is also spoken by the voice. Announcing it would need a new sentence in eight languages.
- **The real-board play screen** is not in the sweep (it is the same board and slots as the ordinary one).
- **No test lists every name in a language but English.**
- **Pip's voice and a screen reader both speak** when Sound is on: the sentence is announced, as before, and is now also
  said by the device's voice. The VoiceOver pass has to say whether that is too much; Sound off leaves the reader alone.
- **Pip's art, the chest and the jewels are read as nothing**; if a person wants to be told what Pip is doing, that is a
  design choice, not an omission.
- The size matrix's rule "no clipped text" is tested at 150%, not at 200%.
