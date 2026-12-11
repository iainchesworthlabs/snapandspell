#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Lagoon's art, drawn in code as SVG: Pip, the ten jewels, the icons and the application icon."""

import json
import math
import pathlib

HERE = pathlib.Path(__file__).resolve().parent.parent
TOKENS = json.loads((HERE / "lagoon-tokens.json").read_text(encoding="utf-8"))
JEWELS = {k: v for k, v in TOKENS["jewel"].items() if k != "note"}
INK = TOKENS["color"]["brand"]["ink"]

# --------------------------------------------------------------------------- Pip
# Pip is drawn on a 100 x 100 grid: a soft five-sided jewel with a lighter crown facet, two large eyes,
# a small mouth and two hands that only show when they have something to do.

PIP_STATES = ("idle", "look", "blink", "happy", "cheer", "thinking", "sleepy")

PIP_BODY = (
    "M43.5 9.5 Q50 4.5 56.5 9.5 L84 30 Q90.5 35 88.5 42.5 L77.5 79 Q75.5 86 68.5 88 "
    "Q50 93.5 31.5 88 Q24.5 86 22.5 79 L11.5 42.5 Q9.5 35 16 30 Z"
)
PIP_FILL, PIP_EDGE, PIP_CROWN, PIP_CHEEK = "#FF5D8F", "#8E1D49", "#FF9BBB", "#FFC4D8"


def _eye(cx, state, dx, dy, side):
    """One eye. side is -1 (left) or 1 (right)."""
    if state == "blink":
        return f'<path d="M{cx-9} 52 Q{cx} 58 {cx+9} 52" fill="none" stroke="{INK}" stroke-width="4.5" stroke-linecap="round"/>'
    if state in ("happy", "cheer"):
        return f'<path d="M{cx-9} 55 Q{cx} 43 {cx+9} 55" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>'
    white = f'<circle cx="{cx}" cy="51" r="12" fill="#fff" stroke="{PIP_EDGE}" stroke-width="2"/>'
    if state == "sleepy":
        pupil = f'<circle cx="{cx}" cy="55" r="5.5" fill="{INK}"/>'
        lid = (f'<path d="M{cx-12.8} 51 A12.8 12.8 0 0 1 {cx+12.8} 51 Z" fill="{PIP_FILL}"/>'
               f'<path d="M{cx-12.5} 51 H{cx+12.5}" stroke="{PIP_EDGE}" stroke-width="3" stroke-linecap="round"/>')
        return white + pupil + lid
    if state == "thinking":
        dx, dy = 3.5, -4.5
    return (white + f'<g class="pupil"><circle cx="{cx+dx}" cy="{51+dy}" r="6.8" fill="{INK}"/>'
            f'<circle cx="{cx+dx+2.4}" cy="{51+dy-2.6}" r="2.3" fill="#fff"/></g>')


def pip(state="idle", size=96, look=(-4, 3), shadow=True, cls=""):
    """Pip as an inline SVG. state is one of PIP_STATES; look moves the pupils in the 'look' state."""
    if state not in PIP_STATES:
        raise ValueError(state)
    dx, dy = look if state == "look" else (0, 0.5)
    mouth = {
        "idle": f'<path d="M42 69 Q50 76 58 69" fill="none" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>',
        "look": f'<path d="M43 70 Q50 75 57 70" fill="none" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>',
        "blink": f'<path d="M42 69 Q50 76 58 69" fill="none" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>',
        "happy": f'<path d="M39 66 Q50 85 61 66 Z" fill="{INK}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/><path d="M45 75 Q50 71 55 75 Q50 78 45 75Z" fill="#FF7B6B"/>',
        "cheer": f'<path d="M38 64 Q50 90 62 64 Z" fill="{INK}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/><path d="M44 76 Q50 71 56 76 Q50 81 44 76Z" fill="#FF7B6B"/>',
        "thinking": f'<path d="M44 72 Q50 70 57 71" fill="none" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>',
        "sleepy": f'<ellipse cx="50" cy="72" rx="4" ry="4.5" fill="{INK}"/>',
    }[state]
    hand = lambda x, y, r: (f'<ellipse cx="{x}" cy="{y}" rx="8.5" ry="7" transform="rotate({r} {x} {y})" '
                            f'fill="{PIP_FILL}" stroke="{PIP_EDGE}" stroke-width="3"/>')
    hands, extra = "", ""
    if state == "cheer":
        hands = hand(8, 24, -40) + hand(92, 24, 40)
        spark = lambda x, y, s: (f'<path d="M{x} {y-s} L{x+s*.3} {y-s*.3} L{x+s} {y} L{x+s*.3} {y+s*.3} L{x} {y+s} '
                                 f'L{x-s*.3} {y+s*.3} L{x-s} {y} L{x-s*.3} {y-s*.3}Z" fill="#FFC83D" stroke="#9A6400" stroke-width="1"/>')
        extra = spark(22, 7, 6) + spark(80, 8, 5) + spark(96, 55, 4.5)
    elif state == "thinking":
        hands = hand(66, 83, -20)
        extra = ('<circle cx="83" cy="19" r="3" fill="#fff"/><circle cx="90" cy="11" r="4.2" fill="#fff"/>'
                 '<circle cx="97" cy="1" r="5" fill="#fff"/>')
    elif state == "sleepy":
        extra = '<circle cx="84" cy="22" r="3.2" fill="#fff" opacity=".9"/><circle cx="92" cy="12" r="5" fill="#fff" opacity=".9"/>'
    ground = '<ellipse class="pipshadow" cx="50" cy="95" rx="27" ry="4.5" fill="#04242E" opacity=".28"/>' if shadow else ""
    return (
        f'<svg class="pip {cls}" width="{size}" height="{size}" viewBox="0 0 100 100" overflow="visible" aria-hidden="true">'
        f'{ground}<g class="pipbody">'
        f'<path d="{PIP_BODY}" fill="{PIP_FILL}" stroke="{PIP_EDGE}" stroke-width="3.5" stroke-linejoin="round"/>'
        f'<path d="M45 12 Q50 9 55 12 L82 32 Q86 36 81 36.5 Q50 43 19 36.5 Q14 36 18 32 Z" fill="{PIP_CROWN}"/>'
        f'<path d="M30 26 L44 15.5" stroke="#fff" stroke-width="4" stroke-linecap="round" opacity=".85"/>'
        f'<circle cx="23" cy="66" r="5" fill="{PIP_CHEEK}"/><circle cx="77" cy="66" r="5" fill="{PIP_CHEEK}"/>'
        f'{_eye(35, state, dx, dy, -1)}{_eye(65, state, dx, dy, 1)}{mouth}{hands}</g>{extra}</svg>'
    )


# --------------------------------------------------------------------------- jewels
def _poly(points):
    return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in points) + " Z"


def _ngon(n, r, cx=16, cy=16, start=-90):
    return _poly([(cx + r * math.cos(math.radians(start + i * 360 / n)), cy + r * math.sin(math.radians(start + i * 360 / n))) for i in range(n)])


_SHAPES = {
    "pentagon": _ngon(5, 14.5, cy=17),
    "heart": "M16 29 C6 22 2 17 2 11.5 C2 7 5.5 4 9.5 4 C12.5 4 15 5.8 16 8.5 C17 5.8 19.5 4 22.5 4 C26.5 4 30 7 30 11.5 C30 17 26 22 16 29Z",
    "diamond": _poly([(16, 1.5), (29, 16), (16, 30.5), (3, 16)]),
    "drop": "M16 2 C20 9 27 14 27 20 C27 26 22 30 16 30 C10 30 5 26 5 20 C5 14 12 9 16 2Z",
    "oval": "M16 5 C25 5 31 10 31 16 C31 22 25 27 16 27 C7 27 1 22 1 16 C1 10 7 5 16 5Z",
    "round": "M16 2.5 A13.5 13.5 0 1 1 15.99 2.5Z",
    "cushion": "M10 3.5 H22 Q28.5 3.5 28.5 10 V22 Q28.5 28.5 22 28.5 H10 Q3.5 28.5 3.5 22 V10 Q3.5 3.5 10 3.5Z",
    "leaf": "M4 28 C2 13 12 3 29 3 C29 20 19 30 4 28Z",
    "triangle": _poly([(16, 2.5), (30.5, 28), (1.5, 28)]),
    "hexagon": _ngon(6, 15, start=0),
    "star": _poly([(16 + (15 if i % 2 == 0 else 7) * math.cos(math.radians(-90 + i * 36)),
                    17 + (15 if i % 2 == 0 else 7) * math.sin(math.radians(-90 + i * 36))) for i in range(10)]),
}


def jewel(family, size=32, empty=False, cls=""):
    """A word family's jewel. empty is the socket waiting for it: the same outline, dashed."""
    j = JEWELS[family]
    d = _SHAPES[j["shape"]]
    if empty:
        inner = f'<path d="{d}" fill="none" stroke="currentColor" stroke-width="2" stroke-dasharray="3.5 3" stroke-linejoin="round"/>'
    else:
        inner = (f'<path d="{d}" fill="{j["fill"]}" stroke="{j["edge"]}" stroke-width="2.2" stroke-linejoin="round"/>'
                 f'<path d="{d}" fill="#fff" opacity=".5" transform="translate(16 12) scale(.5 .34) translate(-16 -16)"/>'
                 f'<circle cx="12" cy="11" r="1.8" fill="#fff"/>')
    return f'<svg class="jewel {cls}" width="{size}" height="{size}" viewBox="0 0 32 32" aria-hidden="true">{inner}</svg>'


# --------------------------------------------------------------------------- icons
# A 24 x 24 grid, round caps, 2.6 stroke. One table, as Icon.qml has.
ICONS = {
    "back": '<path d="M14.5 5 L7.5 12 L14.5 19"/>',
    "forward": '<path d="M9.5 5 L16.5 12 L9.5 19"/>',
    "close": '<path d="M6 6 L18 18 M18 6 L6 18"/>',
    "check": '<path d="M4.5 12.5 L9.5 17.5 L19.5 7"/>',
    "person": '<circle cx="12" cy="8" r="4"/><path d="M4.5 20.5 C5.5 15.5 8.5 14 12 14 S18.5 15.5 19.5 20.5"/>',
    "camera": '<path d="M3 8.5 H7 L9 5.5 H15 L17 8.5 H21 V19 H3Z"/><circle cx="12" cy="13.5" r="3.6"/>',
    "boards": '<rect x="4" y="4" width="6.5" height="6.5" rx="1.5"/><rect x="13.5" y="4" width="6.5" height="6.5" rx="1.5"/><rect x="4" y="13.5" width="6.5" height="6.5" rx="1.5"/><rect x="13.5" y="13.5" width="6.5" height="6.5" rx="1.5"/>',
    "gem": '<path d="M7 4 H17 L22 10 L12 21 L2 10Z M2 10 H22"/>',
    "help": '<path d="M9 18 H15 M10 21.5 H14"/><path d="M12 2.5 A6.8 6.8 0 0 0 8 14.8 C8.8 15.5 9 16 9 18 H15 C15 16 15.2 15.5 16 14.8 A6.8 6.8 0 0 0 12 2.5Z"/>',
    "shake": '<rect x="7.5" y="5" width="9" height="14" rx="2.5" transform="rotate(12 12 12)"/><path d="M2.5 9 V15 M21.5 9 V15"/>',
    "retry": '<path d="M19.5 12 A7.5 7.5 0 1 1 17 6.4"/><path d="M17.5 2.5 V7 H13"/>',
    "turn": '<path d="M4.5 12 A7.5 7.5 0 1 1 7 17.6"/><path d="M6.5 21.5 V17 H11"/>',
    "keyboard": '<rect x="2.5" y="6" width="19" height="12" rx="2.5"/><path d="M6 10 H6.1 M10 10 H10.1 M14 10 H14.1 M18 10 H18.1 M8 14 H16"/>',
    "star": '<path d="M12 3 L14.7 8.8 L21 9.5 L16.3 13.8 L17.6 20 L12 16.9 L6.4 20 L7.7 13.8 L3 9.5 L9.3 8.8Z"/>',
    "sound": '<path d="M4 9.5 H8 L13 5 V19 L8 14.5 H4Z"/><path d="M16.5 9 Q18.5 12 16.5 15 M19.5 6.5 Q23 12 19.5 17.5"/>',
    "clock": '<circle cx="12" cy="12" r="8.5"/><path d="M12 7 V12 L15.5 14"/>',
    "lock": '<rect x="5" y="10.5" width="14" height="10" rx="2.5"/><path d="M8 10.5 V7.5 A4 4 0 0 1 16 7.5 V10.5"/>',
    "info": '<circle cx="12" cy="12" r="8.5"/><path d="M12 11 V16.5 M12 7.5 H12.1"/>',
    "play": '<path d="M8 5 L19 12 L8 19Z" fill="currentColor"/>',
    "home": '<path d="M3.5 11 L12 4 L20.5 11 M6 9.5 V20 H18 V9.5"/>',
    "question": '<path d="M8.5 9 C8.5 4 15.5 4 15.5 9 C15.5 12 12 12 12 15 M12 19.5 H12.1"/>',
    "trash": '<path d="M4 7 H20 M9 7 V4.5 H15 V7 M6.5 7 L7.5 20 H16.5 L17.5 7"/>',
}


def icon(name, size=24):
    return (f'<svg class="icon" width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" '
            f'stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{ICONS[name]}</svg>')


# --------------------------------------------------------------------------- application icon
def app_icon(size=1024, variant="master"):
    """The icon master: Pip's face filling a lagoon square. No text, every pixel opaque.

    variant "foreground" is Pip alone on a transparent square, scaled into the middle that no Android
    launcher mask cuts. variant "macos" is the master as a rounded tile inside a transparent margin,
    because macOS does not round an icon itself."""
    brand = TOKENS["color"]["brand"]
    master = f"""<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 1024 1024">
  <!-- SPDX-License-Identifier: GPL-3.0-or-later -->
  <defs>
    <linearGradient id="sea" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="{brand['lagoon']}"/>
      <stop offset="1" stop-color="{brand['deep']}"/>
    </linearGradient>
  </defs>
  <rect width="1024" height="1024" fill="url(#sea)"/>
  <ellipse cx="512" cy="870" rx="290" ry="52" fill="#04242E" opacity=".35"/>
  <path d="M447 150 Q512 100 577 150 L850 352 Q912 400 891 474 L789 806 Q768 868 704 884 Q512 936 320 884 Q256 868 235 806 L133 474 Q112 400 174 352 Z" fill="{PIP_FILL}" stroke="{PIP_EDGE}" stroke-width="34" stroke-linejoin="round"/>
  <path d="M462 176 Q512 142 562 176 L828 374 Q866 408 822 414 Q512 478 202 414 Q158 408 196 374 Z" fill="{PIP_CROWN}"/>
  <path d="M318 316 L446 220" stroke="#fff" stroke-width="40" stroke-linecap="round" opacity=".85"/>
  <circle cx="250" cy="668" r="48" fill="{PIP_CHEEK}"/>
  <circle cx="774" cy="668" r="48" fill="{PIP_CHEEK}"/>
  <circle cx="370" cy="540" r="120" fill="#fff" stroke="{PIP_EDGE}" stroke-width="18"/>
  <circle cx="654" cy="540" r="120" fill="#fff" stroke="{PIP_EDGE}" stroke-width="18"/>
  <circle cx="384" cy="550" r="70" fill="{INK}"/>
  <circle cx="640" cy="550" r="70" fill="{INK}"/>
  <circle cx="410" cy="522" r="25" fill="#fff"/>
  <circle cx="666" cy="522" r="25" fill="#fff"/>
  <path d="M424 716 Q512 828 600 716 Z" fill="{INK}" stroke="{INK}" stroke-width="30" stroke-linejoin="round"/>
</svg>
"""
    if variant == "foreground":
        head = master[:master.index("  <defs>")]
        figure = master[master.index("  <ellipse") : master.rindex("</svg>")]
        opening = '  <g transform="translate(512 512) scale(.72) translate(-512 -518)">'
        return "".join((head, opening, chr(10), figure, "  </g>", chr(10), "</svg>", chr(10)))
    if variant == "macos":
        head = master[:master.index("  <defs>")]
        inner = master[master.index("  <defs>") : master.rindex("</svg>")]
        clip = '  <clipPath id="tile"><rect x="100" y="100" width="824" height="824" rx="185"/></clipPath>'
        group = '  <g clip-path="url(#tile)"><g transform="translate(100 100) scale(.8047)">'
        return "".join((head, clip, chr(10), group, chr(10), inner, "  </g></g>", chr(10), "</svg>", chr(10)))
    return master
