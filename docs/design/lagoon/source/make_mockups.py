#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Write the Lagoon mockups: lagoon.css, fonts/fonts.css, screens/*.html, pip/*.svg, icon/icon.svg
and gallery.html, from lagoon-tokens.json and source/screens_*.py.

    python3 docs/design/lagoon/source/make_mockups.py

The mockups are design material, not production code. Render them with source/render.py.
"""

import importlib
import os
import pathlib
import sys

SOURCE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(SOURCE))

import art  # noqa: E402
import kit  # noqa: E402

HERE = SOURCE.parent
GROUPS = ["Foundations", "Home", "Solo Play", "Playing", "After a board", "Parent area", "Real board"]


def load_screens():
    only = os.environ.get("LAGOON_ONLY")  # one module, while it is being written: LAGOON_ONLY=screens_play
    for f in sorted(SOURCE.glob("screens_*.py")):
        if not only or f.stem == only:
            importlib.import_module(f.stem)
    order = {g: i for i, g in enumerate(GROUPS)}
    return sorted(kit.SCREENS, key=lambda s: order[s.group])


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8", newline="\n")


def gallery(screens):
    out = []
    for group in GROUPS:
        members = [s for s in screens if s.group == group]
        if not members:
            continue
        cards = []
        for s in members:
            shots = []
            for key in s.vps:
                w, h, name = kit.VIEWPORTS[key]
                h = s.height or h
                shots.append(
                    f'<figure><a href="screens/{s.id}--{key}.html"><img loading="lazy" src="screenshots/{s.id}--{key}.png" '
                    f'width="{int(w * 240 / h)}" height="240" alt="{kit.esc(s.title)}, {name.lower()}"></a>'
                    f"<figcaption>{name} {w}&times;{h}</figcaption></figure>"
                )
            replaces = f'<span class="app">replaces {kit.esc(s.app)}</span>' if s.app else '<span class="app">new in Lagoon</span>'
            cards.append(
                f'<article id="{s.id}"><h3>{kit.esc(s.title)}</h3><p>{kit.esc(s.desc)} {replaces}</p>'
                f'<div class="shots">{"".join(shots)}</div></article>'
            )
        out.append(f'<section><h2>{group}</h2>{"".join(cards)}</section>')
    nav = " ".join(f'<a href="#{s.id}">{kit.esc(s.title)}</a>' for s in screens)
    count = sum(len(s.vps) for s in screens)
    return f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Lagoon gallery: Snap and Spell</title>
<link rel="stylesheet" href="fonts/fonts.css">
<style>
body{{margin:0;background:#0B2A33;color:#EAF7F5;font:16px/1.5 'Andika',system-ui,sans-serif}}
main{{max-width:1200px;margin:0 auto;padding:24px 16px 64px}}
h1,h2,h3{{font-family:'Fredoka',system-ui,sans-serif;line-height:1.15;margin:0}}
h1{{font-size:36px}}h2{{font-size:28px;margin:40px 0 8px;color:#FFC83D}}h3{{font-size:20px}}
a{{color:#9BF0E4}}
nav{{display:flex;flex-wrap:wrap;gap:4px 14px;font-size:14px;margin-top:12px}}
article{{border-top:1px solid #1F5564;padding:20px 0}}
article p{{margin:4px 0 12px;color:#BFE0E2}}
.app{{font-size:13px;color:#8FB9BF;margin-left:6px}}
.shots{{display:flex;gap:16px;overflow-x:auto;padding-bottom:8px;align-items:flex-end}}
figure{{margin:0;flex:none}}
img{{display:block;border-radius:12px;box-shadow:0 6px 18px rgba(0,0,0,.4)}}
figcaption{{font-size:13px;color:#8FB9BF;margin-top:6px}}
</style>
</head>
<body>
<main>
<h1>Lagoon</h1>
<p>{len(screens)} screens, {count} renders. Click a picture for the page it was rendered from.
<a href="motion.html"><b>Play the motion</b></a> &middot; <a href="icon/icon.svg">App icon</a></p>
<nav>{nav}</nav>
{"".join(out)}
</main>
</body>
</html>
"""


def main():
    screens = load_screens()
    write(HERE / "lagoon.css", kit.css())
    write(HERE / "fonts" / "fonts.css", kit.FONTS_CSS)
    wanted = set()
    for s in screens:
        for key in s.vps:
            name = f"{s.id}--{key}.html"
            wanted.add(name)
            write(HERE / "screens" / name, kit.page(s, key))
    if os.environ.get("LAGOON_ONLY"):
        print(f"{len(screens)} screens, {len(wanted)} pages (one module: gallery and clean-up skipped)")
        return
    for stale in (HERE / "screens").glob("*.html"):
        if stale.name not in wanted:
            stale.unlink()
    for state in art.PIP_STATES:
        svg = art.pip(state, 200).replace('<svg class="pip "', '<svg xmlns="http://www.w3.org/2000/svg"', 1)
        write(HERE / "pip" / f"pip-{state}.svg", svg.replace('overflow="visible"', 'overflow="visible" role="img"') + "\n")
    write(HERE / "icon" / "icon.svg", art.app_icon())
    write(HERE / "icon" / "icon-android-foreground.svg", art.app_icon(variant="foreground"))
    write(HERE / "icon" / "icon-macos.svg", art.app_icon(variant="macos"))
    importlib.import_module("motion").build()
    write(HERE / "gallery.html", gallery(screens))
    print(f"{len(screens)} screens, {len(wanted)} pages")


if __name__ == "__main__":
    main()
