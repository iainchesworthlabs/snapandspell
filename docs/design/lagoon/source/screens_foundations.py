# SPDX-License-Identifier: GPL-3.0-or-later
"""The reference sheets: colour, type, components, tile states, Pip, the jewels and the icon."""

from art import app_icon
from kit import *

EXTRA = """<style>
.fx{padding:28px 32px;display:flex;flex-direction:column;gap:18px}
.fx h2{font:700 26px/1.1 var(--display)}
.fx .panel{padding:18px 20px}
.fx h3{font:600 19px/1.2 var(--display);margin-bottom:10px}
.wrapline{display:flex;flex-wrap:wrap;gap:16px;align-items:center}
.sw{width:118px;font:400 14px/1.3 var(--reading)}
.sw i{display:block;height:52px;border-radius:12px;border:2px solid var(--edge);margin-bottom:4px}
.lab{font:400 14px/1.3 var(--reading);text-align:center;max-width:150px}
.stack{display:flex;flex-direction:column;gap:8px;align-items:center}
.spec td{padding:5px 14px 5px 0;vertical-align:middle}
.spec .k{font:400 14px var(--reading);color:var(--text-soft);white-space:nowrap}
.tilebox{position:relative;flex:none}
.night{background:linear-gradient(180deg,#0E3743,#071E29);color:#EAF7F5;border-radius:24px;padding:16px 20px}
.mask{display:block;overflow:hidden}
.mask svg{display:block;width:100%;height:100%}
.felt{background:var(--tray);border-radius:22px;padding:22px;color:#EAF7F5}
.water .btn.quiet{background:rgba(4,36,46,.30)!important;color:var(--on-ground)!important;border-color:rgba(255,255,255,.55)!important}
</style>"""


def sheet_page(*blocks):
    return EXTRA + f'<div class="fx">{"".join(blocks)}</div>'


def block(title, inner, cls="panel"):
    return f'<section class="{cls}"><h3>{title}</h3>{inner}</section>'


@screen("ref-colour-type", "Colour and type", "The roles in day and night, the two faces at their sizes, and the pairs a beginning reader confuses.",
        group="Foundations", vps=("sheet",), height=1560)
def colour_type(v):
    roles = ["groundTop", "groundBottom", "panel", "paper", "text", "textSoft", "edge", "tile", "primary", "selected", "success", "alert"]

    def swatches(scheme):
        return '<div class="wrapline" style="gap:10px">' + "".join(
            f'<div class="sw" style="width:96px"><i style="background:{C[scheme][r]}"></i>{r}<br>{C[scheme][r]}</div>' for r in roles) + "</div>"

    types = [("display 48", "t-display", "Fredoka: You found them all!"), ("title 32", "t-title", "Words to find"),
             ("heading 24", "t-heading", "Play with a real board"), ("speech 26", "t-speech", "Andika: Can you find my words?"),
             ("word 30", "t-word", "ant pie pin tap mop"), ("numeral 36", "t-num", "0123456789"),
             ("body 18", "t-body", "A grown-up checks the letters before the child plays."), ("caption 15", "caption", "Kept on this device.")]
    rows = "".join(f'<tr><td class="k">{k}</td><td><span class="{c}">{s}</span></td></tr>' for k, c, s in types)
    pairs = "I l 1 &nbsp; O 0 &nbsp; 5 S &nbsp; 6 G &nbsp; b d p q &nbsp; a g &nbsp; M W"
    legible = (f'<table class="spec"><tr><td class="k">Andika</td><td style="font:700 40px var(--reading)">{pairs}</td></tr>'
               f'<tr><td class="k">Fredoka</td><td style="font:600 40px var(--display)">{pairs}</td></tr></table>')
    scripts = ('<div class="wrapline" style="gap:36px;font-size:28px">'
               '<span lang="he" dir="rtl" style="font-family:Fredoka;font-weight:600">מילים למצוא</span>'
               '<span lang="yi" dir="rtl" style="font-family:\'Lagoon Hebrew\';font-weight:700">ווערטער</span>'
               '<span lang="zh_CN" style="font-family:\'Lagoon SC\';font-weight:700">我的宝石</span>'
               '<span lang="ja" style="font-family:\'Lagoon JP\';font-weight:700">わたしの宝石</span>'
               '<span style="font-family:Fredoka;font-weight:600">Grüße, çà, ¿cómo?</span></div>')
    return sheet_page(block("Day", swatches("day")),
                      f'<section class="night"><h3>Night</h3>{swatches("night")}</section>',
                      block("Type", f'<table class="spec">{rows}</table>'),
                      block("Pairs that are confused: letters and numbers a child reads are always Andika", legible),
                      block("Other scripts", scripts))


def one_tile(state, label, size=112, letter="M", order=None):
    return (f'<div class="stack"><div class="tilebox" style="width:{size}px;height:{size}px">{tile(letter, state, size, 0, 0, order=order)}</div>'
            f'<span class="lab">{label}</span></div>')


@screen("ref-tile-states", "Tile states", "Every state differs by a mark, a ring, a tilt or an edge as well as by colour.",
        group="Foundations", vps=("sheet",), height=1640)
def tile_states(v):
    states = [("", "<b>Normal</b><br>cream, thick lip"), ("pressed", "<b>Pressed</b><br>shrinks to 93%"),
              ("path", "<b>In path</b><br>mango, lifted, numbered"), ("start", "<b>Start hint</b><br>solid ring, play mark"),
              ("second", "<b>Second hint</b><br>dashed ring, 2"), ("found", "<b>Found</b><br>mint, check"),
              ("wrong", "<b>Not a word</b><br>tilt, dashed ring, cross"), ("doubt", "<b>Doubtful scan</b><br>dashed ring, ?"),
              ("off", "<b>Disabled</b><br>flat, dashed edge")]

    def line(size, labels=True, letter="M"):
        return '<div class="wrapline" style="gap:30px;row-gap:22px">' + "".join(
            one_tile(s, lab if labels else "", size, letter, order=2 if s == "path" else None) for s, lab in states) + "</div>"

    tray = lambda inner: f'<div class="felt">{inner}</div>'
    grey = f'<div style="filter:grayscale(1)">{tray(line(80, False, "R"))}</div>'
    path_board = f'<div class="wrapline" style="gap:32px">{board(list("SATPINEOM"), 340, path=[8, 7, 3])}<p class="t-body" style="max-width:420px">The ribbon joins the tiles <b>underneath</b>. It shows in the gaps and never crosses a letter. Each tile also carries its place in the word.</p></div>'
    return sheet_page(block("At 112 px", tray(line(112))),
                      block("At 48 px, the smallest tile the app allows", tray(line(48, False, "Q"))),
                      block("Without colour: every state can still be told apart", grey),
                      block("A word in progress", path_board))


@screen("ref-components", "Components", "Buttons, choices, tabs, the level chip, goal slots, bonus words, Pip's speech and a settings row.",
        group="Foundations", vps=("sheet",), height=1800)
def components(v):
    kinds = [("primary", "Primary"), ("secondary", "Secondary"), ("danger", "Clear all"), ("disabled", "Disabled"), ("secondary pressed", "Pressed"), ("secondary focus", "Focused")]
    btns = "".join(
        f'<div class="wrapline" style="margin-bottom:14px;gap:12px"><span class="caption" style="width:24px">{name}</span>' +
        "".join(btn(lab, k, size, "check" if k == "primary" else ("trash" if k == "danger" else None)) for k, lab in kinds) + "</div>"
        for size, name in (("s", "48"), ("m", "64"), ("l", "96")))
    ground = (f'<div class="water" style="background:linear-gradient(var(--ground-top),var(--ground-bottom));border-radius:20px;padding:16px;color:var(--on-ground)">'
              f'<div class="wrapline">{round_btn("back", "Back")}{round_btn("close", "Close", 48)}{btn("Finish", "quiet", "s")}{level_chip(v, "Starter")}{level_chip(v, "Explorer")}{level_chip(v, "Open")}'
              f'{tabs(v, ["Dashboard", "Settings", "About"], "Settings")}</div>'
              f'<div class="wrapline" style="margin-top:16px;gap:40px">{pip_says("idle", "Can you find my 5 words?", 96)}{pip_says("thinking", "It cleans the floor.", 96)}</div></div>')
    slots_ = (f'<div style="display:flex;gap:20px;align-items:flex-start">'
              f'<div style="width:520px">{goals(v, [("ant", 3, "animals"), ("pie", 3, "food", True), (None, 4, "clothes"), (None, 5, "transport")], 2, bonus=["tin", "sit"], style="box-shadow:none;border:2px solid var(--edge)")}</div>'
              f'<div class="col" style="gap:12px;flex:1">{seg(["Starter", "Explorer", "Open"], "Starter")}{seg(["Off", "On"], "On")}{seg(["3 × 3", "4 × 4"], "3 × 3", "m")}'
              f'<div class="wrapline" style="gap:8px">{chip("Often found", "gold", "star")}{chip("Saved", "good", "check")}{chip("not met yet")}</div></div></div>')
    rows = f'<div class="card" style="padding:4px 18px">{row("Sound", "Every sound and spoken word.", seg(["Off", "On"], "On"))}{row("Motion", "System follows the device setting.", seg(["System", "Reduced"], "System"))}</div>'
    jewels_ = '<div class="wrapline" style="gap:18px">' + "".join(
        f'<div class="stack">{jewel(f, 48)}<span class="lab">{f}<br>{JEWELS[f]["shape"]}</span></div>' for f in JEWELS) + \
        f'<div class="stack">{jewel("food", 48, empty=True)}<span class="lab">not yet<br>found</span></div></div>'
    return sheet_page(block("Buttons: 48 for a grown-up, 64 for a child, 96 for the main action", btns),
                      block("On the water", ground), block("Goal words and choices", slots_),
                      block("Settings rows", rows), block("Jewels: one shape for each word family", jewels_))


PIP_USE = {
    "idle": "waiting; asks for the words", "look": "eyes follow the finger", "blink": "now and then while idle",
    "happy": "a bonus word, hello", "cheer": "a goal word, a cleared board", "thinking": "a clue; a miss", "sleepy": "45 s with no touch",
}


@screen("ref-pip", "Pip's character sheet", "The seven states, and proof that each still reads at 48 and 32 px, by day and by night.",
        group="Foundations", vps=("sheet",), height=1640)
def pip_sheet(v):
    big = '<div class="wrapline" style="gap:30px;row-gap:24px">' + "".join(
        f'<div class="stack" style="width:150px">{pip(s, 140)}<span class="lab"><b>{s}</b><br>{PIP_USE[s]}</span></div>' for s in PIP_STATES) + "</div>"

    def small(size):
        return f'<div class="wrapline" style="gap:{24 if size > 64 else 34}px"><span class="caption" style="width:50px">{size} px</span>' + "".join(pip(s, size) for s in PIP_STATES) + "</div>"

    ground = lambda inner: f'<div style="background:linear-gradient(var(--ground-top),var(--ground-bottom));border-radius:20px;padding:22px;color:var(--on-ground);display:flex;flex-direction:column;gap:20px">{inner}</div>'
    return sheet_page(block("The states", ground(big)),
                      block("Small", ground(small(96) + small(64) + small(48) + small(32))),
                      f'<section class="night"><h3>At 48 px, night</h3>{small(48)}</section>',
                      block("On a light panel, and without colour", small(48) + f'<div style="filter:grayscale(1);margin-top:18px">{small(48)}</div>'))


@screen("ref-icon", "The app icon", "Pip's face on the lagoon: no text, opaque at 1024, still a face at 32 px.",
        group="Foundations", vps=("sheet",), height=1640)
def icon_sheet(v):
    def at(size, radius):
        svg = app_icon(size).replace('id="sea"', f'id="sea{size}{int(radius * 100)}"').replace("url(#sea)", f"url(#sea{size}{int(radius * 100)})")
        return f'<div class="stack"><span class="mask" style="width:{size}px;height:{size}px;border-radius:{radius * size:.0f}px">{svg}</span><span class="lab">{size}</span></div>'

    large = f'<div class="wrapline" style="gap:36px;align-items:flex-end">{at(512, 0)}{at(256, 0.2237)}{at(192, 0.5)}</div>'
    small = f'<div class="wrapline" style="gap:36px;align-items:flex-end">{at(180, .2237)}{at(120, .2237)}{at(76, .2237)}{at(64, .2)}{at(48, .2)}{at(32, .18)}{at(16, .15)}</div>'
    return sheet_page(block("The master (square, as iOS wants it), as iOS rounds it, and inside a circular mask", large),
                      block("Small sizes", small),
                      f'<section class="night"><h3>On a dark home screen</h3>{small.replace("sea", "dsea")}</section>')
