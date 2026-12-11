# The sounds

The Lagoon sound set ([sound brief](../../docs/design/lagoon/sound.md)): wood, water and warmth, every pitched sound
in G major pentatonic.

## Source and licence

Every file here is made by [`tools/design/make_sounds.py`](../../tools/design/make_sounds.py) from sine waves and
seeded noise. Nothing is recorded, sampled, bought or downloaded. The files are the project's own work, under
GPL-3.0-or-later with the rest of the repository (`REUSE.toml`; `notices/fragments/assets.txt`).

## Regenerate and check

```
python3 tools/design/make_sounds.py            # write the files
python3 tools/design/make_sounds.py --report   # write them and print length, peak and loudness
python3 tools/design/make_sounds.py --check    # compare; what the data.sounds test runs
```

Python 3, standard library only. The same script writes the same bytes. `--check` also fails if the cue policy
(`libs/core/src/feedback.cpp`) or the resource list (`apps/app/CMakeLists.txt`) names a file the script does not
make. Do not edit a WAV by hand: change the script.

## The files

A cue with several takes plays them in turn, except `tile`, whose take is the tile's place in the word. Which cue
plays which file, how loudly and under which setting is `sns::plan_cue`.

| File | Cue | When | What it is | Length |
| --- | --- | --- | --- | --- |
| `tap`, `tap-2` | `tap` | A button | A bubble pop sliding up to G5 / A5 | 75 ms |
| `rattle`, `-2`, `-3` | `rattle` | The box shakes | Wooden dice tumbling, then the lid knocks shut | 700 ms |
| `land`, `-2`, `-3`, `-4` | `tile-landed` | A die lands | One wooden knock around D5, from 2 semitones below to 2 above | 110 ms |
| `letter`, `-2` … `-8` | `tile` | A letter joins the word | Marimba: G4 A4 B4 D5 E5 G5 A5 B5 | 220 ms |
| `cheer`, `-2`, `-3` | `word` | A goal word | Four rising kalimba notes with a shaker: G4 B4 D5 G5, then A4 D5 E5 A5, then B4 D5 G5 B5 | 500 ms |
| `jewel` | `jewel` | The jewel reaches its slot | A glass chime, D6 | 500 ms |
| `bonus`, `bonus-2` | `bonus` | A bonus word | Two marimba notes up (D5 E5 / E5 G5), then a water drop | 400 ms |
| `hint` | `hint` | Help me | Kalimba A4 then E5, lifting at the end like a question | 450 ms |
| `tick` | `tick` | A real word not on this board | A soft wood block, B4 | 80 ms |
| `chime` | `chime` | A new best | Three bell notes: G5 B5 D6 | 700 ms |
| `cleared`, `cleared-2` | `cleared` | The board is cleared | Seven marimba and kalimba notes coming home to a G chord, with a soft cymbal swell | 1.4 s |
| `pip`, `-2`, `-3` | `pip` | Pip arrives on Home | A two-syllable chirp | 300 ms |
| `already` | `already` | A word already found | B4 twice, the second softer | 300 ms |
| `not-a-word` | `not-a-word` | Letters that make no word | One low round drop and a quiet D4. The brief has this moment silent, so no screen plays it unless that is changed | 240 ms |
| `screen` | `screen` | One screen gives way to another | A small wash of water over a note sliding D5 to G5 | 280 ms |
| `music-home` | (the music bed) | Home, with Music on | A 20-bar loop at 80 beats a minute: soft pad, sparse marimba, a very light shaker | 60 s |

## Format

The cues are 16-bit PCM mono WAV at 22050 Hz. The brief asks for 44100 Hz; nothing here goes above 8 kHz, so the
higher rate would double the size and add nothing to hear.

The bed is 8-bit µ-law mono WAV at 11025 Hz: Qt Multimedia and the browser both decode it, it loops without a gap
(compressed formats pad their ends), and the script can write it exactly with no encoder.

All are compiled into the application as `:/sounds/<name>.wav`, so no file of them is installed. Together they are
1.24 MB (0.93 MB gzipped).

## Levels

Cues peak at or below -6 dBFS and aim for -18 LUFS over their loudest 400 ms. Short percussive ones (`tap`, `land`,
`tick`, `rattle`) reach the peak ceiling first and measure -22 to -28; the quieter moments (`bonus`, `already`,
`not-a-word`, `screen`) aim 2 to 4 LU lower on purpose. The player then applies the cue's own volume. The bed is
-30 LUFS over the loop, and the player takes it down 8 dB more while anything is spoken.

## Still to come

The phoneme clips and any recorded voice are the literacy reviewer's job
([Phonics design](../../docs/design/phonics.md)) and are not part of this set.
