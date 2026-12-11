# SPDX-License-Identifier: GPL-3.0-or-later
"""Play with a real board: the camera, the grown-up's check and the child's board with help."""

from kit import *

# The family's 4x4 board. Every goal word has a path on it:
#   C A I U     bear (animals)  8-4-1-5      corn (food)       14-9-5-6
#   E R N A     rain (nature)   5-1-2-6      train (transport) 10-5-1-2-6
#   B O T E     coat (clothes)  14-9-13-10   bonus: boat       8-9-13-10
#   L A C K
LETTERS = list("CAIUERNABOTELACK")
GOALS = [("bear", "animals"), ("rain", "nature"), ("coat", "clothes"), ("corn", "food"), ("train", "transport")]
PATH_CORN = [14, 9, 5, 6]
DOUBT = {3: "doubt", 9: "doubt"}

EXTRA = """<style>
.sc-steps{display:flex;align-items:center;justify-content:center;gap:10px;list-style:none;margin:0;padding:0;color:var(--on-ground);font:600 calc(18px*var(--s))/1 var(--display)}
.pp .sc-steps{gap:7px;font-size:calc(15px*var(--s))}
.sc-step{display:flex;align-items:center;gap:8px}.pp .sc-step{gap:6px}
.sc-num{display:grid;place-items:center;width:36px;height:36px;border-radius:50%;border:2px solid var(--on-ground);font:700 calc(17px*var(--s))/1 var(--reading)}
.pp .sc-num{width:28px;height:28px;font-size:calc(14px*var(--s))}
.sc-step.now .sc-num{background:var(--primary);color:var(--on-primary);border:3px solid var(--on-ground)}
.sc-step.now b{text-decoration:underline;text-decoration-thickness:4px;text-underline-offset:7px}
.sc-step.done .sc-num{background:var(--paper);color:var(--text);border-color:var(--paper)}
.sc-step b{font-weight:600}
.sc-link{width:34px;height:4px;border-radius:2px;background:var(--on-ground);opacity:.55}.pp .sc-link{width:18px}
.sc-view{position:relative;overflow:hidden;border-radius:32px;border:6px solid var(--tray);box-shadow:0 8px 0 rgba(4,36,46,.45),0 18px 30px rgba(4,36,46,.30);min-height:0;min-width:0}
.pp .sc-view{border-radius:24px;border-width:5px}
.sc-view>svg{position:absolute;inset:0;width:100%;height:100%}
.sc-art{display:flex;align-items:center;justify-content:center;min-height:0;min-width:0}
.sc-art>svg{width:100%;height:100%}
.sc-say{max-width:34em;margin:0 auto;text-align:center;text-wrap:balance}
.sc-panel{display:flex;flex-direction:column;gap:14px;padding:20px}
.pp .sc-panel{gap:8px;padding:12px;border-radius:18px}
.sc-sizehead{display:flex;align-items:center;justify-content:space-between;gap:12px}
.sc-sizes{display:flex;gap:8px;flex-wrap:nowrap}
.sc-sizes .opt{flex:1;min-width:0;padding:4px 6px;white-space:nowrap}
.sc-sizes .opt.on{flex:1.35}
.sc-hint{display:flex;align-items:center;gap:12px;font:400 calc(18px*var(--s))/1.4 var(--reading)}
.pp .sc-hint{gap:10px;font-size:calc(15px*var(--s))}
.sc-ask{flex:none;display:grid;place-items:center;width:36px;height:36px;border-radius:50%;background:var(--selected);color:var(--on-selected)}
.pp .sc-ask{width:28px;height:28px}
.sc-sheethead{display:flex;align-items:center;justify-content:space-between;gap:12px}
.sc-keys{display:grid;gap:8px}
.pp .sc-keys{gap:6px}
.sc-key{position:relative;display:grid;place-items:center;height:60px;border-radius:14px;background:var(--paper);color:var(--text);border:2px solid var(--edge);box-shadow:0 3px 0 var(--edge);font:700 calc(28px*var(--s))/1 var(--reading)}
.pp .sc-key{height:48px;font-size:calc(23px*var(--s));border-radius:12px}
.sc-key.on{background:var(--selected);color:var(--on-selected);border:4px solid var(--text)}
.sc-key.on .icon{position:absolute;top:3px;inset-inline-end:3px;width:15px;height:15px}
.sc-think{display:flex;gap:12px}
.sc-think .sc-key{width:96px;height:72px;font-size:calc(36px*var(--s))}
.pp .sc-think .sc-key{width:80px;height:56px;font-size:calc(28px*var(--s))}
.sc-other{display:flex;gap:10px;align-items:center}
.sc-other .sc-key{width:76px;height:56px;flex:none}
.pp .sc-other .sc-key{width:56px;height:48px}
.sc-field{flex:1;min-width:0;display:flex;align-items:center;justify-content:center;height:56px;border-radius:14px;background:var(--paper);border:2px solid var(--edge);color:var(--text-soft);font:400 calc(17px*var(--s))/1 var(--reading);white-space:nowrap}
.pp .sc-field{height:48px;font-size:calc(15px*var(--s))}
.pp .btn.sc-start{padding:6px 8px;gap:8px;font-size:calc(21px*var(--s))}
.pp .btn.sc-start .icon{width:24px;height:24px}
.sc-bonus{flex-wrap:nowrap;justify-content:flex-start;padding:4px 12px;border-radius:18px;background:var(--paper);overflow:hidden;min-width:0}
.sc-bonus .lbl{color:var(--text-soft);line-height:1.1}
.pp .sc-bonus{padding:2px 8px;border-radius:12px}
.tl .sc-goals .slot{min-height:46px}
.pp .sc-bar .btn.m{font-size:calc(17px*var(--s));padding:4px 12px}
.pp .sc-goals .goalhead{align-items:center}
.pp .sc-goals .level{min-height:28px;font-size:calc(14px*var(--s));padding:2px 10px}
</style>"""


# --------------------------------------------------------------------------- the grown-up's three steps
def stepper(v, step):
    out = []
    for n, name in enumerate(("Place", "Check", "Play"), 1):
        state = "done" if n < step else "now" if n == step else ""
        mark = icon("check", 18) if state == "done" else str(n)
        out.append(f'<li class="sc-step {state}"><span class="sc-num">{mark}</span><b>{v.t(name)}</b></li>')
    link = '<li class="sc-link"></li>'
    return f'<ol class="sc-steps">{link.join(out)}</ol>'


def setup_bar(v, title, step):
    """A wide window carries the steps in the bar; a tall one gives them a line of their own."""
    if v.portrait:
        return topbar(v, title) + f'<div style="flex:none;padding:{8 if v.phone else 6}px 0 {10 if v.phone else 16}px">{stepper(v, step)}</div>'
    return topbar(v, title, right=stepper(v, step))


# --------------------------------------------------------------------------- illustrations
def die(x, y, size, letter, turn=0, face="#FFF9EC", lip="#CDB98F"):
    r = size * .22
    return (f'<g transform="translate({x} {y})">'
            f'<rect x="{-size / 2}" y="{-size / 2 + size * .08}" width="{size}" height="{size}" rx="{r}" fill="{lip}"/>'
            f'<rect x="{-size / 2}" y="{-size / 2}" width="{size}" height="{size}" rx="{r}" fill="{face}"/>'
            f'<text transform="rotate({turn})" y="{size * .21}" text-anchor="middle" font-family="Andika,sans-serif" '
            f'font-weight="700" font-size="{size * .6}" fill="#17324D">{letter}</text></g>')


def live_picture():
    """A stand-in for the camera's picture: a board of dice on a wooden table, as a tablet sees it."""
    planks = "".join(
        f'<rect x="-800" y="{y}" width="1600" height="201" fill="{c}"/>'
        f'<path d="M-800 {y} H800" stroke="#7A4D2A" stroke-width="5"/>'
        f'<path d="M-800 {y + 60} Q-300 {y + 40} 100 {y + 70} T800 {y + 55} M-800 {y + 135} Q-200 {y + 160} 250 {y + 125} T800 {y + 140}" '
        f'fill="none" stroke="#8A5A33" stroke-width="4" opacity=".45"/>'
        for y, c in zip(range(-800, 800, 200), ["#B98254", "#AE7749", "#BD875A", "#B07A4C"] * 2))
    turns = [0, 90, 0, 270, 180, 0, 90, 0, 270, 0, 180, 90, 0, 270, 0, 180]
    dice = "".join(die(-183 + (i % 4) * 122, -183 + (i // 4) * 122, 104, ch, turns[i]) for i, ch in enumerate(LETTERS))
    corner = "M-362 -272 V-362 H-272 M272 -362 H362 V-272 M362 272 V362 H272 M-272 362 H-362 V272"
    return (
        '<svg viewBox="-500 -500 1000 1000" preserveAspectRatio="xMidYMid slice" aria-hidden="true">'
        f'{planks}'
        '<g transform="rotate(-6)">'
        '<rect x="-268" y="-248" width="548" height="548" rx="54" fill="#3A2312" opacity=".35"/>'
        '<rect x="-274" y="-274" width="548" height="548" rx="54" fill="#1F4E9C"/>'
        '<rect x="-254" y="-254" width="508" height="508" rx="40" fill="#163C7C"/>'
        f'{dice}</g>'
        '<path d="M-420 -500 L-180 -500 L-500 -100 L-500 -380Z" fill="#fff" opacity=".08"/>'
        f'<path d="{corner}" fill="none" stroke="#04242E" stroke-width="30" stroke-linecap="round" stroke-linejoin="round" opacity=".55"/>'
        f'<path d="{corner}" fill="none" stroke="#fff" stroke-width="17" stroke-linecap="round" stroke-linejoin="round"/>'
        '</svg>'
    )


def no_camera_art():
    """A board of dice waiting on the water, a camera with a stroke through it, and Pip looking on."""
    letters = "CATBEDSUN"
    dice = "".join(die(104 + (i % 3) * 66, 120 + (i // 3) * 66, 56, letters[i]) for i in range(9))
    friend = pip("thinking", 112, shadow=True)
    friend = friend.replace('class="pip "', 'class="pip " x="392" y="188"', 1)
    return (
        '<svg viewBox="0 0 520 320" preserveAspectRatio="xMidYMid meet" aria-hidden="true">'
        '<ellipse cx="260" cy="290" rx="240" ry="22" fill="#04242E" opacity=".25"/>'
        '<g transform="rotate(-7 170 186)">'
        '<rect x="56" y="82" width="228" height="228" rx="30" fill="#04242E" opacity=".45"/>'
        '<rect x="56" y="72" width="228" height="228" rx="30" fill="#08414F"/>'
        f'{dice}</g>'
        '<g transform="translate(268 20) rotate(6 92 76)">'
        '<rect x="0" y="36" width="184" height="124" rx="28" fill="#04242E" opacity=".3"/>'
        '<path d="M50 28 L64 6 Q68 0 76 0 H108 Q116 0 120 6 L134 28Z" fill="#DDF6F3" stroke="#17324D" stroke-width="7" stroke-linejoin="round"/>'
        '<rect x="0" y="24" width="184" height="124" rx="28" fill="#DDF6F3" stroke="#17324D" stroke-width="7"/>'
        '<circle cx="92" cy="86" r="40" fill="#5E8C94" stroke="#17324D" stroke-width="7"/>'
        '<circle cx="92" cy="86" r="18" fill="#17324D"/><circle cx="101" cy="77" r="7" fill="#fff"/>'
        '<circle cx="156" cy="52" r="8" fill="#17324D"/>'
        '<path d="M8 160 L176 12" stroke="#DDF6F3" stroke-width="30" stroke-linecap="round"/>'
        '<path d="M8 160 L176 12" stroke="#B92D62" stroke-width="15" stroke-linecap="round"/>'
        '</g>'
        f'{friend}</svg>'
    )


# --------------------------------------------------------------------------- no camera
def no_camera(v):
    msg = v.t("No camera was found. If this device has one, it may be covered or in use by another app. You can type in your board.")
    again = btn(v.t("Try camera again"), "secondary", "m", "retry", block=True)
    typed = btn(v.t("Type in your board"), "primary", "l", "keyboard", block=True)
    bar = setup_bar(v, v.t("Set up a board"), 1)
    head = f'<h2 class="t-title" style="text-align:center">{v.t("No camera")}</h2>'
    if v.portrait:
        art_h = 270 if v.phone else 460
        return (bar + f'<main class="col" style="flex:1;padding:0 {v.pad}px {8 if v.phone else 16}px;gap:{12 if v.phone else 20}px">'
                f'<div class="col" style="flex:1;justify-content:center;gap:{14 if v.phone else 28}px">'
                f'<div class="sc-art" style="height:{art_h}px">{no_camera_art()}</div>'
                f'{head}<p class="t-body sc-say">{msg}</p></div>'
                f'<div class="col" style="gap:{16 if v.phone else 20}px;width:100%;max-width:560px;margin:0 auto">{typed}{again}</div></main>')
    h = v.inner_h - 24
    return (bar + f'<main style="display:flex;gap:{v.pad}px;padding:0 {v.pad}px;align-items:center;height:{h}px">'
            f'<div class="sc-art" style="flex:1.25;height:{min(h, 500)}px">{no_camera_art()}</div>'
            f'<section class="panel col" style="flex:1;gap:22px;padding:36px 32px">{head}'
            f'<p class="t-body sc-say">{msg}</p><div class="col" style="gap:20px;margin-top:8px">{typed}{again}</div></section></main>')


# --------------------------------------------------------------------------- live camera
def camera(v):
    bar = setup_bar(v, v.t("Set up a board"), 1)
    head = f'<h2 class="t-heading" style="text-align:center">{v.t("Put the board in the frame")}</h2>'
    capture = btn(v.t("Capture"), "primary", "l", "camera", block=True)
    typed = btn(v.t("Type in your board"), "secondary", "m", "keyboard", block=True)
    view = lambda style: f'<div class="sc-view" style="{style}" dir="ltr">{live_picture()}</div>'
    if v.portrait:
        return (bar + f'<main class="col" style="flex:1;padding:0 {v.pad}px {8 if v.phone else 16}px;gap:{12 if v.phone else 18}px">'
                f'{head}{view("flex:1")}'
                f'<div class="col" style="gap:{14 if v.phone else 20}px;width:100%;max-width:560px;margin:0 auto">{capture}{typed}</div></main>')
    h = v.inner_h - (20 if v.tablet else 24)
    return (bar + f'<main style="flex:1;display:flex;gap:{v.pad}px;padding:0 {v.pad}px;align-items:flex-start">'
            f'{view(f"flex:1;height:{h}px")}'
            f'<div class="col" style="width:{340 if v.tablet else 360}px;height:{h}px;justify-content:center;gap:24px">'
            f'{head}{capture}{typed}</div></main>')


# --------------------------------------------------------------------------- check the board
def check_panel(v):
    """The size, the quarter turn and what a ring means. In a narrow side column Turn takes its own line."""
    beside = v.portrait
    turn = btn(v.t("Turn the board"), "secondary", "s", "turn", block=not beside)
    opts = []
    for n in (3, 4, 5, 6):
        label = v.t("%1 x %1", n)
        on = n == 4
        opts.append(f'<span class="opt s{" on" if on else ""}">{icon("check", 18) if on else ""}<span dir="ltr">{label}</span></span>')
    hint = (f'<p class="sc-hint"><span class="sc-ask">{icon("question", 20 if v.phone else 24)}</span>'
            f'<span>{v.t("A ringed tile may be wrong. Tap it to change the letter.")}</span></p>')
    return (f'<section class="panel sc-panel"><div class="sc-sizehead"><h2 class="t-heading">{v.t("Board size")}</h2>{turn if beside else ""}</div>'
            f'<div class="sc-sizes">{"".join(opts)}</div>{"" if beside else turn}{hint}</section>')


def check(v):
    bar = setup_bar(v, v.t("Is this your board?"), 2)
    again = btn(v.t("Scan again"), "secondary", "m", "retry")
    start = btn(v.t("Start playing"), "primary", "l", "check", cls="sc-start", block=True)
    if v.portrait:
        side = 340 if v.phone else 580
        return (bar + f'<main class="col" style="flex:1;padding:0 {v.pad}px {6 if v.phone else 16}px;gap:{10 if v.phone else 20}px;justify-content:space-between">'
                f'<div class="line" style="justify-content:center">{board(LETTERS, side, DOUBT)}</div>'
                f'{check_panel(v)}'
                f'<div class="line" style="gap:{10 if v.phone else 16}px">{again}<span style="flex:1;display:flex">{start}</span></div></main>')
    side = v.inner_h - (20 if v.tablet else 24)
    return (bar + f'<main style="flex:1;display:flex;gap:{v.pad}px;padding:0 {v.pad}px;align-items:flex-start">'
            f'{board(LETTERS, side, DOUBT)}'
            f'<div class="col" style="flex:1;height:{side}px;justify-content:center;gap:28px">{check_panel(v)}'
            f'<div class="col" style="gap:18px">{start}{btn(v.t("Scan again"), "secondary", "m", "retry", block=True)}</div></div></main>')


# --------------------------------------------------------------------------- the letter picker
def picker(v):
    def key(ch, on=False):
        return f'<span class="sc-key{" on" if on else ""}" dir="ltr">{ch}{icon("check", 15) if on else ""}</span>'

    cols = 6 if v.phone else 9 if not v.portrait else 7
    width = 520 if v.phone else 760 if not v.portrait else 640
    keys = "".join(key(c, c == "O") for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    head = (f'<div class="sc-sheethead"><h2 class="t-title">{v.t("Which letter is it?")}</h2>'
            f'{round_btn("close", v.t("Close"), 48)}</div>')
    thoughts = v.t("The reader's other thoughts")
    think = (f'<div class="col" style="gap:8px"><h3 class="t-label">{thoughts}</h3>'
             f'<div class="sc-think">{key("D")}{key("Q")}</div></div>')
    other = (f'<div class="sc-other">{key(v.t("Qu"))}<span class="sc-field">{v.t("Other letters")}</span>'
             f'{btn(v.t("Use these"), "disabled", "s")}</div>')
    content = f'{head}{think}<div class="sc-keys" style="grid-template-columns:repeat({cols},minmax(0,1fr))">{keys}</div>{other}'
    return check(v) + sheet(v, content, width)


# --------------------------------------------------------------------------- the child's board, with help
def goal_grid(v, found, bonus, columns):
    got = len([w for w, _ in GOALS if w in found])
    cells = "".join(slot(v, w if w in found else None, len(w), fam) for w, fam in GOALS)
    chips = "".join(f'<span class="chip word" dir="ltr">{w}</span>' for w in bonus) or f'<span class="lbl">{v.t("Bonus words")}</span>'
    cells += (f'<div class="bonus sc-bonus" aria-label="{v.t("Bonus words")}">{jewel("bonus", 26 if v.phone else 34)}{chips}</div>')
    level = level_chip(v, "Explorer") if v.phone else ""
    return (f'<section class="goals panel sc-goals"><div class="goalhead"><h2>{v.t("Words to find")}</h2>{level}'
            f'<span class="count">{v.t("%1 of %2", got, len(GOALS))}</span></div>'
            f'<div class="slots" style="grid-template-columns:repeat({columns},minmax(0,1fr))">{cells}</div></section>')


def actions(v, tracing, stacked=False):
    help_btn = btn(v.t("Help me"), "secondary", "m", "help", block=stacked)
    clear = btn(v.t("Clear"), "secondary" if tracing else "disabled", "m")
    done = btn(v.t("Done"), "primary" if tracing else "disabled", "l", "check", block=True)
    if stacked:
        return (f'<div class="col" style="gap:14px">{help_btn}'
                f'<div class="line" style="gap:12px">{clear}<span style="flex:1;display:flex">{done}</span></div></div>')
    return (f'<div class="line" style="gap:{8 if v.phone else 16}px">{help_btn}{clear}'
            f'<span style="flex:1;display:flex">{done}</span></div>')


def assist_bar(v):
    earlier = btn(v.t("Earlier boards"), "quiet", "m", None if v.phone else "boards")
    new = btn(v.t("New board"), "quiet", "m", None if v.phone else "camera")
    level = "" if v.phone else level_chip(v, "Explorer")
    return f'<div class="sc-bar">{topbar(v, left=level, right=earlier + new)}</div>'


def assist(v, pip_state, says, found=("bear", "rain"), bonus=("boat",), path=(), look=(-4, 3)):
    tracing = bool(path)
    the_board = lambda side: board(LETTERS, side, path=path)
    if v.portrait:
        side = 340 if v.phone else 548
        return (assist_bar(v)
                + f'<main class="col" style="flex:1;padding:0 {v.pad}px;gap:{8 if v.phone else 14}px;justify-content:space-between">'
                + pip_says(pip_state, says, 68 if v.phone else 104, look=look)
                + goal_grid(v, found, bonus, 2 if v.phone else 3)
                + f'<div class="line" style="justify-content:center">{the_board(side)}</div>'
                + f'<div style="padding-bottom:{2 if v.phone else 8}px">{actions(v, tracing)}</div></main>')
    side = v.inner_h - (20 if v.tablet else 24)
    if v.key == "tl":
        panel = goals(v, [(w if w in found else None, len(w), fam) for w, fam in GOALS], 1, bonus=list(bonus),
                      style="gap:8px").replace('class="goals panel"', 'class="goals panel sc-goals"', 1)
        pip_size = 88
    else:
        panel = goal_grid(v, found, bonus, 2)
        pip_size = 104
    column = pip_says(pip_state, says, pip_size, look=look) + panel + actions(v, tracing, stacked=True)
    return (assist_bar(v)
            + f'<main style="flex:1;display:flex;gap:{v.pad}px;padding:0 {v.pad}px;align-items:flex-start">'
            + the_board(side)
            + f'<div class="col" style="flex:1;height:{side}px;justify-content:space-between;gap:10px">{column}</div></main>')


# --------------------------------------------------------------------------- the screens
screen("scan-no-camera", "Real board: no camera",
       "The camera's absence is said once, with a picture and no blame. Typing the board in is the way on, so it takes the mango button.",
       group="Real board", app="14-scan-no-camera")(lambda v: EXTRA + no_camera(v))

screen("scan-camera", "Real board: place it",
       "The live picture of the family's dice with four corner guides over it, step one of three. Capture is the one big action and never leaves the window.",
       group="Real board", app="15-scan-camera-live")(lambda v: EXTRA + camera(v))

screen("scan-check", "Real board: check it",
       "The board as it was read, upright. A tile the reader doubts has a dashed ring and a question mark; the grown-up can change the size, turn it, scan again or start.",
       group="Real board", app="16-scan-check-doubtful")(lambda v: EXTRA + check(v))

screen("scan-letter-picker", "Real board: which letter is it?",
       "Correcting one tile: the reader's other thoughts come first, then A to Z with the present letter marked, Qu and a box for other letters.",
       group="Real board", vps=("tp", "tl", "pp"), app="18-sheet")(lambda v: EXTRA + picker(v))

screen("assist", "Real board: finding words",
       "The confirmed board for the child. The goal slots hold family words that this board really contains, at the level the parent set; any other real word is a bonus.",
       group="Real board", app="22-assist-board")(
    lambda v: EXTRA + assist(v, "happy", "Your board hides 5 words!"))

screen("assist-tracing", "Real board: a word in progress",
       "The same path, ribbon and order marks as on the game's own boards, so the child learns one way to make a word.",
       group="Real board", vps=("tp", "tl", "pp"), app="23-assist-word-in-progress")(
    lambda v: EXTRA + assist(v, "look", '<span dir="ltr" style="letter-spacing:.14em">corn</span>', path=PATH_CORN,
                             look=(-5, 2) if not v.portrait else (1, 5)))
