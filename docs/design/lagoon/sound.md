# Lagoon sound brief

Status: draft 1 for sign-off, with [Lagoon](DESIGN.md). A brief for the session that makes the sounds. No sound
file changes with this page.

## Character

Wooden, watery and warm: a marimba, a kalimba, soft hand percussion, a water drop. Think of a good wooden toy in a
quiet room. Never arcade: no square waves, no coin sounds, no sirens, no buzzer, no slot-machine runs. Nothing that
a parent at the same table would ask to have turned off.

* Every pitched cue is in one key (G major pentatonic: G A B D E), so any two that overlap agree.
* Soft attack (5 ms or more), no energy that bites above 8 kHz, nothing below 120 Hz (a tablet speaker cannot play
  it).
* Loudness: cues peak at -6 dBFS and sit around -18 LUFS short-term; the music bed sits at -30 LUFS and ducks a
  further 8 dB under speech.
* Speech always wins: a spoken word is never covered by a cue.

## Cues

The names are `Feedback.cue()` kinds. *New* cues need a row in the policy (`sns::plan_cue`) and its tests, which is
the implementing session's change to make.

| Cue | When | Sound | Length | Variants | Setting |
| --- | --- | --- | --- | --- | --- |
| `rattle` | The box shakes | Wooden dice tumbling in a wooden box, with a lid knock at the end | 700 ms | 3 takes | Sound |
| `tile-landed` | A die lands | One soft wooden knock | under 120 ms | 4 takes, pitched ±2 semitones | Sound |
| `tile` | A letter joins the word | A marimba note that climbs with the word: G4 A4 B4 D5 E5 G5 A5 B5 | 220 ms | 8 notes | Sound |
| `word` | A goal word | A quick rising four-note flourish, kalimba, with a small shaker | 500 ms | 3 | Celebration sounds |
| `jewel` (new) | The jewel reaches its slot | A single bright glass chime | 500 ms | 1 | Celebration sounds |
| `bonus` (new) | A bonus word | Two notes up and a water drop: smaller than `word`, clearly different | 400 ms | 2 | Celebration sounds |
| `hint` (new) | Help me | A gentle two-note question, rising | 450 ms | 1 | Sound |
| `tick` | A real word not on this phonics board | A soft wood block | 80 ms | 1 | Sound |
| `chime` | A new best | Three bell notes | 700 ms | 1 | Celebration sounds |
| `cleared` | The board is cleared | A short tune of about seven notes that resolves, marimba and kalimba, a soft cymbal swell. It should make a child look up, not jump | 1.4 s | 2 | Celebration sounds |
| `tap` | A button | A small bubble pop | under 80 ms | 2 | Sound |
| `pip` (new) | Pip arrives on Home | A two-syllable chirp, friendly, wordless | 300 ms | 3 | Sound |

A word that is not a word makes **no sound**, as today.

## The music bed

One calm loop for Home, the box and the collection.

* Marimba or felt piano with a soft pad and very light percussion; around 80 beats a minute; G major pentatonic, so
  the cues sit inside it. No melody a child would be left singing, no build, no drop, no voice.
* 60 to 90 seconds, looping without a seam. It fades in over 2 s.
* **It stops while a board is being played**, so that letters, words and the child's own sounding-out are heard.
* It plays for at most 3 minutes without a touch, then fades out.
* It is a new setting, *Music*: On or Off, **off by default** until the owner decides, under the same Sound switch.

## Voice

Words and Pip's sentences stay on the platform's speech engine until recordings exist. If Pip is recorded, one warm,
unhurried adult voice, not a squeaky character voice: a child is learning pronunciation from it. Letter sounds
(phonemes) remain the literacy reviewer's job and are not part of this brief.

## Delivery

* WAV, 44.1 kHz, 16 bit, mono, trimmed, in `assets/sounds` under the names `assets/sounds/README.md` already uses
  plus the new ones. Music as one compressed loop in the format Qt Multimedia plays on every target (check the web
  build before choosing).
* Every file's source and licence recorded in `assets/sounds/README.md` and the notices: made by the project, or CC0,
  or bought with a licence that allows redistribution in a GPL application. No sound under a licence that forbids
  modification or redistribution.
* The whole set under 1.5 MB, for the web build.
