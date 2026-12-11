#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Write the page that stands in for the game until a final release has one.

    python3 tools/docs/play_placeholder.py <site>

The home page links to play/. Before the first final release there is no web version of the game to serve, so play/ holds
one page that says the game is coming and links back to the home page, and the link is not a dead end. It has no script
and loads nothing from another host. It asks search engines to leave it out.
"""

from __future__ import annotations

import sys
from pathlib import Path

PAGE = """<!doctype html>
<html lang="en-AU">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<title>Snap and Spell in your browser: coming soon</title>
</head>
<body>
<h1>Snap and Spell in your browser is coming soon</h1>
<p>The web version of the game has not been released yet. Please come back soon.</p>
<p><a href="../">Back to Snap and Spell</a></p>
</body>
</html>
"""


def main(argv: list[str]) -> int:
    if len(argv) != 1:
        print(__doc__, file=sys.stderr)
        return 2
    play = Path(argv[0]) / "play"
    if play.exists() and any(play.iterdir()):
        print(f"play_placeholder: {play} is not empty", file=sys.stderr)
        return 1
    play.mkdir(parents=True, exist_ok=True)
    (play / "index.html").write_text(PAGE, encoding="utf-8", newline="\n")
    print(f"play_placeholder: wrote {play / 'index.html'}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
