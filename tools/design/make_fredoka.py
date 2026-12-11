#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Cut the static Fredoka files of assets/fonts from the variable font in the Lagoon design package.

    python3 tools/design/make_fredoka.py

Fredoka is published as one variable font (weight 300 to 700, width 75 to 125). Lagoon uses three
weights at the normal width (docs/design/lagoon/DESIGN.md, section 5: Medium 500 for labels, SemiBold
600 for titles and buttons, Bold 700 for the display role). Qt picks a weight by the family name and
the file's OS/2 weight class, so each is a static font of its own, as make_fonts.py does for Pixelify
Sans: the same family, "Fredoka", with the weight class of its instance.

Needs fontTools (pip install fonttools). The upstream file is google/fonts, ofl/fredoka, under the SIL
Open Font License 1.1, which names no Reserved Font Name, so the instances keep the name.
"""

from __future__ import annotations

from pathlib import Path

from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ROOT = Path(__file__).resolve().parents[2]
VARIABLE = ROOT / "docs/design/lagoon/fonts/Fredoka-Variable.ttf"
OUT = ROOT / "assets/fonts"
INSTANCES = ((500, "Medium"), (600, "SemiBold"), (700, "Bold"))


def set_name(font: TTFont, name_id: int, value: str) -> None:
    table = font["name"]
    table.removeNames(nameID=name_id)
    table.setName(value, name_id, 3, 1, 0x409)


def main() -> int:
    for weight, style in INSTANCES:
        font = instancer.instantiateVariableFont(TTFont(VARIABLE), {"wght": weight, "wdth": 100})
        bold = style == "Bold"
        # RIBBI naming: names 1 and 2 are the style-linked pair, 16 and 17 the typographic ones.
        set_name(font, 1, "Fredoka" if bold else f"Fredoka {style}")
        set_name(font, 2, "Bold" if bold else "Regular")
        set_name(font, 4, f"Fredoka {style}")
        set_name(font, 6, f"Fredoka-{style}")
        set_name(font, 16, "Fredoka")
        set_name(font, 17, style)
        font["OS/2"].usWeightClass = weight
        selection = font["OS/2"].fsSelection & ~0x61
        font["OS/2"].fsSelection = selection | (0x20 if bold else 0x40)
        font["head"].macStyle = (font["head"].macStyle & ~1) | (1 if bold else 0)
        # The same input gives the same bytes: no timestamp of this run.
        font.recalcTimestamp = False
        target = OUT / f"Fredoka-{style}.ttf"
        font.save(target)
        print(f"wrote {target} ({target.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
