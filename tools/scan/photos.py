#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Measures the scanner on photographs of real boards.

Put each photograph in a folder with a text file of the same name beside it that
says what is on the board:

    tests/data/captures/
        kitchen-1.jpg
        kitchen-1.txt
        lamp-glare-1.jpg
        lamp-glare-1.txt

kitchen-1.txt, the board as the photograph shows it, a row a line:

    # condition: daylight
    T A P S
    I N O E
    R QU L D
    M E H W

"Qu" dice are written QU. The "# condition:" line is optional and groups the
report. Then:

    python tools/scan/photos.py

reads every photograph under tests/data/captures (which git ignores: photographs
of a home are never committed) with the benchmark, and prints each board and the
totals. Another folder can be given as an argument.

Needs Pillow (pip install pillow) and the benchmark built:
    cmake --build build/<preset> --target sns_scan_bench
A Release build reads a photograph in a fraction of a second. HEIC photographs
need exporting as JPEG first (or pip install pillow-heif).
"""

from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PICTURES = {".jpg", ".jpeg", ".png", ".bmp", ".webp", ".tif", ".tiff", ".heic", ".pgm"}


def find_bench() -> Path | None:
    names = ("sns_scan_bench.exe", "sns_scan_bench")
    found = [p for name in names for p in ROOT.glob(f"build/*/bin/{name}")]
    # A Release build first, then whichever was built last.
    found.sort(key=lambda p: ("release" not in p.parts[-3], -p.stat().st_mtime))
    return found[0] if found else None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder", nargs="?", type=Path, default=ROOT / "tests" / "data" / "captures")
    parser.add_argument("--bench", type=Path, help="the sns_scan_bench program")
    arguments = parser.parse_args()

    bench = arguments.bench or find_bench()
    if bench is None or not bench.exists():
        print("sns_scan_bench is not built: cmake --build build/<preset> --target sns_scan_bench", file=sys.stderr)
        return 1
    if not arguments.folder.is_dir():
        print(f"no such folder: {arguments.folder}", file=sys.stderr)
        return 1
    try:
        from PIL import Image, ImageOps
    except ImportError:
        print("Pillow is needed: pip install pillow", file=sys.stderr)
        return 1
    try:
        from pillow_heif import register_heif_opener

        register_heif_opener()
    except ImportError:
        pass

    pictures = sorted(p for p in arguments.folder.rglob("*") if p.suffix.lower() in PICTURES)
    # The converted copies go to a folder of their own that is removed afterwards.
    with tempfile.TemporaryDirectory(prefix="sns-scan-photos-") as work:
        ready = 0
        for picture in pictures:
            truth = picture.with_suffix(".txt")
            if not truth.exists():
                print(f"skipped {picture.name}: no {truth.name} beside it")
                continue
            name = "__".join(picture.relative_to(arguments.folder).with_suffix("").parts)
            try:
                with Image.open(picture) as image:
                    # A phone writes which way up it was held beside the pixels.
                    grey = ImageOps.exif_transpose(image).convert("L")
                    grey.save(Path(work) / f"{name}.pgm")
            except OSError as error:
                print(f"skipped {picture.name}: {error}")
                continue
            shutil.copyfile(truth, Path(work) / f"{name}.txt")
            ready += 1
        if ready == 0:
            print(f"no photograph with its .txt under {arguments.folder}", file=sys.stderr)
            return 1
        sys.stdout.flush()
        return subprocess.run([str(bench), "--photos", work], check=False).returncode


if __name__ == "__main__":
    sys.exit(main())
