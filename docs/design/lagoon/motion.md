# Lagoon motion

Status: signed off with [Lagoon](DESIGN.md) on 2026-12-11. Nothing here is built.

Play it: [motion.html](motion.html) runs the playing screen in a browser (shake and drop, tracing, a found word
with its jewel flight, a miss, the cleared board), with switches for reduced motion, quarter speed and night. It
reads its numbers from [lagoon-tokens.json](lagoon-tokens.json), `motion`. The sounds in it are rough stand-ins for
the cues of the [sound brief](sound.md).

## Rules

1. **Things have weight.** A tile that moves stretches as it travels and squashes as it lands. Nothing starts or
   stops dead, and nothing moves in steps.
2. **The answer is immediate.** The first frame of a response is the next frame after the touch. No effect delays
   input: a child can start the next word while the last one is still celebrating.
3. **One thing is loud at a time.** The found word, then its jewel, then Pip.
4. **Nothing loops for more than 5 seconds** (WCAG 2.2.2). Every repeat has a count.
5. **Nothing flashes more than three times a second**, and nothing flashes the whole screen.
6. **No screen shake.** The box shakes; the screen never does.
7. **Reduced motion is a design, not an off switch.** Every effect has a still form that says the same thing.
   Sound and speech are unchanged by it.

## Curves and springs

Durations are in milliseconds. A one-shot move is a `NumberAnimation` (or `SequentialAnimation` of them) with one of
six curves; a value that follows something live (a pressed tile, Pip's pupils) is a `SpringAnimation`.

| Curve | Qt Quick | CSS (motion.html) | For |
| --- | --- | --- | --- |
| settle | `easing.type: Easing.OutBack; easing.overshoot: 1.7` | `cubic-bezier(.34,1.56,.64,1)` | landing, sheets |
| pop | `Easing.OutBack`, overshoot 2.6 | `cubic-bezier(.34,1.95,.55,1)` | a badge, a tile joining the path |
| rise | `Easing.OutQuad` | `cubic-bezier(.25,.46,.45,.94)` | going up |
| fall | `Easing.InQuad` | `cubic-bezier(.55,.085,.68,.53)` | coming down |
| glide | `Easing.InOutCubic` | `cubic-bezier(.65,0,.35,1)` | the jewel's flight |
| out | `Easing.OutCubic` | `cubic-bezier(.22,.61,.36,1)` | arriving, fading in |

| Spring | `spring` | `damping` | `mass` | `epsilon` | For |
| --- | --- | --- | --- | --- | --- |
| touch | 5.0 | 0.32 | 1.0 | 0.005 | a released tile or button |
| follow | 3.0 | 0.35 | 1.0 | 0.01 | pupils following a finger |

Squash and stretch is two `NumberAnimation`s on a `Scale` transform whose origin is the bottom centre of the item.
Transforms only (`x`, `y`, `scale`, `rotation`, `opacity`): no animation changes a layout's size, so nothing reflows.

## The effects

"Cue" is the name passed to `Feedback.cue()`; new names are marked *new*.

### Shake

| | |
| --- | --- |
| Trigger | The Shake button, a real shake, Space or a drag, as today |
| Motion | The box rotates through 0, -7, 6, -5, 4, -2, 0 degrees and lifts 14 px on every other step, 700 ms in all, each segment `InOutSine` |
| Cue | `rattle` at 0 ms; haptic: light taps, at most 8 a second |
| Reduced | The box stays still; the lid cross-fades open in 200 ms |

### Dice drop

| | |
| --- | --- |
| Trigger | The end of the shake |
| Motion | Each die starts 1.2 board heights above its cell, turned up to 35 degrees either way. Fall 380 ms (fall), reaching 0 degrees at impact. Squash to 1.12 x 0.86 in 80 ms. Rebound up 7 % of a tile at 0.97 x 1.04 in 110 ms (rise). Settle to 1.0 in 160 ms (settle) |
| Stagger | 55 ms between dice in a random order, reduced so the last starts no later than 700 ms after the first: `min(55, 700 / (n - 1))`. A 6 x 6 board takes as long as a 4 x 4 |
| Cue | `tile-landed` at each impact, pitched at random within 2 semitones; no more than one every 40 ms |
| Pip | happy, eyes on the board; asks for the words when the last die lands |
| Reduced | All dice fade in together over 200 ms |

### Tile press

| | |
| --- | --- |
| Trigger | A finger or key goes down on a tile |
| Motion | Scale to 0.93 in 90 ms (rise); the lip shrinks. On release without joining a path, spring *touch* back to 1.0 |
| Cue | None: the path's note is the answer |
| Reduced | The lip and shade change at once; no scale |

Buttons do the same with a 4 px sink instead of a scale, with the cue `tap`.

### Path growth

| | |
| --- | --- |
| Trigger | A tile joins the word |
| Motion | Fill to mango in 80 ms. Scale from 0.93 to 1.04 in 220 ms (pop). The order badge scales from 0 in 160 ms (pop), 40 ms later. The ribbon grows from the previous tile's centre to this one in 120 ms (out), under both tiles |
| Back-tracking | The last tile scales back to 1.0 in 150 ms and the ribbon shortens |
| Cue | `tile` with the position in the word. A rising pentatonic scale: 0, 2, 4, 7, 9, 12, 14, 16 semitones. Back-tracking plays the lower note. Haptic: light |
| Pip | look: the eyes follow the finger; the bubble spells the word as it grows |
| Reduced | Fill, badge and ribbon appear at once. The notes stay |

### Word found

| | |
| --- | --- |
| Trigger | A goal word is handed in |
| Motion | The word's tiles turn mint with a check. Each hops: up 18 % of a tile in 160 ms (rise), down in 140 ms (fall), squash 1.08 x 0.92 in 70 ms, settle in 150 ms (settle). They hold mint for 400 ms, then fade back over 200 ms |
| Stagger | 70 ms, in the order of the word |
| Cue | `word` at 0 ms; the word is spoken at 350 ms (*Sound it out*, as today). Haptic: one medium tap |
| Pip | cheer (below) |
| Reduced | The tiles turn mint with their checks for 900 ms. No hop |

### Jewel flight

| | |
| --- | --- |
| Trigger | 250 ms after a goal word is found |
| Motion | The word's jewel leaves the last tile at 0.4 scale and travels a quadratic Bézier to its slot, the control point 120 px above the higher end, 650 ms (glide), turning once. It grows to 1.5 at 40 % of the way and arrives at 1.0. The slot pops to 1.1 and settles in 300 ms, fills mint, the word appears and the count goes up. The slot returns to white after 1.6 s |
| In Qt Quick | `PathAnimation` with a `PathQuad`, parallel to `scale` and `rotation` animations, on an item in an overlay above the whole screen |
| Cue | *new* `jewel` on arrival |
| Right to left | The same: the path runs from where the tile is to where the slot is |
| Reduced | No flight. The slot cross-fades to filled over 200 ms; the cue still plays |

### Bonus word

| | |
| --- | --- |
| Trigger | A real word that is not a goal word |
| Motion | As *word found* for the tiles; a gold star flies to the bonus cell in 550 ms; the word's chip scales in over 260 ms (pop) |
| Cue | *new* `bonus` |
| Pip | happy, 1.2 s |
| Reduced | The chip fades in over 200 ms |

### Not a word

| | |
| --- | --- |
| Trigger | The letters handed in are not a word |
| Motion | The tiles take a dashed ring and a cross badge and wiggle through 0, -6, 5, -3, 2, 0 degrees, shifting 5 % of a tile side to side, 360 ms. They hold 600 ms and return |
| Cue | **None, as today.** A miss is never scolded |
| Pip | thinking, for as long as the mark shows: "Hmm, not that one." |
| Reduced | The ring and cross show for 900 ms. No wiggle |

A real word that does not count on a phonics board keeps today's soft `tick` and no mark.

### Hint pulse

| | |
| --- | --- |
| Trigger | Help me |
| Motion | The start tile's ring arrives from 1.25 scale in 300 ms (out), the tile pulses to 1.08 three times at 900 ms each (`InOutSine`) and then stays still with its ring. When the parent allows two letters, the second ring appears 400 ms later and does not pulse |
| Total | 3.0 s, then nothing moves |
| Cue | *new* `hint`; the clue is spoken |
| Pip | thinking; says the category clue |
| Reduced | Both rings appear at once |

### Board cleared

| | |
| --- | --- |
| Trigger | The last jewel lands, then 200 ms |
| Motion | A wave: every tile hops, 60 ms apart by diagonal. 120 pieces of confetti burst from the top of the board with gravity 1400 px/s², fading out in their last 400 ms, all gone at 1.8 s. Pip cheers. The summary sheet arrives at 1.5 s |
| In Qt Quick | `QtQuick.Particles` (an `Emitter` with `Gravity`, one burst), confined to the window |
| Cue | `cleared` at 0 ms; haptic: double tap. *Celebration sounds* Quiet or Off apply, as today |
| Reduced | No wave and no confetti. The sheet cross-fades in after 600 ms |

Tapping anywhere during the burst brings the sheet at once.

### Screen transitions

| | |
| --- | --- |
| Forward | The new screen slides 40 px in from the trailing edge while fading in, 320 ms (out); the old one fades out in 120 ms |
| Back | The same from the leading edge. Right to left mirrors both |
| Sheet | Rises 48 px and scales from 0.96, 320 ms (settle); the scrim fades in over 200 ms. It leaves in 120 ms |
| Cue | None beyond the button's `tap` |
| Reduced | A 120 ms cross-fade |

### Pip: idle

| | |
| --- | --- |
| Motion | Breathing: scale to 0.985 x 1.03 and back, 1600 ms, **three times, then still**. It starts again 1.5 s after the next touch |
| Asleep | After 45 s with no touch Pip changes to *sleepy*, once, and does not move. The next touch wakes Pip |
| Cue | None |
| Reduced | Still |

### Pip: blink

| | |
| --- | --- |
| Motion | The eyes close for 180 ms, every 3 to 6 s (random), only while idle, and not at all after 30 s with no touch |
| Reduced | No blink |

### Pip: look

| | |
| --- | --- |
| Trigger | A finger on the board |
| Motion | The pupils move toward the finger by up to 5 units of Pip's 100-unit grid, `distance / 40`, with the *follow* spring. They return 600 ms after the finger lifts |
| Reduced | The eyes stay centred |

### Pip: cheer

| | |
| --- | --- |
| Trigger | A goal word; a cleared board (twice) |
| Motion | Crouch to 1.12 x 0.86 in 90 ms; leap 22 % of Pip's height at 0.94 x 1.1 in 200 ms (rise); fall 180 ms (fall); squash 1.1 x 0.9 for 80 ms; settle in 200 ms (settle). Hands up for 1.2 s |
| Cue | Part of `word` |
| Reduced | Pip's face changes to cheer for 1.2 s |

## For the implementation

* The durations are tokens: `Theme` gets them from [lagoon-tokens.json](lagoon-tokens.json), and `Theme.ms(full,
  reduced)` keeps deciding which form runs.
* One `MotionLayer` item over the screen owns everything that flies (jewels, stars, confetti), so a celebration
  survives the layout under it.
* A celebration is cancellable: leaving the screen stops it and leaves the state as if it had finished. The word is
  recorded when it is handed in, not when the jewel lands.
* Tests assert end states, not frames: with reduced motion on, every effect reaches its end state within 200 ms (or
  its stated hold).
* Frame budget: 60 frames a second on the lowest tablet supported. Confetti is the only particle system; the tile
  shadow is a pre-drawn image, not a live blur.
