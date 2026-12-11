#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Render screens/*.html to screenshots/*.png with a headless Chromium (Edge or Chrome).

    python3 docs/design/lagoon/source/render.py                  every page
    python3 docs/design/lagoon/source/render.py home play-       pages whose name starts with one of these
    python3 docs/design/lagoon/source/render.py --out DIR home   somewhere else, for a look

Needs Pillow. Set BROWSER to the browser's path when it is not found. Tablet and desktop pages are
rendered at 1x and phone pages at 2x, then reduced to a 256-colour PNG to keep the repository small.
"""

import argparse
import concurrent.futures
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

from PIL import Image

SOURCE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(SOURCE))
import make_mockups  # noqa: E402
import kit  # noqa: E402

HERE = SOURCE.parent
CANDIDATES = [
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
]


def browser():
    if os.environ.get("BROWSER"):
        return os.environ["BROWSER"]
    for c in CANDIDATES:
        if os.path.exists(c):
            return c
    for name in ("msedge", "chromium", "chromium-browser", "google-chrome"):
        if shutil.which(name):
            return shutil.which(name)
    raise SystemExit("no Chromium browser found; set BROWSER")


def render(exe, page, out):
    key = page.stem.split("--")[1]
    w, h, _ = kit.VIEWPORTS[key]
    h = next((s.height for s in kit.SCREENS if s.id == page.stem.split("--")[0] and s.height), h)
    scale = 2 if key == "pp" else 1
    target = out / f"{page.stem}.png"
    for _attempt in range(3):
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
            raw = pathlib.Path(tmp) / "shot.png"
            # The window is larger than the page (a headless browser has a minimum width and keeps some
            # height for itself); the page sits at the top left and the rest is cut off.
            subprocess.run(
                [exe, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                 f"--user-data-dir={tmp}/profile", f"--force-device-scale-factor={scale}",
                 f"--window-size={max(w, 500) + 40},{h + 200}", "--virtual-time-budget=3000",
                 f"--screenshot={raw}", page.as_uri() + "#bare"],
                capture_output=True, timeout=90, check=False,
            )
            if raw.exists() and raw.stat().st_size:
                with Image.open(raw) as im:
                    crop = im.convert("RGB").crop((0, 0, w * scale, h * scale))
                    crop.quantize(256, method=Image.Quantize.FASTOCTREE).save(target, optimize=True)
                return True
    return False


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="*")
    ap.add_argument("--out", type=pathlib.Path, default=HERE / "screenshots")
    args = ap.parse_args()
    make_mockups.main()
    args.out.mkdir(parents=True, exist_ok=True)
    pages = sorted((HERE / "screens").glob("*.html"))
    if os.environ.get("LAGOON_ONLY"):
        ids = tuple(f"{s.id}--" for s in kit.SCREENS)
        pages = [p for p in pages if p.stem.startswith(ids)]
    if args.names:
        pages = [p for p in pages if any(p.stem.startswith(n) for n in args.names)]
    elif not os.environ.get("LAGOON_ONLY"):
        for stale in args.out.glob("*--*.png"):
            if not (HERE / "screens" / f"{stale.stem}.html").exists():
                stale.unlink()
    exe = browser()
    failed = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        for page, ok in zip(pages, pool.map(lambda p: render(exe, p, args.out.resolve()), pages)):
            if not ok:
                failed.append(page.stem)
    print(f"rendered {len(pages) - len(failed)} of {len(pages)} into {args.out}")
    if failed:
        raise SystemExit("failed: " + ", ".join(failed))


if __name__ == "__main__":
    main()
