# Lagoon: design package

The look of Snap and Spell 1.0, signed off on 2026-12-11 and built; it has been the program's only look since 2026-12-12. These files are design material, not production
code. Start with [DESIGN.md](DESIGN.md).

```text
DESIGN.md                 principles, tokens, type, components, tile states, Pip, screens, the old Theme.qml mapping,
                          the icon, what was decided (start here)
motion.md                 every effect: timing, curve, stagger, sound cue, reduced form
motion.html               the playing screen, moving; open in a browser (generated)
sound.md                  the brief for the sound cues and the music bed
lagoon-tokens.json        every value: colour (day and night), jewels, shape, type, motion, contrast pairs
lagoon.css                generated from the tokens
gallery.html              every screen at every size (generated)
screens/                  one HTML page for each screen and size (generated)
screenshots/              each page as a PNG, and face-choice.png
pip/                      Pip's seven states as SVG (generated)
icon/                     the app icon: master, Android foreground, macOS tile (generated)
fonts/                    Fredoka and the Noto Sans Hebrew subset, each with its licence; Andika is read from
                          ../toybox/fonts
source/art.py             Pip, the jewels, the icons and the app icon, drawn in code
source/kit.py             the mockups' components, style sheet and screen registry
source/screens_*.py       the screens, by area
source/make_mockups.py    writes the generated files
source/motion.py          writes motion.html from motion_template.html
source/render.py          renders screens/ to screenshots/ with a headless Edge or Chrome (needs Pillow)
source/contrast.py        checks the contrast ratios in the tokens
```

Rebuild, from the repository's root:

```text
python3 docs/design/lagoon/source/render.py
python3 docs/design/lagoon/source/contrast.py
```

The Chinese and Japanese pages use the application's own font subsets in `assets/fonts`, so they show their final
faces only when the page is opened from a checkout of the repository. Strings the application does not have yet are
in the mockups in English or in a mechanical, unreviewed translation.

Fredoka is from [google/fonts](https://github.com/google/fonts/tree/main/ofl/fredoka), under the SIL Open
Font License 1.1 (`fonts/Fredoka-OFL.txt`). The application bundles static cuts of it (`assets/fonts`, made by `tools/design/make_fredoka.py`).
