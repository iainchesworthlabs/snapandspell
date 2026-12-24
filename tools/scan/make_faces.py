#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Turns the capitals of a typeface into the outline tables the scanner reads.

The reader's templates and the benchmark's rendered dice are drawn from these
tables (libs/scan/include/sns/scan/outline_face.hpp). Only 27 shapes a face are
taken: A to Z, and Qu as a Q beside a lower-case u. A glyph is flattened to
polygons, in units of 1000 to the cap height, centred on its own bounding box,
y down.

    python tools/scan/make_faces.py                 # remake the committed tables
    python tools/scan/make_faces.py --text FONT.ttf --out FILE.face
                                                    # one font, for the benchmark's --face

The second form is for a font that may not be committed (the one on a set of
real dice, or a system font): the benchmark draws its dice with it and nothing of
it enters the repository.

Needs fontTools (pip install fonttools). DejaVu Sans Bold is taken from
matplotlib's copy, Lato Bold from the system's fonts; give --dejavu and --lato to
name other copies. docs/design/scanner.md, "Typefaces", records each source and
licence.
"""

from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path

from fontTools.pens.basePen import BasePen
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[2]
LETTERS = [chr(c) for c in range(ord("A"), ord("Z") + 1)] + ["QU"]
CAP = 1000
# A glyph wider than this many cap heights is narrowed to it (only Qu, in practice).
MAX_WIDTH = 1.40


class FlattenPen(BasePen):
    """Collects a glyph's contours as polygons."""

    def __init__(self, glyph_set, steps: int):
        super().__init__(glyph_set)
        self.steps = steps
        self.contours: list[list[tuple[float, float]]] = []
        self.current: list[tuple[float, float]] = []

    def _moveTo(self, p):
        self._flush()
        self.current = [p]

    def _lineTo(self, p):
        self.current.append(p)

    def _curveToOne(self, p1, p2, p3):
        p0 = self.current[-1]
        for k in range(1, self.steps + 1):
            t = k / self.steps
            u = 1 - t
            self.current.append(
                tuple(
                    u * u * u * p0[i] + 3 * u * u * t * p1[i] + 3 * u * t * t * p2[i] + t * t * t * p3[i]
                    for i in (0, 1)
                )
            )

    def _qCurveToOne(self, p1, p2):
        p0 = self.current[-1]
        for k in range(1, self.steps + 1):
            t = k / self.steps
            u = 1 - t
            self.current.append(tuple(u * u * p0[i] + 2 * u * t * p1[i] + t * t * p2[i] for i in (0, 1)))

    def _closePath(self):
        self._flush()

    def _endPath(self):
        self._flush()

    def _flush(self):
        if len(self.current) >= 3:
            self.contours.append(self.current)
        self.current = []


def contours_of(font: TTFont, char: str):
    glyph_set = font.getGlyphSet()
    name = font.getBestCmap().get(ord(char))
    if name is None:
        raise SystemExit(f"the font has no glyph for {char!r}")
    pen = FlattenPen(glyph_set, steps=6)
    glyph_set[name].draw(pen)
    return pen.contours, glyph_set[name].width


def bounds(contours):
    xs = [p[0] for c in contours for p in c]
    ys = [p[1] for c in contours for p in c]
    return min(xs), min(ys), max(xs), max(ys)


def simplify(contour, tolerance: float):
    """Drops points that sit on the line between their neighbours."""
    out = list(contour)
    changed = True
    while changed and len(out) > 3:
        changed = False
        i = 0
        while i < len(out) and len(out) > 3:
            a, b, c = out[i - 1], out[i], out[(i + 1) % len(out)]
            dx, dy = c[0] - a[0], c[1] - a[1]
            length = (dx * dx + dy * dy) ** 0.5
            if length < 1e-9:
                off = ((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2) ** 0.5
            else:
                off = abs(dx * (b[1] - a[1]) - dy * (b[0] - a[0])) / length
            if off < tolerance:
                del out[i]
                changed = True
            else:
                i += 1
    return out


def glyphs_of(path: Path):
    font = TTFont(path)
    cap_top = bounds(contours_of(font, "H")[0])[3]
    scale = CAP / cap_top
    out = []
    for letters in LETTERS:
        if letters == "QU":
            q, advance = contours_of(font, "Q")
            u, _ = contours_of(font, "u")
            contours = q + [[(x + advance, y) for x, y in c] for c in u]
        else:
            contours, _ = contours_of(font, letters)
        x0, y0, x1, y1 = bounds(contours)
        s = scale
        width = (x1 - x0) * scale / CAP
        if width > MAX_WIDTH:
            s = scale * MAX_WIDTH / width
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        placed = []
        for contour in contours:
            points = [(round((x - cx) * s), round((cy - y) * s)) for x, y in contour]
            if points[0] == points[-1]:
                points = points[:-1]
            points = simplify(points, 4.0)
            placed.append(points)
        out.append(placed)
    return out


def cpp_table(function: str, name: str, glyphs, header_lines) -> str:
    points = []
    contours = []
    table = []
    for contour_list in glyphs:
        first = len(contours)
        for contour in contour_list:
            contours.append((len(points), len(contour)))
            points.extend(contour)
        table.append((first, len(contour_list)))

    def wrap(items):
        lines, line = [], "   "
        for item in items:
            if len(line) + len(item) + 1 > 100:
                lines.append(line)
                line = "   "
            line += " " + item
        lines.append(line)
        return "\n".join(lines)

    text = "".join(f"// {line}\n" if line else "//\n" for line in header_lines)
    text += '#include "sns/scan/outline_face.hpp"\n\n'
    text += "namespace sns::scan {\n\nnamespace {\n\n"
    text += "// clang-format off\n"
    text += f"constexpr std::array<OutlinePoint, {len(points)}> kPoints{{{{\n{wrap(f'{{{x}, {y}}},' for x, y in points)}\n}}}};\n\n"
    text += f"constexpr std::array<OutlineContour, {len(contours)}> kContours{{{{\n{wrap(f'{{{a}, {b}}},' for a, b in contours)}\n}}}};\n"
    text += "// clang-format on\n\n"
    text += "}  // namespace\n\n"
    text += f"const OutlineFace& {function}() noexcept {{\n"
    text += "    static constexpr OutlineFace face{\n"
    text += f'        "{name}",\n        kPoints,\n        kContours,\n        {{{{\n'
    text += "            // clang-format off\n"
    text += wrap(f"{{{a}, {b}}}," for a, b in table) + "\n"
    text += "            // clang-format on\n"
    text += "        }}};\n    return face;\n}\n\n}  // namespace sns::scan\n"
    return text


def text_face(name: str, glyphs) -> str:
    lines = [f"face {name}"]
    for letters, contours in zip(LETTERS, glyphs):
        lines.append(f"glyph {letters}")
        for contour in contours:
            lines.append("contour " + " ".join(f"{x} {y}" for x, y in contour))
    return "\n".join(lines) + "\n"


def default_dejavu() -> Path | None:
    try:
        import matplotlib
    except ImportError:
        return None
    return Path(matplotlib.get_data_path()) / "fonts" / "ttf" / "DejaVuSans-Bold.ttf"


def default_lato() -> Path | None:
    windows = Path(os.environ.get("WINDIR", r"C:\Windows")) / "Fonts" / "LatoWeb-Bold.ttf"
    for candidate in (windows, Path("/usr/share/fonts/truetype/lato/Lato-Bold.ttf")):
        if candidate.exists():
            return candidate
    return None


def remake(dejavu: Path | None, lato: Path | None) -> int:
    fonts = ROOT / "assets" / "fonts"
    reader = ROOT / "libs" / "scan" / "src" / "faces"
    corpus = ROOT / "libs" / "scan" / "tests" / "synth" / "faces"
    # Each header line is kept under the formatter's width, so that it leaves them be.
    jobs = [
        (reader / "face_grotesque.cpp", "face_grotesque", "grotesque", fonts / "NotoSansJP-Bold.ttf", "OFL-1.1",
         "2014-2021 Adobe, with Reserved Font Name 'Source'",
         "assets/fonts/NotoSansJP-Bold.ttf"),
        (reader / "face_rounded.cpp", "face_rounded", "rounded", fonts / "Fredoka-Bold.ttf", "OFL-1.1",
         "2016 The Fredoka Project Authors",
         "assets/fonts/Fredoka-Bold.ttf"),
        (reader / "face_humanist.cpp", "face_humanist", "humanist", dejavu, "Bitstream-Vera",
         "2003 Bitstream, Inc.; DejaVu changes are in the public domain",
         "DejaVuSans-Bold.ttf (DejaVu Sans Bold 2.35)"),
        (corpus / "face_lato.cpp", "face_unseen_lato", "unseen-lato", lato, "OFL-1.1",
         "2011-2015 tyPoland Lukasz Dziedzic, with Reserved Font Name \"Lato\"",
         "LatoWeb-Bold.ttf (Lato Bold 2.015)"),
        (corpus / "face_andika.cpp", "face_unseen_andika", "unseen-andika", fonts / "Andika-Bold.ttf", "OFL-1.1",
         "2004-2025 SIL Global, with Reserved Font Names \"Andika\" and \"SIL\"",
         "assets/fonts/Andika-Bold.ttf"),
    ]
    for out, function, name, source, licence, copyright_line, source_text in jobs:
        if source is None or not source.exists():
            print(f"skipped {out.name}: its font was not found", file=sys.stderr)
            continue
        header = [
            f"SPDX-FileCopyrightText: {copyright_line}",
            f"SPDX-License-" f"Identifier: {licence}",
            "",
            f"The outlines of A to Z and Qu, flattened from {source_text}.",
            "Changed from the original: 27 shapes only, as polygons.",
            "Made by tools/scan/make_faces.py: do not edit by hand.",
        ]
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(cpp_table(function, name, glyphs_of(source), header), encoding="utf-8", newline="\n")
        print(f"wrote {out.relative_to(ROOT)} ({out.stat().st_size // 1024} KB)")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--text", type=Path, help="write one font's outlines as text, for sns_scan_bench --face")
    parser.add_argument("--out", type=Path, help="where --text writes")
    parser.add_argument("--dejavu", type=Path, default=default_dejavu())
    parser.add_argument("--lato", type=Path, default=default_lato())
    arguments = parser.parse_args()
    if arguments.text:
        if not arguments.out:
            parser.error("--text needs --out")
        arguments.out.write_text(text_face(arguments.text.stem, glyphs_of(arguments.text)), encoding="utf-8")
        return 0
    return remake(arguments.dejavu, arguments.lato)


if __name__ == "__main__":
    sys.exit(main())
