#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Render the closed treasure box of Lagoon's Home (apps/app/qml/home/home-chest.png).

    python3 tools/design/make_home_chest.py

The drawing is the design package's own (docs/design/lagoon/source/screens_home.py, `chest`), so the
picture in the app and the one in the mockups cannot drift. It is a picture and not QML because its woods
and golds are art, not tokens of the interface. Needs a Chromium browser (Edge or Chrome), as
docs/design/lagoon/source/render.py does; set BROWSER to its path if it is not found.
"""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
SOURCE = ROOT / "docs" / "design" / "lagoon" / "source"
OUT = ROOT / "apps" / "app" / "qml" / "home" / "home-chest.png"
# The drawing's view box is 440 x 345; three pixels to a unit stays sharp on a tablet at 2x.
WIDTH, HEIGHT = 1320, 1035


def browser() -> str:
    candidates = [
        os.environ.get("BROWSER", ""),
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Google\Chrome\Application\chrome.exe",
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
        shutil.which("microsoft-edge") or "",
        shutil.which("google-chrome") or "",
        shutil.which("chromium") or "",
    ]
    for candidate in candidates:
        if candidate and Path(candidate).exists():
            return candidate
    sys.exit("No Edge or Chrome found: set BROWSER to its path.")


def main() -> None:
    sys.path.insert(0, str(SOURCE))
    from screens_home import chest  # noqa: PLC0415 - the path is set just above

    svg = chest(3).replace('class="hm-chest"', f'xmlns="http://www.w3.org/2000/svg" width="{WIDTH}" height="{HEIGHT}"')
    font = (ROOT / "assets" / "fonts" / "Andika-Bold.ttf").as_uri()
    page = (
        "<!doctype html><meta charset='utf-8'><style>"
        f"@font-face{{font-family:Andika;font-weight:700;src:url('{font}')}}"
        "html,body{margin:0;background:transparent}svg{display:block}</style>" + svg
    )
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as work:
        html = Path(work) / "chest.html"
        html.write_text(page, encoding="utf-8")
        subprocess.run(
            [
                browser(),
                "--headless",
                "--disable-gpu",
                "--hide-scrollbars",
                "--force-device-scale-factor=1",
                "--allow-file-access-from-files",
                "--default-background-color=00000000",
                f"--user-data-dir={Path(work) / 'profile'}",
                f"--window-size={WIDTH},{HEIGHT}",
                "--virtual-time-budget=2000",
                f"--screenshot={OUT}",
                html.as_uri(),
            ],
            check=True,
            timeout=120,
        )
    print(f"wrote {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
