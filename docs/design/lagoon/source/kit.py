#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""The mockups' kit: viewports, the screen registry, translations, the style sheet and every component.

A screen is a function that takes a Viewport and returns the HTML inside the window:

    from kit import *

    @screen("home", "Home", "One line of what it shows.", group="Home", app="01-home-light")
    def home(v):
        return topbar(v, back=False) + body(v, ...)

Files named source/screens_*.py are imported by make_mockups.py.
"""

import html
import pathlib
import re
import xml.etree.ElementTree as ET
from dataclasses import dataclass

from art import ICONS, JEWELS, PIP_STATES, TOKENS, icon, jewel, pip  # noqa: F401 (re-exported)

HERE = pathlib.Path(__file__).resolve().parent.parent
ROOT = HERE.parents[2]
C = TOKENS["color"]


# --------------------------------------------------------------------------- viewports
@dataclass
class Viewport:
    key: str
    w: int
    h: int
    name: str
    lang: str = "en"
    theme: str = "day"
    scale: float = 1.0

    @property
    def phone(self):
        return self.key == "pp"

    @property
    def portrait(self):
        return self.h > self.w

    @property
    def tablet(self):
        return self.key in ("tp", "tl")

    @property
    def desktop(self):
        return self.key == "desk"

    @property
    def rtl(self):
        return self.lang in ("he", "yi")

    @property
    def status_h(self):
        return {"pp": 47, "tp": 24, "tl": 24}.get(self.key, 0)

    @property
    def home_h(self):
        return {"pp": 28, "tp": 20, "tl": 20}.get(self.key, 0)

    @property
    def bar_h(self):
        return 68 if self.phone else 80

    @property
    def inner_h(self):
        """The height left under the status bar, the top bar and above the home indicator."""
        return self.h - self.status_h - self.bar_h - self.home_h

    @property
    def pad(self):
        return 16 if self.phone else 24

    def t(self, text, *args):
        s = translate(self.lang, text)
        for i, a in enumerate(args, 1):
            s = s.replace(f"%{i}", str(a))
        return html.escape(s, quote=False)


VIEWPORTS = {
    "tp": (834, 1112, "Tablet portrait"),
    "tl": (1112, 834, "Tablet landscape"),
    "pp": (393, 852, "Phone portrait"),
    "desk": (1160, 740, "Desktop"),
    "sheet": (1160, 1400, "Reference sheet"),
}
ALL = ("tp", "tl", "pp", "desk")
TOUCH = ("tp", "tl", "pp")


# --------------------------------------------------------------------------- screen registry
@dataclass
class Screen:
    id: str
    title: str
    desc: str
    group: str
    vps: tuple
    app: str
    theme: str
    lang: str
    scale: float
    fn: object
    height: int = 0


SCREENS = []


def screen(id, title, desc, *, group, vps=ALL, app="", theme="day", lang="en", scale=1.0, height=0):
    """Register a screen. app names the capture of today's application it replaces (docs/testing.md)."""

    def deco(fn):
        if any(s.id == id for s in SCREENS):
            raise ValueError(f"duplicate screen {id}")
        SCREENS.append(Screen(id, title, desc, group, tuple(vps), app, theme, lang, scale, fn, height))
        return fn

    return deco


# --------------------------------------------------------------------------- translations
# Strings the application already has come from its own catalogues. Strings Lagoon adds are here,
# mechanical and unreviewed, only so the layouts are seen with real scripts.
NEW_STRINGS = {
    "he": {
        "Words to find": "מילים למצוא", "%1 of %2": "%1 מתוך %2", "Help me": "עזרה", "Bonus words": "מילות בונוס",
        "Starter": "מתחילים", "Explorer": "חוקרים", "Open": "חופשי",
        "Can you find my %1 words?": "תמצאו את %1 המילים שלי?",
        "You found it!": "מצאתם!", "Done": "סיום", "Clear": "ניקוי", "Back": "חזרה",
        "Finish": "לסיים",
    },
    "de": {
        "Words to find": "Gesuchte Wörter", "%1 of %2": "%1 von %2", "Help me": "Hilf mir", "Bonus words": "Bonuswörter",
        "Starter": "Anfänger", "Explorer": "Entdecker", "Open": "Frei",
        "Can you find my %1 words?": "Findest du meine %1 Wörter?",
        "Play": "Spielen",
    },
    "zh_CN": {
        "Play": "开始", "Can you find my %1 words?": "你能找到我的%1个词吗？", "Hello! Shall we play?": "你好！我们玩吧？",
    },
    "ja": {
        "Play": "あそぶ", "Hello! Shall we play?": "こんにちは！あそぼう？",
    },
}
_CATALOGUES = {}


def translate(lang, text):
    if lang == "en":
        return text
    if lang not in _CATALOGUES:
        found = {}
        f = ROOT / "apps/app/translations" / f"sns_{lang}.ts"
        if f.exists():
            for m in ET.parse(f).getroot().iter("message"):
                s, t = m.find("source"), m.find("translation")
                if s is not None and t is not None and t.text:
                    found[s.text] = t.text
        found.update(NEW_STRINGS.get(lang, {}))
        _CATALOGUES[lang] = found
    return _CATALOGUES[lang].get(text, text)


def esc(s):
    return html.escape(str(s))


# --------------------------------------------------------------------------- components
def btn(label, kind="secondary", size="m", ic=None, cls="", style="", block=False):
    """A button. kind: primary, secondary, quiet (on the ground), danger, disabled. size: s 48, m 64, l 96."""
    i = icon(ic, {"s": 20, "m": 26, "l": 34}[size]) if ic else ""
    b = " block" if block else ""
    lab = f"<span>{label}</span>" if label else ""
    return f'<span class="btn {kind} {size}{b} {cls}" style="{style}">{i}{lab}</span>'


def round_btn(ic, name, size=64, cls=""):
    """A round icon button. Only back and close are icon-only (the house rule)."""
    return f'<span class="btn secondary round {cls}" style="width:{size}px;height:{size}px" aria-label="{esc(name)}">{icon(ic, int(size * .45))}</span>'


def seg(options, selected, size="s", cls=""):
    """A choice. The selected option has the selected fill, a heavier edge and a check mark."""
    out = []
    for o in options:
        on = o == selected
        out.append(f'<span class="opt {size}{" on" if on else ""}">{icon("check", 18) if on else ""}<span>{o}</span></span>')
    return f'<span class="seg {cls}">{"".join(out)}</span>'


def status_bar(v):
    if not v.status_h:
        return ""
    clock = "9:41"
    return (f'<div class="statusbar" style="height:{v.status_h}px" dir="ltr"><span>{clock}</span>'
            f'<span class="sysdots"><i></i><i></i><i></i></span></div>')


def home_indicator(v):
    return f'<div class="homebar" style="height:{v.home_h}px"><i></i></div>' if v.home_h else ""


def topbar(v, title="", back=True, left="", right="", close=False):
    """The bar over every screen: way back on the leading edge, a title, actions on the trailing edge."""
    size = 64
    lead = ""
    if back:
        lead = round_btn("close" if close else "back", v.t("Back"), size, "flip" if v.rtl and not close else "")
    t = f'<h1 class="bartitle">{title}</h1>' if title else ""
    return f'<header class="topbar" style="height:{v.bar_h}px;padding:0 {v.pad}px">{lead}{left}{t}<span class="grow"></span>{right}</header>'


def grownups(v):
    """The way into the parent area, as it appears in a child's bar: a picture and, where there is room, words."""
    if v.phone:
        return f'<span class="btn quiet s" aria-label="{v.t("For grown-ups")}">{icon("person", 22)}</span>'
    return btn(v.t("For grown-ups"), "quiet", "s", "person")


def level_chip(v, level="Starter"):
    """The level a parent set. One, two or three pebbles, and its name."""
    n = {"Starter": 1, "Explorer": 2, "Open": 3}[level]
    pebbles = "".join(f'<i class="{"on" if k < n else ""}"></i>' for k in range(3))
    return f'<span class="level"><span class="pebbles" dir="ltr">{pebbles}</span><span>{v.t(level)}</span></span>'


def bubble(text, side="start", cls=""):
    return f'<div class="bubble {side} {cls}"><span>{text}</span></div>'


def pip_says(state, text, size=104, cls="", **kw):
    """Pip beside a speech bubble: the one way the game talks to a child."""
    return f'<div class="pipsays {cls}">{pip(state, size, **kw)}{bubble(text)}</div>'


def tile(letter, state="", size=120, x=0, y=0, order=None):
    """One die. state: "", path, start, second, found, wrong, doubt, off, pressed."""
    badge = ""
    b = max(22, int(size * .24))
    bs = f'width:{b}px;height:{b}px;font-size:{max(14, int(b * .62))}px'
    if state == "path" and order is not None:
        badge = f'<span class="badge tl num" style="{bs}">{order}</span>'
    elif state == "start":
        badge = f'<span class="badge tl hintmark" style="{bs}">{icon("play", int(b * .62))}</span>'
    elif state == "second":
        badge = f'<span class="badge tl hintmark num" style="{bs}">2</span>'
    elif state == "found":
        badge = f'<span class="badge tr good" style="{bs}">{icon("check", int(b * .72))}</span>'
    elif state == "wrong":
        badge = f'<span class="badge tr bad" style="{bs}">{icon("close", int(b * .66))}</span>'
    elif state == "doubt":
        badge = f'<span class="badge tr ask" style="{bs}">{icon("question", int(b * .72))}</span>'
    font = size * (.44 if len(letter) > 1 else .56)
    return (f'<div class="tile {state}" style="left:{x:.1f}px;top:{y:.1f}px;width:{size:.1f}px;height:{size:.1f}px;'
            f'font-size:{font:.1f}px;border-radius:{size * TOKENS["shape"]["tileRadiusShare"]:.1f}px">'
            f'<span class="glyph">{letter}</span>{badge}</div>')


def board_metrics(side, cols):
    pad = side * TOKENS["shape"]["trayPaddingShare"]
    gap = side * TOKENS["shape"]["tileGapShare"]
    size = (side - 2 * pad - (cols - 1) * gap) / cols
    return pad, gap, size


def board(letters, side, states=None, path=(), cols=None, ribbon=None):
    """The tray and its tiles, `side` px square. path is a list of tile indexes in order: those tiles
    take the path state and a ribbon joins them *underneath*, so it never crosses a letter. The board
    never mirrors in a right-to-left language."""
    states = dict(states or {})
    cols = cols or int(round(len(letters) ** .5))
    pad, gap, size = board_metrics(side, cols)
    pos = [(pad + (i % cols) * (size + gap), pad + (i // cols) * (size + gap)) for i in range(len(letters))]
    orders = {}
    for n, i in enumerate(path, 1):
        states.setdefault(i, "path")
        orders[i] = n
    svg = ""
    if len(path) > 1:
        pts = " ".join(f"{pos[i][0] + size / 2:.1f},{pos[i][1] + size / 2:.1f}" for i in path)
        svg = (f'<svg class="ribbon {ribbon or ""}" width="{side}" height="{side}" viewBox="0 0 {side} {side}">'
               f'<polyline points="{pts}" stroke-width="{size * .46:.1f}"/></svg>')
    tiles = "".join(tile(ch, states.get(i, ""), size, *pos[i], order=orders.get(i)) for i, ch in enumerate(letters))
    return f'<div class="tray" dir="ltr" style="width:{side}px;height:{side}px;border-radius:{side * .075:.0f}px">{svg}{tiles}</div>'


def slot(v, word=None, length=3, family="home", fresh=False):
    """A goal word: empty (one dot a letter and the jewel's dashed socket) or found (the word and its jewel)."""
    size = 26 if v.phone else 36
    if word:
        return (f'<div class="slot full{" fresh" if fresh else ""}">{jewel(family, size)}'
                f'<span class="word" dir="ltr">{word}</span>{icon("check", 20)}</div>')
    dots = "<i></i>" * length
    return f'<div class="slot">{jewel(family, size, empty=True)}<span class="dots" dir="ltr" aria-label="{length}">{dots}</span></div>'


def goals(v, items, columns=2, bonus=None, head=True, style=""):
    """The panel of goal words. items: list of (word_or_None, length, family[, fresh]).
    bonus: list of bonus words, shown under the slots."""
    got = sum(1 for it in items if it[0])
    h = (f'<div class="goalhead"><h2>{v.t("Words to find")}</h2>'
         f'<span class="count">{v.t("%1 of %2", got, len(items))}</span></div>') if head else ""
    cells = "".join(slot(v, it[0], it[1], it[2], len(it) > 3 and it[3]) for it in items)
    b = ""
    if bonus is not None:
        b = bonus_row(v, bonus)
    return (f'<section class="goals panel" style="{style}">{h}'
            f'<div class="slots" style="grid-template-columns:repeat({columns},minmax(0,1fr))">{cells}</div>{b}</section>')


def bonus_row(v, words):
    chips = "".join(f'<span class="chip word" dir="ltr">{w}</span>' for w in words)
    return f'<div class="bonus">{jewel("bonus", 24)}<span class="lbl">{v.t("Bonus words")}</span>{chips}</div>'


def sheet(v, content, width=560, cls="", pip_state=None):
    """A modal card over a scrim. With pip_state, Pip peeks over its top edge."""
    w = min(width, v.w - 2 * v.pad)
    p = ""
    if pip_state:
        size = 110 if v.phone else 148
        p = f'<div class="peek" style="margin-bottom:-{int(size * .16)}px">{pip(pip_state, size, shadow=False)}</div>'
    return f'<div class="scrim"><div class="sheetwrap" style="width:{w}px">{p}<div class="sheet {cls}">{content}</div></div></div>'


def confetti(v, count=70, seed=7, top=0.0, bottom=0.75):
    """A still frame of the confetti burst."""
    import random
    rng = random.Random(seed)
    cols = ["#FF5D8F", "#FFC83D", "#54E0AE", "#B9A8FF", "#4FB4FF"]
    bits = []
    for _ in range(count):
        x, y = rng.uniform(0, v.w), rng.uniform(max(v.h * top, v.status_h + v.bar_h + 12), v.h * bottom)
        w = rng.uniform(7, 14)
        bits.append(f'<rect x="{x:.0f}" y="{y:.0f}" width="{w:.0f}" height="{w * .6:.0f}" rx="2" fill="{rng.choice(cols)}" '
                    f'transform="rotate({rng.uniform(0, 360):.0f} {x:.0f} {y:.0f})"/>')
    return f'<svg class="confetti" width="{v.w}" height="{v.h}" aria-hidden="true">{"".join(bits)}</svg>'


def tabs(v, items, selected):
    """The parent area's tabs. The chosen one is filled and underlined."""
    cells = "".join(f'<span class="tab{' on' if i == selected else ''}">{i}</span>' for i in items)
    return f'<nav class="tabs">{cells}</nav>'


def row(title, hint="", control="", stack=False):
    """A settings row: title and hint, with its control beside them (under them when stack)."""
    h = f'<p class="caption">{hint}</p>' if hint else ""
    return f'<div class="row{" stack" if stack else ""}"><div class="rowtext"><h3>{title}</h3>{h}</div><div class="rowctl">{control}</div></div>'


def chip(label, kind="", ic=None):
    return f'<span class="chip {kind}">{icon(ic, 16) if ic else ""}{label}</span>'


# --------------------------------------------------------------------------- style sheet
def _vars(scheme):
    return "".join(f"--{re.sub(r'([A-Z])', lambda m: '-' + m.group(1).lower(), k)}:{val};" for k, val in C[scheme].items())


def css():
    r = TOKENS["shape"]["radius"]
    return f"""/* Generated by source/make_mockups.py from lagoon-tokens.json. Do not edit. */
:root{{{_vars('day')}
  --display:'Fredoka','Lagoon Hebrew','Noto Sans SC','Microsoft YaHei',system-ui,sans-serif;
  --reading:'Andika','Lagoon Hebrew','Noto Sans SC','Microsoft YaHei',system-ui,sans-serif;
  --s:1;
}}
[data-theme=night]{{{_vars('night')}}}
[lang=yi]{{--display:'Lagoon Hebrew',system-ui,sans-serif}}
[lang=zh_CN]{{--display:'Lagoon SC','Noto Sans SC','Microsoft YaHei',sans-serif;--reading:'Lagoon SC','Noto Sans SC','Microsoft YaHei',sans-serif}}
[lang=ja]{{--display:'Lagoon JP','Noto Sans JP','Yu Gothic UI',sans-serif;--reading:'Lagoon JP','Noto Sans JP','Yu Gothic UI',sans-serif}}
*{{box-sizing:border-box}}
html,body{{margin:0;padding:0}}
body{{background:#10181C;font-family:var(--reading)}}
.shell{{min-height:100vh;display:flex;align-items:center;justify-content:center;padding:56px 24px 24px}}
.bare .shell{{padding:0;min-height:0;display:block}}.bare .toall{{display:none}}.bare .app{{position:absolute;left:0;top:0;border-radius:0}}
.toall{{position:fixed;top:12px;left:12px;z-index:50;font:600 14px system-ui,sans-serif;color:#E8F4F4;text-decoration:none;background:rgba(255,255,255,.12);padding:8px 12px;border-radius:8px}}

.app{{position:relative;overflow:hidden;display:flex;flex-direction:column;color:var(--on-ground);
  background:radial-gradient(130% 80% at 18% -10%,var(--ground-glow) 0%,transparent 46%),linear-gradient(180deg,var(--ground-top),var(--ground-bottom));
  font:400 calc(18px*var(--s))/1.5 var(--reading)}}
.app::after{{content:"";position:absolute;left:-15%;right:-15%;bottom:-22%;height:38%;border-radius:50%;background:radial-gradient(closest-side,rgba(255,255,255,.09),transparent);pointer-events:none}}
.app>*{{position:relative;z-index:1}}
.app[dir=rtl]{{direction:rtl}}
h1,h2,h3,h4,p{{margin:0}}
svg{{flex:none}}
.grow{{flex:1}}
.col{{display:flex;flex-direction:column;min-width:0;min-height:0}}
.line{{display:flex;align-items:center;min-width:0}}
.center{{align-items:center;text-align:center}}

/* type roles */
.t-display{{font:700 calc(48px*var(--s))/1.1 var(--display)}}
.t-title{{font:600 calc(32px*var(--s))/1.15 var(--display)}}
.t-heading{{font:600 calc(24px*var(--s))/1.2 var(--display)}}
.t-label{{font:500 calc(16px*var(--s))/1.2 var(--display)}}
.t-speech{{font:700 calc(26px*var(--s))/1.25 var(--reading)}}
.t-word{{font:700 calc(30px*var(--s))/1.1 var(--reading)}}
.t-num{{font:700 calc(36px*var(--s))/1 var(--reading);font-variant-numeric:tabular-nums}}
.t-body{{font:400 calc(18px*var(--s))/1.5 var(--reading)}}
.caption{{font:400 calc(15px*var(--s))/1.4 var(--reading)}}
.soft{{color:var(--text-soft)}}
.pp .t-display{{font-size:calc(34px*var(--s))}}
.pp .t-title{{font-size:calc(26px*var(--s))}}
.pp .t-heading{{font-size:calc(20px*var(--s))}}
.pp .t-speech{{font-size:calc(20px*var(--s))}}
.pp .t-word{{font-size:calc(22px*var(--s))}}

/* bars */
.statusbar{{flex:none;display:flex;justify-content:space-between;align-items:center;padding:0 24px;font:600 14px system-ui,sans-serif;color:var(--on-ground)}}
.pp .statusbar{{padding:8px 30px 0}}
.sysdots{{display:flex;gap:4px}}.sysdots i{{width:14px;height:9px;border-radius:2px;background:currentColor;opacity:.8}}
.homebar{{flex:none;display:flex;justify-content:center;align-items:flex-end;padding-bottom:7px;margin-top:auto}}
.homebar i{{width:134px;height:5px;border-radius:3px;background:var(--on-ground);opacity:.7}}
.topbar{{flex:none;display:flex;align-items:center;gap:14px}}
.pp .topbar{{gap:8px}}
.bartitle{{font:600 calc(30px*var(--s))/1.1 var(--display)}}
.pp .bartitle{{font-size:calc(22px*var(--s))}}
.wordmark{{display:inline-flex;align-items:center;gap:12px;font:700 calc(34px*var(--s))/1 'Fredoka',var(--display);color:var(--on-ground);text-shadow:0 4px 0 rgba(4,36,46,.45);white-space:nowrap}}
.pp .wordmark{{font-size:calc(24px*var(--s));gap:8px}}

/* surfaces */
.panel{{background:var(--panel);color:var(--text);border-radius:{r['l']}px;box-shadow:0 6px 0 rgba(4,36,46,.30),0 10px 22px rgba(4,36,46,.22)}}
.card{{background:var(--paper);color:var(--text);border-radius:{r['m']}px;box-shadow:0 4px 0 rgba(4,36,46,.18)}}
.pad{{padding:24px}}.pp .pad{{padding:16px}}

/* buttons */
.btn{{position:relative;z-index:1;display:inline-flex;align-items:center;justify-content:center;gap:10px;min-height:48px;min-width:48px;padding:6px 20px;border-radius:{r['m']}px;
  font:600 calc(18px*var(--s))/1.1 var(--display);text-align:center;
  background:var(--paper);color:var(--text);border:2px solid transparent;box-shadow:0 5px 0 rgba(4,36,46,.42),0 8px 14px rgba(4,36,46,.20)}}
.btn.m{{min-height:64px;padding:8px 24px;font-size:calc(22px*var(--s));border-radius:22px}}
.btn.l{{min-height:96px;padding:10px 32px;font-size:calc(30px*var(--s));border-radius:{r['xl']}px;gap:14px}}
.pp .btn.l{{min-height:72px;font-size:calc(24px*var(--s));border-radius:{r['l']}px}}
.pp .btn.m{{font-size:calc(19px*var(--s));padding:6px 10px;gap:6px;min-width:64px}}
.pp .btn.m .icon{{width:20px;height:20px}}
.btn.block{{display:flex;width:100%}}
.btn.primary{{background:var(--primary);color:var(--on-primary);box-shadow:0 6px 0 var(--primary-shade),0 12px 18px rgba(4,36,46,.30)}}
.panel .btn.secondary,.card .btn.secondary,.sheet .btn.secondary{{border-color:var(--edge);box-shadow:0 4px 0 var(--edge)}}
.btn.quiet{{background:rgba(4,36,46,.30);color:var(--on-ground);border-color:rgba(255,255,255,.55);box-shadow:none}}
.panel .btn.quiet,.card .btn.quiet,.sheet .btn.quiet{{background:transparent;color:var(--text);border-color:var(--edge)}}
.btn.danger{{background:var(--paper);color:var(--text);border:3px solid var(--alert);box-shadow:0 4px 0 var(--alert)}}
.btn.danger .icon{{color:var(--alert)}}
.btn.disabled{{background:rgba(4,36,46,.34);color:#C4DEDF;border-color:transparent;box-shadow:none}}
.panel .btn.disabled,.card .btn.disabled,.sheet .btn.disabled{{background:var(--disabled-fill);color:var(--disabled-ink);border:2px dashed var(--disabled-ink)}}
.pp .btn>span{{white-space:nowrap}}.pp .btn.block>span,.pp .btn.wrap>span{{white-space:normal}}
.btn.pressed{{transform:translateY(4px) scale(.98);box-shadow:0 1px 0 rgba(4,36,46,.42)}}
.btn.focus{{outline:4px solid var(--focus-on-ground);outline-offset:3px}}
.panel .btn.focus,.sheet .btn.focus{{outline-color:var(--focus)}}
.btn.round{{padding:0;border-radius:50%;min-height:0}}
.flip .icon{{transform:scaleX(-1)}}
.seg{{display:inline-flex;flex-wrap:wrap;gap:8px}}
.opt{{display:inline-flex;align-items:center;justify-content:center;gap:6px;min-height:48px;min-width:56px;padding:4px 16px;border-radius:{r['m']}px;
  background:var(--paper);color:var(--text);border:2px solid var(--edge);font:600 calc(18px*var(--s))/1.1 var(--display)}}
.opt.m{{min-height:64px;min-width:80px;font-size:calc(22px*var(--s))}}
.opt.on{{background:var(--selected);color:var(--on-selected);border:4px solid var(--text)}}
.tabs{{display:flex;flex-wrap:wrap;gap:8px}}
.tab{{display:inline-flex;align-items:center;min-height:48px;padding:0 18px;border-radius:999px;border:2px solid rgba(255,255,255,.55);color:var(--on-ground);font:600 calc(18px*var(--s))/1 var(--display)}}
.tab.on{{background:var(--paper);color:var(--text);border-color:var(--paper);text-decoration:underline;text-decoration-thickness:4px;text-underline-offset:7px}}
.pp .tab{{padding:0 12px;font-size:calc(16px*var(--s))}}

/* chips, level, rows */
.chip{{display:inline-flex;align-items:center;gap:6px;min-height:32px;padding:2px 12px;border-radius:999px;background:var(--paper);color:var(--text);border:2px solid var(--edge);font:700 calc(15px*var(--s))/1.2 var(--reading)}}
.chip.good{{background:var(--success);color:var(--on-success);border-color:transparent}}
.chip.gold{{background:var(--primary);color:var(--on-primary);border-color:transparent}}
.chip.word{{font-size:calc(18px*var(--s))}}
.level{{display:inline-flex;align-items:center;gap:10px;min-height:40px;padding:4px 16px;border-radius:999px;background:rgba(4,36,46,.38);color:var(--on-ground);font:600 calc(18px*var(--s))/1.1 var(--display)}}
/* on a light surface the chip keeps its own dark ground */
.panel .level,.card .level,.sheet .level{{background:var(--tray);color:#EAF7F5}}
.panel .pebbles i,.card .pebbles i,.sheet .pebbles i{{border-color:#EAF7F5}}
.panel .pebbles i.on,.card .pebbles i.on,.sheet .pebbles i.on{{border-color:var(--primary)}}
.pp .level{{font-size:calc(15px*var(--s));padding:4px 10px;gap:6px;min-height:32px}}
.pebbles{{display:inline-flex;gap:3px;align-items:flex-end}}
.pebbles i{{width:9px;height:9px;border-radius:50%;border:2px solid var(--on-ground)}}
.pebbles i:nth-child(2){{height:13px;border-radius:6px}}.pebbles i:nth-child(3){{height:17px;border-radius:6px}}
.pebbles i.on{{background:var(--primary);border-color:var(--primary)}}
.row{{display:flex;align-items:center;gap:20px;padding:14px 0;border-top:2px solid color-mix(in srgb,var(--edge) 30%,transparent)}}
.row:first-child{{border-top:0}}
.rowtext{{flex:1;min-width:0}}
.rowtext h3{{font:600 calc(19px*var(--s))/1.25 var(--display)}}
.rowtext p{{color:var(--text-soft)}}
.rowctl{{display:flex;justify-content:flex-end;flex:none;max-width:62%}}
.row.stack{{flex-direction:column;align-items:stretch;gap:8px}}.row.stack .rowctl{{justify-content:flex-start;max-width:none}}

/* Pip and speech */
.pipsays{{display:flex;align-items:center;gap:14px;min-width:0}}
.pp .pipsays{{gap:10px}}
.bubble{{position:relative;background:var(--paper);color:var(--text);border-radius:{r['l']}px;padding:14px 20px;font:700 calc(26px*var(--s))/1.25 var(--reading);box-shadow:0 5px 0 rgba(4,36,46,.30);min-width:0}}
.pp .bubble{{font-size:calc(19px*var(--s));padding:10px 14px;border-radius:{r['m']}px}}
.bubble.start::before{{content:"";position:absolute;inset-inline-start:-9px;top:50%;width:20px;height:20px;margin-top:-10px;background:inherit;transform:rotate(45deg);border-radius:4px}}
.bubble.down::before{{content:"";position:absolute;left:50%;bottom:-8px;width:20px;height:20px;margin-left:-10px;background:inherit;transform:rotate(45deg);border-radius:4px}}

/* the board */
.tray{{position:relative;flex:none;background:color-mix(in srgb,var(--tray) 82%,transparent);box-shadow:inset 0 6px 0 rgba(0,0,0,.20),0 7px 0 rgba(4,36,46,.55),0 10px 16px rgba(4,36,46,.24)}}
.tile{{position:absolute;display:grid;place-items:center;background:var(--tile);color:var(--tile-ink);font-family:'Andika',sans-serif;font-weight:700;line-height:1;z-index:2;
  box-shadow:inset 0 -0.09em 0 var(--tile-shade),0 .07em .12em rgba(3,30,40,.42)}}
.tile .glyph{{transform:translateY(-.045em)}}
.tile.pressed{{transform:scale(.93);box-shadow:inset 0 -0.04em 0 var(--tile-shade),0 .02em .05em rgba(3,30,40,.4)}}
.tile.path{{background:var(--primary);color:var(--on-primary);transform:scale(1.04);box-shadow:inset 0 -0.09em 0 var(--primary-shade),0 .12em .18em rgba(3,30,40,.45)}}
.tile.start{{outline:.055em solid var(--primary);outline-offset:.05em}}
.tile.second{{outline:.04em dashed var(--primary);outline-offset:.05em}}
.tile.found{{background:var(--success);color:var(--on-success);box-shadow:inset 0 -0.09em 0 var(--success-shade),0 .12em .18em rgba(3,30,40,.45)}}
.tile.wrong{{outline:.05em dashed var(--alert);outline-offset:-.09em;transform:rotate(-4deg)}}
.tile.doubt{{outline:.045em dashed var(--selected);outline-offset:-.08em}}
.tile.off{{background:var(--disabled-fill);color:var(--disabled-ink);border:3px dashed var(--disabled-ink);box-shadow:none}}
.ribbon{{position:absolute;inset:0;z-index:1;overflow:visible}}
.ribbon polyline{{fill:none;stroke:var(--primary);stroke-linecap:round;stroke-linejoin:round;opacity:.95}}
.ribbon.good polyline{{stroke:var(--success)}}
.badge{{position:absolute;display:grid;place-items:center;border-radius:50%;border:2px solid #fff;font-family:'Andika',sans-serif;font-weight:700;line-height:1;z-index:3}}
.badge.tl{{left:-4px;top:-4px}}.badge.tr{{right:-4px;top:-4px}}
.badge.num{{background:#17324D;color:#fff}}
.badge.hintmark{{background:#FFC83D;color:#17324D;border-color:#17324D}}
.badge.good{{background:#fff;color:#0B6A4C;border-color:#0B6A4C}}
.badge.bad{{background:#fff;color:#B92D62;border-color:#B92D62}}
.badge.ask{{background:#6444E0;color:#fff}}

/* goal words */
.goals{{padding:14px 16px 16px;display:flex;flex-direction:column;gap:10px}}
.pp .goals{{padding:8px 10px 10px;gap:6px;border-radius:{r['m']}px}}
.goalhead{{display:flex;justify-content:space-between;align-items:baseline;gap:12px}}
.goalhead h2{{font:600 calc(23px*var(--s))/1.2 var(--display)}}
.pp .goalhead h2{{font-size:calc(17px*var(--s))}}
.count{{font:700 calc(18px*var(--s))/1 var(--reading);color:var(--text-soft);white-space:nowrap}}
.pp .count{{font-size:calc(15px*var(--s))}}
.slots{{display:grid;gap:8px}}.pp .slots{{gap:5px}}
.slot{{display:flex;align-items:center;gap:10px;min-height:52px;padding:6px 14px;border-radius:{r['m']}px;background:var(--paper);color:var(--text);border:2px dashed var(--edge);min-width:0}}
.pp .slot{{min-height:38px;padding:3px 9px;gap:7px;border-radius:{r['s']}px}}
.slot .word{{flex:1;font:700 calc(28px*var(--s))/1 var(--reading);text-align:start}}
.pp .slot .word{{font-size:calc(21px*var(--s))}}
.slot .dots{{display:flex;gap:8px}}
.slot .dots i{{width:17px;height:17px;border-radius:50%;background:color-mix(in srgb,var(--edge) 30%,transparent);border:2px solid var(--edge)}}
.pp .slot .dots{{gap:5px}}.pp .slot .dots i{{width:12px;height:12px}}
.slot.full{{border-style:solid;border-color:var(--success-shade)}}
.slot.full .icon{{color:var(--text)}}
.slot.fresh{{background:var(--success);color:var(--on-success);transform:scale(1.03)}}
.slot.fresh .icon{{color:var(--on-success)}}
.bonus{{display:flex;align-items:center;gap:8px;flex-wrap:wrap;min-height:32px}}
.bonus .lbl{{font:600 calc(16px*var(--s))/1.2 var(--display)}}
.pp .bonus{{min-height:24px;gap:6px}}.pp .bonus .lbl{{font-size:calc(14px*var(--s))}}
.pp .bonus .chip{{min-height:24px;font-size:calc(15px*var(--s));padding:0 9px}}

/* modal */
.scrim{{position:absolute!important;inset:0;z-index:20!important;display:grid;place-items:center;background:color-mix(in srgb,var(--scrim) 68%,transparent)}}
.sheetwrap{{display:flex;flex-direction:column;align-items:center;max-height:100%}}
.peek{{position:relative;z-index:2}}
.sheet{{width:100%;background:var(--panel);color:var(--text);border-radius:{r['xl']}px;padding:28px;display:flex;flex-direction:column;gap:16px;box-shadow:0 8px 0 rgba(4,36,46,.45),0 22px 48px rgba(0,0,0,.4)}}
.pp .sheet{{padding:20px;gap:12px;border-radius:{r['l']}px}}
.confetti{{position:absolute!important;inset:0;z-index:30!important;pointer-events:none}}

/* the Licences text and the version block */
.mono{{font:400 calc(14px*var(--s))/1.6 'Courier New',monospace;white-space:pre-wrap;direction:ltr;text-align:left}}
"""


FONTS_CSS = """/* Fredoka (SIL OFL, this directory), Andika (SIL OFL, the copy beside the Toybox mockups), Noto Sans
   Hebrew (SIL OFL, this directory, the application's subset). The Chinese and Japanese pages use the
   application's own subsets in assets/fonts when the repository is on disk. */
@font-face{font-family:'Fredoka';src:url('Fredoka-Variable.ttf') format('truetype');font-weight:300 700}
@font-face{font-family:'Andika';src:url('../../toybox/fonts/Andika-Regular.ttf') format('truetype');font-weight:400}
@font-face{font-family:'Andika';src:url('../../toybox/fonts/Andika-Bold.ttf') format('truetype');font-weight:700}
@font-face{font-family:'Lagoon Hebrew';src:url('NotoSansHebrew-Regular.ttf') format('truetype');font-weight:400}
@font-face{font-family:'Lagoon Hebrew';src:url('NotoSansHebrew-Bold.ttf') format('truetype');font-weight:500 700}
@font-face{font-family:'Lagoon SC';src:url('../../../../assets/fonts/NotoSansSC-Regular.ttf') format('truetype');font-weight:400}
@font-face{font-family:'Lagoon SC';src:url('../../../../assets/fonts/NotoSansSC-Bold.ttf') format('truetype');font-weight:500 700}
@font-face{font-family:'Lagoon JP';src:url('../../../../assets/fonts/NotoSansJP-Regular.ttf') format('truetype');font-weight:400}
@font-face{font-family:'Lagoon JP';src:url('../../../../assets/fonts/NotoSansJP-Bold.ttf') format('truetype');font-weight:500 700}
"""


def page(s, vp_key):
    """The whole HTML document of one screen at one viewport."""
    w, h, name = VIEWPORTS[vp_key]
    h = s.height or h
    v = Viewport(vp_key, w, h, name, s.lang, s.theme, s.scale)
    inner = s.fn(v)
    return f"""<!doctype html>
<html lang="{s.lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Lagoon: {esc(s.title)} ({name.lower()})</title>
<link rel="stylesheet" href="../fonts/fonts.css">
<link rel="stylesheet" href="../lagoon.css">
<script>if(location.hash==='#bare')document.documentElement.classList.add('bare')</script>
</head>
<body>
<a class="toall" href="../gallery.html">&#8592; All screens</a>
<div class="shell">
<div class="app {vp_key}" data-theme="{s.theme}" dir="{'rtl' if v.rtl else 'ltr'}" lang="{s.lang}" style="width:{w}px;height:{h}px;--s:{s.scale}">
{status_bar(v)}
{inner}
{home_indicator(v)}
</div>
</div>
</body>
</html>
"""
