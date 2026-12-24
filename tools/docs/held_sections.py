#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Hold a part of a page until a release has what it describes (docs/ci.md, "Holding a section of a page").

In the source of a page, wrap the section:

    <!-- held-until 1.1.0 -->
    ... words about a feature that release 1.1.0 brings ...
    <!-- /held-until -->

For words that are true only until that release, such as "coming soon", use the opposite pair:

    <!-- only-before 1.1.0 -->
    ... words that release 1.1.0 makes out of date ...
    <!-- /only-before -->

    python3 tools/docs/held_sections.py check <site>                       # the markers are well formed
    python3 tools/docs/held_sections.py strip <site> --released <version>   # remove what the release does not have yet

`strip` works on the built HTML of the site. A section is kept, without its two markers, when the released version is at
or past the version it names, and removed otherwise. An `only-before` section is the reverse. With no release, pass
`--released none`: every held section is removed and every `only-before` section is kept.
The markers are comments, so a page that is read without this step shows the section: the website's assembly runs it,
and the copy deck check (check_site_pages.py) runs on the page before it, so a held section is still checked.
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

KINDS = ("held-until", "only-before")
OPEN = re.compile(r"<!--\s*(held-until|only-before)\s+(\S+?)\s*-->")
VERSION = re.compile(r"\d+\.\d+\.\d+\Z")
SECTION = re.compile(r"<!--\s*(held-until|only-before)\s+(\S+?)\s*-->(.*?)<!--\s*/\1\s*-->", re.S)


def version_key(text: str) -> tuple[int, int, int]:
    return tuple(int(part) for part in text.split("."))  # type: ignore[return-value]


def problems_in(text: str) -> list[str]:
    found: list[str] = []
    opens = OPEN.findall(text)
    for kind in KINDS:
        closes = len(re.findall(rf"<!--\s*/{kind}\s*-->", text))
        if sum(1 for opened, _ in opens if opened == kind) != closes:
            found.append(f"every <!-- {kind} X.Y.Z --> needs its <!-- /{kind} -->")
    for match in SECTION.finditer(text):
        if OPEN.search(match.group(3)):
            found.append("held sections do not nest")
    for kind, version in opens:
        if not VERSION.match(version):
            found.append(f"{kind} {version}: a version is MAJOR.MINOR.PATCH")
    return found


def strip(text: str, released: str | None) -> str:
    """`released` is a version, or None when there is no release."""
    def keep(match: re.Match[str]) -> str:
        kind, wanted, words = match.groups()
        reached = released is not None and version_key(wanted) <= version_key(released)
        return words if reached == (kind == "held-until") else ""
    return SECTION.sub(keep, text)


def pages(site: Path) -> list[Path]:
    return [p for p in sorted(site.rglob("*.html")) if p.relative_to(site).parts[0] != "play"]


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["check", "strip"])
    parser.add_argument("site", type=Path)
    parser.add_argument("--released", default=None, help="the released version, or 'none'")
    args = parser.parse_args(argv)
    failed = False
    released: str | None = None
    if args.command == "strip":
        if args.released is None:
            parser.error("strip needs --released <version|none>")
        if args.released != "none":
            if not VERSION.match(args.released):
                parser.error("--released is MAJOR.MINOR.PATCH or none")
            released = args.released
    held = 0
    for page in pages(args.site):
        text = page.read_text(encoding="utf-8")
        for problem in problems_in(text):
            print(f"::error::{page.relative_to(args.site).as_posix()}: {problem}")
            failed = True
        held += len(OPEN.findall(text))
        if args.command == "strip" and not failed:
            new = strip(text, released)
            if new != text:
                page.write_text(new, encoding="utf-8", newline="\n")
    if failed:
        return 1
    print(f"held sections: {held} found; {'checked' if args.command == 'check' else f'released {args.released}'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
