# SPDX-License-Identifier: GPL-3.0-or-later
"""Home, the treasure box before a board, and what comes after one: the summary, My jewels and the
earlier boards."""

from kit import *

# Lagoon's new sentences that the Home variants show and kit.NEW_STRINGS does not have (mechanical,
# unreviewed, like the kit's).
LOCAL = {
    "he": {"Hello! Shall we play?": "שלום! נשחק?"},
}


def tr(v, text, *args):
    s = LOCAL.get(v.lang, {}).get(text)
    return s if s else v.t(text, *args)


STYLE = """<style>
.hm-main{flex:1;min-height:0;display:flex;flex-direction:column;overflow:hidden}
/* the treasure box */
.hm-chest{display:block;max-width:100%;overflow:visible}
.hm-fill{flex:1;min-height:0;min-width:0;display:flex;align-items:center;justify-content:center;position:relative}
.hm-fill>svg{position:absolute;inset:0;width:100%;height:100%}
/* home */
.hm-play{display:flex;flex-direction:column;min-height:0;min-width:0;padding:20px;gap:14px}
.pp .hm-play{padding:12px;gap:8px}
.hm-scene{flex:1;min-height:0;display:flex;flex-direction:column;border-radius:24px;padding:18px;gap:8px;
  background:radial-gradient(110% 90% at 50% 0%,var(--ground-glow),transparent 70%),var(--ground-bottom);color:var(--on-ground)}
.pp .hm-scene{padding:10px;border-radius:18px}
.hm-cast{flex:1;min-height:0;display:flex;align-items:flex-end;gap:8px}
.hm-cast .hm-fill{align-self:stretch}
.hm-words{display:flex;flex-direction:column;gap:4px;text-align:start}
.hm-link{display:flex;align-items:center;gap:16px;min-height:96px;padding:14px 18px;min-width:0}
.pp .hm-link{min-height:68px;padding:8px 12px;gap:10px;flex:none}
.tl .hm-link,.desk .hm-link{flex-wrap:wrap;align-content:center;min-height:150px;row-gap:10px;padding:14px 20px}
.tl .hm-link>:first-child,.desk .hm-link>:first-child{flex-basis:100%}
.desk .hm-link{min-height:132px}
.desk .hm-link .hm-disc{width:48px;height:48px;flex-basis:48px;margin-inline-end:calc(100% - 48px)}
.tl .hm-link .hm-disc{flex-basis:64px;margin-inline-end:calc(100% - 64px)}
.hm-link .hm-name{flex:1;min-width:0}
.hm-side>.hm-link{flex:1}.hm-side>.hm-grown{flex:none}
.hm-link.flip-arrow>.icon:last-child{transform:scaleX(-1)}
.hm-gems{display:flex;gap:2px;flex:none}
.hm-disc{flex:none;width:64px;height:64px;border-radius:50%;display:grid;place-items:center;background:var(--paper);border:2px solid var(--edge)}
.pp .hm-disc{width:44px;height:44px}
.hm-grown{display:flex;gap:16px;padding:18px;min-width:0;align-items:center;border-radius:24px;
  background:rgba(4,36,46,.34);border:2px dashed rgba(255,255,255,.6);color:var(--on-ground)}
.pp .hm-grown{padding:10px 12px;gap:10px;border-radius:18px}
.hm-grown .hm-disc{background:transparent;border-color:rgba(255,255,255,.6)}
.hm-tag{display:inline-flex;align-items:center;gap:6px;align-self:flex-start;font:600 calc(15px*var(--s))/1.2 var(--display);
  padding:3px 10px;border-radius:999px;background:var(--paper);color:var(--text)}
.hm-foot{text-align:center;opacity:.9}
/* box */
.hm-sizes{display:flex;gap:14px}
.hm-size{flex:1;display:flex;align-items:center;justify-content:center;gap:14px;min-height:104px;padding:10px;position:relative;
  border-radius:24px;background:var(--paper);color:var(--text);border:2px solid var(--edge);box-shadow:0 5px 0 rgba(4,36,46,.42);
  font:700 calc(32px*var(--s))/1 var(--reading)}
.pp .hm-size{min-height:72px;border-radius:18px;font-size:calc(24px*var(--s));gap:10px}
.hm-size.on{background:var(--selected);color:var(--on-selected);border:4px solid var(--text)}
.hm-size.dim{background:var(--disabled-fill);color:var(--disabled-ink);border:2px dashed var(--disabled-ink);box-shadow:none}
.hm-size.dim.on{border:4px solid var(--disabled-ink)}
.hm-size .hm-tick{position:absolute;top:-8px;inset-inline-end:-6px;width:30px;height:30px;border-radius:50%;display:grid;place-items:center;
  background:var(--paper);color:var(--text);border:3px solid var(--text)}
/* summary */
.hm-won{display:flex;flex-direction:column;gap:12px;padding:20px;width:100%}
.pp .hm-won{padding:12px;gap:8px}
.hm-won .slot{min-height:64px}.pp .hm-won .slot{min-height:48px}
.hm-won .bonus{padding-top:6px}
.hm-over{position:relative;z-index:31!important}
.app>header:has(~.hm-over){z-index:31}
.hm-cheer{display:flex;flex-direction:column;align-items:center;gap:18px;text-align:center}
.pp .hm-cheer{gap:12px}
.hm-cheer .bubble{font-size:calc(36px*var(--s));padding:16px 28px}
.pp .hm-cheer .bubble{font-size:calc(24px*var(--s));padding:10px 16px}
/* jewels */
.hm-shelves{display:grid;gap:12px;align-content:start}
.hm-shelf{display:flex;flex-direction:column;justify-content:center;gap:8px;padding:10px 12px 12px;border-radius:18px;
  background:var(--panel);color:var(--text);box-shadow:0 5px 0 rgba(4,36,46,.30);min-width:0}
.hm-shelfhead{display:flex;justify-content:space-between;align-items:baseline;gap:8px}
.hm-shelfhead h3{font:600 calc(20px*var(--s))/1.2 var(--display)}
.hm-places{display:flex;justify-content:space-between;gap:4px;border-bottom:6px solid color-mix(in srgb,var(--edge) 55%,transparent);border-radius:3px;padding-bottom:3px}
.hm-place{display:flex;flex-direction:column;align-items:center;gap:1px;flex:1;min-width:0;color:var(--edge)}
.hm-place b{font:700 calc(18px*var(--s))/1.15 var(--reading);color:var(--text);height:1.15em}
.hm-total{display:flex;align-items:center;justify-content:center;gap:16px;padding:12px 16px;border-radius:18px;
  background:rgba(4,36,46,.34);color:var(--on-ground);min-width:0}
.hm-total .t-num{font-size:calc(52px*var(--s))}
.pp .hm-total .t-num{font-size:calc(38px*var(--s))}
.hm-more{position:absolute!important;left:0;right:0;bottom:0;height:32px;background:linear-gradient(transparent,var(--ground-bottom));z-index:3!important}
.desk .hm-shelf{gap:4px;padding:8px 12px}
.hm-sockets{display:flex;flex-wrap:wrap;justify-content:center;gap:14px;color:var(--edge)}
/* history */
.hm-past .tray{box-shadow:inset 0 3px 0 rgba(0,0,0,.2),0 4px 0 rgba(4,36,46,.45)!important}
.hm-boards{display:grid;gap:20px 16px;justify-items:center}
.pp .hm-boards{gap:14px 10px}
.hm-past{display:flex;flex-direction:column;align-items:center;gap:12px}
.pp .hm-past{gap:10px}
.hm-past p{font:700 calc(17px*var(--s))/1.2 var(--reading)}
.pp .hm-past p{font-size:calc(15px*var(--s))}
.hm-past .hm-gems{margin-top:-8px;min-height:22px}
.hm-sheethead{display:flex;align-items:center;justify-content:space-between;gap:12px}
</style>"""


# --------------------------------------------------------------------------- the treasure box
WOOD, WOOD_LIGHT, WOOD_DARK, WOOD_EDGE, GOLD, GOLD_EDGE = "#B8663A", "#D5864B", "#8C4722", "#5A2A10", "#FFC83D", "#9A6400"


def _die(cx, cy, s, letter, turn=0):
    return (f'<g transform="rotate({turn} {cx} {cy})">'
            f'<rect x="{cx - s / 2:.1f}" y="{cy - s / 2 + s * .08:.1f}" width="{s:.1f}" height="{s:.1f}" rx="{s * .26:.1f}" fill="#C9B48C"/>'
            f'<rect x="{cx - s / 2:.1f}" y="{cy - s / 2:.1f}" width="{s:.1f}" height="{s * .96:.1f}" rx="{s * .26:.1f}" fill="#FFF9EC"/>'
            f'<text x="{cx:.1f}" y="{cy + s * .2:.1f}" text-anchor="middle" font-family="Andika" font-weight="700" '
            f'font-size="{s * .6:.1f}" fill="#17324D">{letter}</text></g>')


def _front():
    """The box's front: wood, two gold bands and the clasp with its jewel."""
    bands = "".join(f'<rect x="{x}" y="196" width="26" height="106" fill="{GOLD}" stroke="{GOLD_EDGE}" stroke-width="4"/>' for x in (78, 296))
    return (f'<rect x="40" y="196" width="320" height="106" rx="22" fill="{WOOD}" stroke="{WOOD_EDGE}" stroke-width="6"/>'
            f'<path d="M48 250 H352" stroke="{WOOD_DARK}" stroke-width="5" stroke-linecap="round"/>{bands}'
            f'<rect x="170" y="196" width="60" height="58" rx="14" fill="{GOLD}" stroke="{GOLD_EDGE}" stroke-width="5"/>'
            f'<path d="M200 208 L216 224 L200 242 L184 224Z" fill="#FF5D8F" stroke="#8E1D49" stroke-width="4" stroke-linejoin="round"/>')


def _closed(n):
    """The lid on: a window in it shows the dice, as many a side as the board chosen."""
    letters = "SATPINEOMRDGLUBH"
    lid = (f'<path d="M88 42 H312 Q326 42 331 54 L372 176 Q378 192 360 192 H40 Q22 192 28 176 L69 54 Q74 42 88 42Z" '
           f'fill="{WOOD_LIGHT}" stroke="{WOOD_EDGE}" stroke-width="6" stroke-linejoin="round"/>'
           f'<path d="M95 55 H305 L343 175 H57Z" fill="#08414F" stroke="{GOLD}" stroke-width="7" stroke-linejoin="round"/>')
    dice = ""
    for r in range(n):
        y = 61 + (r + .5) * 108 / n
        s = 108 / n * (.9 + .12 * r / n)
        for c in range(n):
            x = 200 + (c - (n - 1) / 2) * s * 1.5
            dice += _die(x, y, s * .94, letters[r * n + c], (-7, 5, -3, 8)[(r * 3 + c) % 4])
    shine = '<path d="M103 68 L84 122" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".55"/>'
    rim = f'<rect x="28" y="180" width="344" height="30" rx="13" fill="{WOOD_LIGHT}" stroke="{WOOD_EDGE}" stroke-width="6"/>'
    return _front() + lid + dice + shine + rim


def _open():
    """The lid lifting: light comes out and the dice peek over the edge."""
    rays = "".join(f'<path d="M200 190 L{x1} {y1} L{x2} {y2}Z" fill="#FFE89A" opacity=".38"/>' for x1, y1, x2, y2 in
                   [(-20, 110, 6, 62), (30, 6, 92, -26), (308, -26, 370, 6), (394, 62, 420, 110)])
    lid = (f'<path d="M66 118 L92 22 Q96 8 112 8 H288 Q304 8 308 22 L334 118Z" fill="{WOOD_DARK}" stroke="{WOOD_EDGE}" stroke-width="6" stroke-linejoin="round"/>'
           f'<path d="M96 100 L114 34 H286 L304 100Z" fill="#6E3517" stroke="{GOLD}" stroke-width="7" stroke-linejoin="round"/>')
    inside = f'<path d="M66 128 H334 L360 200 H40Z" fill="#3A1A08" stroke="{WOOD_EDGE}" stroke-width="6" stroke-linejoin="round"/>'
    dice = (_die(112, 156, 48, "S", -14) + _die(170, 146, 54, "A", 9) + _die(234, 153, 52, "T", -7) + _die(292, 155, 46, "P", 12)
            + _die(206, 100, 40, "M", 22))
    rim = f'<rect x="28" y="188" width="344" height="22" rx="10" fill="{WOOD_LIGHT}" stroke="{WOOD_EDGE}" stroke-width="6"/>'
    spark = "".join(f'<path d="M{x} {y - s} L{x + s * .3} {y - s * .3} L{x + s} {y} L{x + s * .3} {y + s * .3} L{x} {y + s} '
                    f'L{x - s * .3} {y + s * .3} L{x - s} {y} L{x - s * .3} {y - s * .3}Z" fill="#FFF3B8"/>'
                    for x, y, s in [(48, 80, 15), (356, 142, 11), (330, 46, 18), (134, 124, 9)])
    return rays + lid + inside + dice + _front() + rim + spark


def chest(n=3, state="closed", width=None):
    """The treasure box as SVG. state: closed, shaking, open. Without a width it fills its .hm-fill."""
    shadow = '<ellipse cx="200" cy="312" rx="178" ry="17" fill="#04242E" opacity=".38"/>'
    if state == "open":
        art = shadow + _open()
    elif state == "shaking":
        lines = "".join(f'<path d="{d}" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" opacity="{o}"/>' for d, o in
                        [("M22 108 Q-4 160 12 214", .9), ("M-8 130 Q-22 164 -12 196", .6), ("M378 92 Q406 146 388 202", .9),
                         ("M408 114 Q424 150 414 184", .6), ("M150 36 L138 12", .8), ("M200 30 V4", .8), ("M250 36 L262 12", .8)])
        art = (shadow + f'<g transform="rotate(8 200 250)" opacity=".28">{_closed(n)}</g>'
               f'<g transform="rotate(-9 200 250) translate(0 -14)">{_closed(n)}</g>' + lines)
    else:
        art = shadow + _closed(n)
    size = f'width="{width}" height="{int(width * .86)}"' if width else 'preserveAspectRatio="xMidYMid meet"'
    return f'<svg class="hm-chest" {size} viewBox="-20 -10 440 345" aria-hidden="true" direction="ltr">{art}</svg>'


# --------------------------------------------------------------------------- home
def wordmark(v):
    return f'<span class="wordmark">{jewel("animals", 30 if v.phone else 44)}<span dir="ltr">Snap and Spell</span></span>'


def play_card(v, style=""):
    big = v.scale > 1
    pip_size = 96 if v.phone else (150 if big or v.key in ("tl", "desk") else 190)
    if v.phone and big:
        pip_size = 64
    title = f'<h2 class="t-title">{v.t("Play on my own")}</h2>'
    sub = "" if big or v.phone else f'<p class="t-body soft">{v.t("Shake the box. Find words. Collect jewels.")}</p>'
    play = btn(v.t("Play"), "primary", "l", "play", block=True)
    scene = (f'<div class="hm-scene"><div class="line">{bubble(tr(v, "Hello! Shall we play?"), "down")}</div>'
             f'<div class="hm-cast">{pip("happy", pip_size)}<div class="hm-fill">{chest(3)}</div></div></div>')
    if v.phone and big:
        # No room for the chest: Pip alone, so every way on stays on the screen.
        scene = (f'<div class="hm-scene" style="align-items:center;justify-content:center">'
                 f'{bubble(tr(v, "Hello! Shall we play?"), "down")}{pip("happy", pip_size)}</div>')
    return (f'<section class="hm-play panel" style="{style}">{scene}'
            f'<div class="hm-words">{title}{sub}</div>{play}</section>')


def jewel_link(v):
    n = 3 if v.phone or v.lang != "en" or v.scale > 1 else 4  # longer names need the width
    gems = "".join(jewel(f, 26 if v.phone else 36) for f in ("animals", "food", "home", "nature")[:n])
    arrow = icon("forward", 24)
    return (f'<div class="hm-link panel{" flip-arrow" if v.rtl else ""}"><span class="hm-gems">{gems}</span>'
            f'<span class="hm-name t-heading">{v.t("My jewels")}</span>{arrow}</div>')


def boards_link(v):
    return (f'<div class="hm-link panel{" flip-arrow" if v.rtl else ""}"><span class="hm-disc">{icon("boards", 24 if v.phone else 32)}</span>'
            f'<span class="hm-name t-heading">{v.t("Earlier boards")}</span>{icon("forward", 24)}</div>')


def real_board_card(v, column=False):
    """The grown-ups' way to play: a dashed outline on the water, not a pebble, and a lock tag."""
    tag = f'<span class="hm-tag">{icon("lock", 15)}{v.t("For grown-ups")}</span>'
    hint = ""
    if not v.phone and v.scale == 1:
        hint = f'<p class="caption">{v.t("Use the camera, or type the board. A grown-up sets this up.")}</p>'
    go = btn(v.t("Continue"), "quiet", "s")
    name = f'<h3 class="t-heading">{v.t("Play with a real board")}</h3>'
    if column:
        return (f'<div class="hm-grown" style="flex-direction:column;align-items:stretch;gap:10px">'
                f'<div class="line" style="gap:12px"><span class="hm-disc">{icon("camera", 32)}</span>{tag}</div>{name}{hint}{go}</div>')
    side = "" if v.phone else go
    arrow = f'<span class="{"flip" if v.rtl else ""}" style="display:flex">{icon("forward", 24)}</span>' if v.phone else ""
    return (f'<div class="hm-grown"><span class="hm-disc">{icon("camera", 22 if v.phone else 32)}</span>'
            f'<div class="col" style="flex:1;gap:4px">{tag}{name}{hint}</div>{side}{arrow}</div>')


def home_screen(v):
    bar = topbar(v, back=False, left=wordmark(v), right=grownups(v))
    foot = f'<p class="caption hm-foot">{v.t("Everything stays on this device.")}</p>'
    p = v.pad
    if v.portrait:
        gap = 12 if v.phone else 20
        if v.phone:
            links = jewel_link(v)
        else:
            links = f'<div style="display:grid;grid-template-columns:1fr 1fr;gap:{gap}px">{jewel_link(v)}{boards_link(v)}</div>'
        if v.phone:
            links += boards_link(v)
        if v.phone and v.scale > 1:
            gap = 8
        return (STYLE + bar + f'<main class="hm-main" style="padding:4px {p}px 0;gap:{gap}px">'
                f'{play_card(v, "flex:1")}{links}{real_board_card(v)}{foot}</main>')
    side_w = 340 if v.key == "tl" else 350
    column = (f'<div class="col hm-side" style="width:{side_w}px;gap:18px">'
              f'{jewel_link(v)}{boards_link(v)}{real_board_card(v, column=True)}</div>')
    return (STYLE + bar + f'<main class="hm-main" style="padding:4px {p}px 0;gap:10px">'
            f'<div style="flex:1;min-height:0;display:flex;gap:{p}px;padding-bottom:6px">{play_card(v, "flex:1")}{column}</div>'
            f'{foot}<div style="height:6px;flex:none"></div></main>')


screen("home", "Home",
       "One big Play card with Pip and the treasure box for the child, with My jewels and the earlier boards one press away. Playing with a real board is a dashed, locked card marked for grown-ups.",
       group="Home", app="01-home-light, 02-home-min-size")(home_screen)

screen("home-night", "Home: night", "The same page after dark: the water and the panels deepen, Play stays mango.",
       group="Home", vps=("tp", "pp"), app="24-home-dark", theme="night")(home_screen)

screen("home-text150", "Home: large text",
       "Text at 150%. The picture gives up height and the hint lines step aside, so Play and both other ways stay in view.",
       group="Home", vps=("tp", "pp"), app="19-home-text-150", scale=1.5)(home_screen)

screen("home-hebrew", "Home: Hebrew, right to left", "The whole page mirrors; the wordmark stays in English.",
       group="Home", vps=("tp", "pp"), app="20-home-hebrew-rtl", lang="he")(home_screen)

screen("home-chinese", "Home: Chinese", "Simplified Chinese, in the application's own Noto Sans SC subset.",
       group="Home", vps=("tp", "pp"), app="21-home-chinese", lang="zh_CN")(home_screen)

screen("home-japanese", "Home: Japanese", "Japanese, in the application's own Noto Sans JP subset.",
       group="Home", vps=("tp", "pp"), app="26-home-japanese", lang="ja")(home_screen)


# --------------------------------------------------------------------------- the box
def mini_grid(n, size):
    cell = (size - (n - 1) * 3) / n
    cells = "".join(f'<rect x="{c * (cell + 3):.1f}" y="{r * (cell + 3):.1f}" width="{cell:.1f}" height="{cell:.1f}" rx="{cell * .25:.1f}" '
                    f'fill="#FFF9EC" stroke="#17324D" stroke-width="1.6"/>' for r in range(n) for c in range(n))
    return f'<svg width="{size}" height="{size}" viewBox="-1 -1 {size + 2} {size + 2}" aria-hidden="true">{cells}</svg>'


def size_choice(v, selected=3, busy=False):
    out = ""
    for n in (3, 4):
        on = n == selected
        cls = ("on " if on else "") + ("dim" if busy else "")
        tick = f'<span class="hm-tick">{icon("check", 18)}</span>' if on else ""
        out += (f'<div class="hm-size {cls}" aria-label="{v.t("%1 by %1 board", n)}">{mini_grid(n, 42 if v.phone else 60)}'
                f'<span dir="ltr">{n} × {n}</span>{tick}</div>')
    return f'<div class="hm-sizes">{out}</div>'


def box_bar(v):
    return topbar(v, left=level_chip(v, "Starter"), right=grownups(v))


def drop_art(side):
    """The dice on their way down: the bottom row has landed, the others are still in the air."""
    pad, gap, size = board_metrics(side, 3)
    # (column, row, how far above its place, turn)
    air = [(0, 0, .62, -24), (1, 0, .92, 17), (2, 0, .50, 31), (0, 1, .34, 14), (1, 1, .47, -19), (2, 1, .20, -11),
           (0, 2, 0, 0), (1, 2, 0, -3), (2, 2, .07, 8)]
    holes, tiles, trails = "", "", ""
    for i, (c, r, up, turn) in enumerate(air):
        x, y = pad + c * (size + gap), pad + r * (size + gap)
        holes += f'<div style="position:absolute;left:{x:.1f}px;top:{y:.1f}px;width:{size:.1f}px;height:{size:.1f}px;border-radius:{size * .26:.1f}px;background:rgba(0,0,0,.22)"></div>'
        ty = y - up * size
        tiles += tile("SATPINEOM"[i], "", size, x, ty).replace('style="', f'style="transform:rotate({turn}deg);', 1)
        if up > .15:
            for k, fx in enumerate((.28, .5, .72)):
                length = size * (.30 if k == 1 else .2)
                trails += (f'<div style="position:absolute;left:{x + size * fx - 3:.1f}px;top:{ty - length - size * .1:.1f}px;width:6px;height:{length:.1f}px;'
                           f'border-radius:3px;background:linear-gradient(transparent,rgba(255,255,255,.8));z-index:1"></div>')
    return (f'<div class="tray" dir="ltr" style="width:{side}px;height:{side}px;border-radius:{side * .075:.0f}px">'
            f'{holes}{trails}{tiles}</div>')


def box_screen(v, frame="closed", size=3):
    busy = frame != "closed"
    pip_state, says = {
        "closed": ("idle", "Pick one. Then shake!"),
        "shaking": ("cheer", "Shake, shake, shake!"),
        "lid": ("look", "Ooh, look inside!"),
        "drop": ("happy", "Here come the letters!"),
    }[frame]
    says = tr(v, says)
    shake = btn(v.t("Shaking the box…") if busy else v.t("Shake"), "disabled" if busy else "primary", "l", "shake", block=True)
    choose = f'<h2 class="t-heading">{v.t("Choose a board")}</h2>'
    p = v.pad

    def art(side):
        if frame == "drop":
            return f'<div style="padding-top:{int(side * .2)}px">{drop_art(side)}</div>'
        return chest(size, {"closed": "closed", "shaking": "shaking", "lid": "open"}[frame], side)

    if v.portrait:
        side = (361 if v.phone else 640) if frame != "drop" else (290 if v.phone else 420)
        return (STYLE + box_bar(v) + f'<main class="hm-main" style="padding:4px {p}px 0;gap:{10 if v.phone else 18}px">'
                f'<div style="display:flex;justify-content:center">{pip_says(pip_state, says, 80 if v.phone else 120)}</div>'
                f'<div class="hm-fill">{art(side)}</div>'
                f'<div class="col" style="gap:{10 if v.phone else 16}px">{choose}{size_choice(v, size, busy)}</div>'
                f'<div style="padding:{4 if v.phone else 8}px 0 {8 if v.phone else 14}px">{shake}</div></main>')
    column_w = 400 if v.key == "tl" else 420
    says = says.replace(". ", ".<br>")
    side = min(v.w - column_w - 3 * p, int((v.inner_h - 30) / .86))
    if frame == "drop":
        side = int((v.inner_h - 30) / 1.2)
    return (STYLE + box_bar(v) + f'<main style="flex:1;min-height:0;display:flex;gap:{p}px;padding:0 {p}px 16px">'
            f'<div class="hm-fill">{art(side)}</div>'
            f'<div class="col" style="width:{column_w}px;justify-content:center;gap:40px">'
            f'<div style="display:flex;justify-content:center">{pip_says(pip_state, says, 120)}</div>'
            f'<div class="col" style="gap:16px">{choose}{size_choice(v, size, busy)}</div>{shake}</div></main>')


screen("box", "The treasure box",
       "The closed box shows the dice through its lid, as many a side as the board chosen: 3 or 4. The level is a chip the child can read but not change, and Shake is the one big button.",
       group="Solo Play", app="03-solo-box, 27-scene (closed box)")(box_screen)

screen("box-shaking", "The box: shaking", "A frame of the shake: the box rocks and the controls wait, saying so on the button.",
       group="Solo Play", vps=("tp", "pp"), app="27-scene (a shake)")(lambda v: box_screen(v, "shaking"))

screen("box-lid", "The box: the lid lifts", "A frame of the lid lifting: light spills out and the dice peek over the edge.",
       group="Solo Play", vps=("tp", "pp"), app="27-scene (the lid lifting)")(lambda v: box_screen(v, "lid"))

screen("box-drop", "The box: the dice drop", "A frame of the drop: the dice tumble into the tray, bottom row first, and settle into the board.",
       group="Solo Play", vps=("tp", "pp"), app="27-scene (the drop under way)")(lambda v: box_screen(v, "drop"))


# --------------------------------------------------------------------------- after a board
CLEARED = [("ant", "animals"), ("pie", "food"), ("pin", "clothes"), ("tap", "home"), ("mop", "home")]
BONUS = ["tin", "sit"]


def summary(v, cleared):
    words = CLEARED if cleared else [CLEARED[0], CLEARED[1], CLEARED[4]]
    bonus = BONUS if cleared else BONUS[:1]
    says = v.t("You found all %1 words!", len(words)) if cleared else tr(v, "You found %1 words!", len(words))
    state = "cheer" if cleared else "happy"
    cols = 2 if v.portrait else 1
    slots = "".join(slot(v, w, len(w), f) for w, f in words)
    if cleared and cols == 2:
        # Five words in two columns: the last one keeps its width and sits in the middle.
        last = slot(v, "mop", 3, "home")
        centred = 'class="slot full" style="grid-column:1/-1;justify-self:center;width:calc(50% - 4px)"'
        slots = slots.replace(last, last.replace('class="slot full"', centred))
    elif cols == 2:
        slots = "".join(slot(v, w, len(w), f).replace('class="slot full"', 'class="slot full" style="grid-column:1/-1"') for w, f in words)
    safe = "" if cleared else f'<p class="t-body soft" style="text-align:center">{v.t("Your words are safe in your collection.")}</p>'
    panel = (f'<section class="hm-won panel"><h2 class="t-heading">{v.t("My words")}</h2>'
             f'<div class="slots" style="grid-template-columns:repeat({cols},minmax(0,1fr))">{slots}</div>{bonus_row(v, bonus)}{safe}</section>')
    again = btn(v.t("Play again"), "primary", "l", "retry", block=True)
    home = btn(v.t("Home"), "secondary", "m", "home", block=True)
    buttons = f'<div class="col" style="gap:{14 if v.phone else 18}px;width:100%">{again}{home}</div>'
    party = confetti(v, 55 if v.phone else 90, seed=11, top=0.01, bottom=0.34 if v.portrait else 0.2) if cleared else ""
    p = v.pad
    if v.portrait:
        size = (150 if cleared else 160) if v.phone else 270
        return (STYLE + topbar(v, close=True) + f'<main class="hm-main hm-over" style="padding:0 {p if v.phone else 97}px {8 if v.phone else 24}px;justify-content:space-between;gap:10px">'
                f'<div class="hm-cheer">{bubble(says, "down")}{pip(state, size)}</div>{panel}{buttons}</main>{party}')
    return (STYLE + topbar(v, close=True) + f'<main class="hm-over" style="flex:1;min-height:0;display:flex;gap:40px;padding:0 {56 if v.key == "tl" else 72}px 24px;align-items:stretch">'
            f'<div class="col hm-cheer" style="flex:1;justify-content:space-between;gap:12px">{bubble(says, "down")}{pip(state, 290 if v.key == "tl" else 240)}{buttons}</div>'
            f'<div class="col" style="flex:1;justify-content:center">{panel}</div></main>{party}')


screen("summary-cleared", "Board cleared",
       "Every word found: Pip cheers under the confetti, each word shows its jewel and the bonus words follow. No points, stars to chase or streak; Play again leads and Home is below it.",
       group="After a board", app="07-solo-summary")(lambda v: summary(v, True))

screen("summary-finished", "Board finished early",
       "The child pressed Finish with 3 of 5 found. Pip is just as glad, the words found are listed and kept, and nothing says what was missed.",
       group="After a board", vps=("tp", "tl", "pp"))(lambda v: summary(v, False))


# --------------------------------------------------------------------------- my jewels
FAMILY_NAMES = {"animals": "Animals", "food": "Food", "home": "Home things", "clothes": "Clothes", "body": "My body",
                "nature": "Outside", "transport": "Things that go", "family": "Family", "colors": "Colours",
                "shapes": "Shapes", "bonus": "Bonus words"}
FOUND = {"animals": ["ant", "cat", "dog", "pig"], "food": ["pie", "egg", "jam"], "home": ["mop", "tap", "bed", "cup", "pan"],
         "clothes": ["pin", "hat"], "body": ["leg", "arm", "lip"], "nature": ["mud", "sun"], "transport": ["bus", "van"],
         "family": ["mum", "dad"], "colors": ["red"], "shapes": [], "bonus": ["tin", "sit", "pot"]}


def shelf(v, family, places, gem):
    words = FOUND[family][:places]
    cells = "".join(f'<span class="hm-place">{jewel(family, gem)}<b dir="ltr">{w}</b></span>' for w in words)
    cells += "".join(f'<span class="hm-place">{jewel(family, gem, empty=True)}<b></b></span>' for _ in range(places - len(words)))
    return (f'<div class="hm-shelf"><div class="hm-shelfhead"><h3>{v.t(FAMILY_NAMES[family])}</h3>'
            f'<span class="count">{len(FOUND[family])}</span></div><div class="hm-places" dir="ltr">{cells}</div></div>')


def jewels_screen(v):
    total = sum(len(w) for w in FOUND.values())
    tally = (f'<div class="hm-total">{jewel("bonus", 44 if v.phone else 56)}<span class="t-num">{total}</span>'
             f'<span class="t-heading">{tr(v, "jewels collected")}</span></div>')
    bar = topbar(v, v.t("My jewels"))
    p = v.pad
    families = list(FOUND)
    if v.phone:
        shelves = "".join(shelf(v, f, 5, 44) for f in families)
        return (STYLE + bar + f'<main class="hm-main" style="padding:0 {p}px;position:relative">'
                f'<div class="hm-shelves" style="grid-template-columns:minmax(0,1fr);grid-auto-rows:max-content">{tally}{shelves}</div></main>'
                f'<div class="hm-more" style="bottom:{v.home_h}px"></div>')
    cols, rows, places, gem = {"tp": (2, 6, 5, 60), "tl": (3, 4, 5, 52), "desk": (3, 4, 5, 48)}[v.key]
    shelves = "".join(shelf(v, f, places, gem) for f in families)
    return (STYLE + bar + f'<main class="hm-main" style="padding:4px {p}px {18 if v.tablet else 16}px">'
            f'<div class="hm-shelves" style="flex:1;grid-template-columns:repeat({cols},minmax(0,1fr));grid-template-rows:repeat({rows},minmax(0,1fr));align-content:stretch;gap:{10 if v.desktop else 14}px">'
            f'{tally}{shelves}</div></main>')


screen("jewels", "My jewels",
       "One shelf for each word family, plus the bonus stars. A found jewel is in colour with its word under it; a place still waiting is the same shape, dashed.",
       group="After a board", app="08-my-jewels")(jewels_screen)


def jewels_empty(v):
    size = 150 if v.phone else (200 if v.portrait else 190)
    sockets = "".join(jewel(f, 40 if v.phone else 60, empty=True) for f in FOUND)
    hello = f'<div class="hm-cheer">{bubble(tr(v, "Let’s find your first jewel!"), "down")}{pip("idle", size)}</div>'
    card = (f'<section class="panel pad col center" style="gap:{12 if v.phone else 16}px;width:100%">'
            f'<h2 class="t-title">{v.t("Your jewel box is waiting")}</h2>'
            f'<div class="hm-sockets" style="max-width:{480 if v.portrait else 460}px">{sockets}</div>'
            f'<p class="t-body soft">{v.t("Play a board and the words you find will fill this shelf.")}</p></section>')
    play = btn(v.t("Play"), "primary", "l", "play", block=True)
    bar = topbar(v, v.t("My jewels"))
    p = v.pad
    if v.portrait:
        return (STYLE + bar + f'<main class="hm-main" style="padding:0 {p if v.phone else 97}px {10 if v.phone else 32}px;justify-content:space-between">'
                f'<div></div>{hello}{card}<div></div>{play}</main>')
    says = pip_says("idle", tr(v, "Let’s find your first jewel!"), 170)
    wide = card.replace("max-width:460px", "max-width:none").replace('class="hm-sockets" style="', 'class="hm-sockets" style="flex-wrap:nowrap;')
    wide = wide.replace('width="60" height="60"', 'width="54" height="54"')
    return (STYLE + bar + f'<main class="hm-main" style="padding:0 156px 28px;align-items:center;justify-content:space-evenly">'
            f'{says}{wide}{play}</main>')


screen("jewels-empty", "My jewels: nothing yet",
       "A first visit: Pip, a row of empty sockets, one for each family and the bonus star, and a Play button.",
       group="After a board", vps=("tp", "tl", "pp"))(jewels_empty)


# --------------------------------------------------------------------------- earlier boards
PAST = [("SATPINEOM", ["animals", "food", "clothes", "home", "home"]),
        ("DOGUCNSAH", ["animals", "clothes", "bonus"]),
        ("BEDRUNMAP", ["home", "transport", "family", "bonus"]),
        ("CATHOLPEGWIRNUSD", ["animals", "animals", "clothes", "food", "body", "bonus"]),
        ("JAMGELPUB", ["food", "body"]),
        ("VANODIMTO", ["transport", "colors", "bonus", "bonus"])]


def history(v):
    if v.phone:
        cols, side, shown, width = 2, 130, 6, 361
    elif v.portrait:
        cols, side, shown, width = 3, 196, 6, 740
    else:
        cols, side, shown, width = 3, 178 if v.key == "tl" else 150, 6, 720 if v.key == "tl" else 640
    cells = ""
    for letters, gems in PAST[:shown]:
        n = int(len(letters) ** .5)
        row_ = "".join(jewel(f, 18 if v.phone else 22) for f in gems)
        cells += (f'<div class="hm-past">{board(list(letters), side)}'
                  f'<span class="hm-gems" dir="ltr">{row_}</span>'
                  f'<p style="margin-top:-8px">{v.t("%1 × %1, %2 words", n, len(gems))}</p></div>')
    head = (f'<div class="hm-sheethead"><h2 class="t-title">{v.t("Earlier boards")}</h2>'
            f'{round_btn("close", v.t("Close"), 64)}</div>')
    content = f'{head}<div class="hm-boards" style="grid-template-columns:repeat({cols},minmax(0,1fr))">{cells}</div>'
    return STYLE + home_screen(v) + sheet(v, content, width)


screen("history", "Earlier boards",
       "A sheet over Home: each earlier board as a small picture, with the jewels it gave and how many words were found. It is there to look at; nothing in it can be lost.",
       group="After a board", vps=("tp", "tl", "pp"))(history)
