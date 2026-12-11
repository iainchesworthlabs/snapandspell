#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Check the WCAG 2.x contrast ratios stated in lagoon-tokens.json.

    python3 docs/design/lagoon/source/contrast.py

Exits 1 when a stated ratio is wrong, a pair is below its minimum, or a pair listed as forbidden would
in fact pass (so the reason given for forbidding it is gone).
"""

import json
import pathlib
import sys

TOKENS = pathlib.Path(__file__).resolve().parent.parent / "lagoon-tokens.json"


def luminance(colour: str) -> float:
    value = colour.lstrip("#")
    channels = (int(value[i : i + 2], 16) / 255 for i in (0, 2, 4))
    r, g, b = (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def ratio(a: str, b: str) -> float:
    light, dark = sorted((luminance(a), luminance(b)), reverse=True)
    return (light + 0.05) / (dark + 0.05)


def main() -> int:
    tokens = json.loads(TOKENS.read_text(encoding="utf-8"))
    bad = 0
    for group in ("pairs", "forbidden"):
        for pair in tokens["contrast"][group]:
            scheme = tokens["color"][pair["scheme"]]
            got = ratio(scheme[pair["fg"]], scheme[pair["bg"]])
            problem = ""
            if abs(got - pair["ratio"]) >= 0.01:
                problem = "MISMATCH"
            elif group == "pairs" and got < pair["min"]:
                problem = f"BELOW {pair['min']}"
            elif group == "forbidden" and got >= 4.5:
                problem = "PASSES 4.5, not forbidden"
            bad += bool(problem)
            print(
                f"{group:9} {pair['scheme']:5} {pair['fg']:>10} on {pair['bg']:<12} "
                f"stated {pair['ratio']:5.2f} computed {got:5.2f} {problem or 'ok'}"
            )
    print(f"{bad} problem(s)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
