#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Make the copy of the web bundle that the website serves.

    python3 libs/platforms/web/packaging/site_bundle.py <bundle-directory> <output-directory>

The website is a bucket behind CloudFront, which does not compress a file over 10 MB, and the program is about 31 MB.
So the copy holds SnapAndSpell.wasm.gz in place of SnapAndSpell.wasm, and its page names that file on <body
data-module>, which sns-boot.js unpacks in the browser. Everything else is the bundle's, byte for byte. The output
directory must not exist or must be empty.
"""

from __future__ import annotations

import gzip
import shutil
import sys
from pathlib import Path

PROGRAM = "SnapAndSpell.wasm"
MARKER = "<body "


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print(__doc__, file=sys.stderr)
        return 2
    bundle, out = Path(argv[0]), Path(argv[1])
    program = bundle / PROGRAM
    page = bundle / "index.html"
    if not program.is_file() or not page.is_file():
        print(f"site_bundle: {bundle} is not a web bundle (no {PROGRAM} or index.html)", file=sys.stderr)
        return 1
    if out.exists() and any(out.iterdir()):
        print(f"site_bundle: {out} is not empty", file=sys.stderr)
        return 1
    html = page.read_text(encoding="utf-8")
    if html.count(MARKER) != 1:
        print(f"site_bundle: expected one '{MARKER}' in index.html", file=sys.stderr)
        return 1
    shutil.copytree(bundle, out, dirs_exist_ok=True, ignore=shutil.ignore_patterns(PROGRAM))
    packed = out / f"{PROGRAM}.gz"
    # No time stamp in the header, so the same program packs to the same bytes.
    packed.write_bytes(gzip.compress(program.read_bytes(), compresslevel=9, mtime=0))
    html = html.replace(MARKER, f'{MARKER}data-module="{PROGRAM}.gz" ')
    (out / "index.html").write_text(html, encoding="utf-8", newline="\n")
    print(f"site_bundle: {out}: {PROGRAM} {program.stat().st_size} bytes, packed {packed.stat().st_size}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
