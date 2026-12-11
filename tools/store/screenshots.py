#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Take the app stores' screenshots from the application's own screens.

    cmake --build --preset <preset> --target sns_store_screenshots

The target runs this file with the Quick test runner it built. For each set below the runner draws
apps/app/ui-tests/store_screens.qml with the offscreen platform at the set's size in points, scaled by the
set's factor, so the pictures come out at the store's pixel size. They are written to
<build>/store-screenshots/<set>/ and are not committed. Each is then saved without an alpha channel (the App
Store refuses one) and its size checked. Needs Pillow (`pip install pillow`).

The sizes, and where they come from, are in docs/store/screenshots.md.
"""

import argparse
import os
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SCREENS = ROOT / "apps/app/ui-tests/store_screens.qml"

# name: (pixels per point, width in pixels, height in pixels). The size in points of each is in
# store_screens.qml.
SETS = {
    "iphone-6.9": (3, 1320, 2868),
    "iphone-6.3": (3, 1206, 2622),
    "ipad-13": (2, 2064, 2752),
    "play-phone": (2.5, 1080, 1920),
    "play-tablet": (2, 1440, 2560),
}
PICTURES = 7


def take(runner: Path, out: Path, name: str) -> list[str]:
    scale, width, height = SETS[name]
    directory = out / name
    directory.mkdir(parents=True, exist_ok=True)
    for old in directory.glob("*.png"):
        old.unlink()
    environment = dict(
        os.environ,
        QT_QPA_PLATFORM="offscreen",
        QT_FORCE_STDERR_LOGGING="1",
        QT_SCALE_FACTOR=str(scale),
        SNS_SHOTS_DIR=str(directory),
    )
    result = subprocess.run(
        [str(runner), "-input", str(SCREENS), "-platform", "offscreen"], env=environment, check=False
    )
    if result.returncode != 0:
        return [f"{name}: the runner failed with exit code {result.returncode}"]

    problems = []
    pictures = sorted(directory.glob("*.png"))
    if len(pictures) != PICTURES:
        problems.append(f"{name}: {len(pictures)} pictures, expected {PICTURES}")
    for picture in pictures:
        with Image.open(picture) as image:
            size = image.size
            flat = image.convert("RGB")
        if size != (width, height):
            problems.append(f"{name}/{picture.name}: {size[0]}x{size[1]}, expected {width}x{height}")
        flat.save(picture, optimize=True)
    print(f"{name}: {len(pictures)} pictures of {width}x{height} in {directory}")
    return problems


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--runner", required=True, type=Path, help="the built sns_quick_tests")
    parser.add_argument("--out", required=True, type=Path, help="where the sets are written")
    parser.add_argument("--set", action="append", choices=sorted(SETS), help="only this set (repeatable)")
    arguments = parser.parse_args()

    problems = []
    for name in arguments.set or SETS:
        problems += take(arguments.runner.resolve(), arguments.out.resolve(), name)
    for problem in problems:
        print(problem, file=sys.stderr)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
