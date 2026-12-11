# SPDX-License-Identifier: GPL-3.0-or-later
"""The playing screen: the goal-word board in every state."""

from kit import *

# A Starter board. Every goal word has a path on it:
#   S A T      ant (animals)  1-5-2     pie (food)   3-4-6
#   P I N      pin (clothes)  3-4-5     tap (home)   2-1-3
#   E O M      mop (home)     8-7-3
LETTERS = list("SATPINEOM")
GOALS = [("ant", "animals"), ("pie", "food"), ("pin", "clothes"), ("tap", "home"), ("mop", "home")]
PATH_MOP = [8, 7, 3]


def goal_items(found, fresh=None):
    return [(w if w in found else None, len(w), fam, w == fresh) for w, fam in GOALS]


def goal_grid(v, found, bonus, fresh=None, columns=2):
    """Five slots and, in the sixth cell, the bonus words: the grid stays two or three rows high."""
    got = len([w for w, _ in GOALS if w in found])
    cells = "".join(slot(v, it[0], it[1], it[2], it[3]) for it in goal_items(found, fresh))
    chips = "".join(f'<span class="chip word" dir="ltr">{w}</span>' for w in bonus)
    if not bonus:
        chips = f'<span class="lbl">{v.t("Bonus words")}</span>'
    elif v.phone:
        chips = chips if len(bonus) < 3 else f'<span class="chip word">+{len(bonus)}</span>'
    cells += (f'<div class="bonus bonuscell" aria-label="{v.t("Bonus words")}">{jewel("bonus", 26 if v.phone else 34)}{chips}</div>')
    return (f'<section class="goals panel"><div class="goalhead"><h2>{v.t("Words to find")}</h2>'
            f'<span class="count">{v.t("%1 of %2", got, len(GOALS))}</span></div>'
            f'<div class="slots" style="grid-template-columns:repeat({columns},minmax(0,1fr))">{cells}</div></section>')


def actions(v, tracing, stacked=False, helping=False):
    help_btn = btn(v.t("Help me"), "secondary pressed" if helping else "secondary", "m", "help")
    clear = btn(v.t("Clear"), "secondary" if tracing else "disabled", "m")
    done = btn(v.t("Done"), "primary" if tracing else "disabled", "l", "check")
    if stacked:
        return (f'<div class="col" style="gap:14px">{help_btn.replace("btn ", "btn block ", 1)}'
                f'<div class="line" style="gap:12px">{clear}<span style="flex:1;display:flex">{done.replace("btn ", "btn block ", 1)}</span></div></div>')
    return (f'<div class="line" style="gap:{8 if v.phone else 16}px;align-items:center">{help_btn}{clear}'
            f'<span style="flex:1;display:flex">{done.replace("btn ", "btn block ", 1)}</span></div>')


def playing_bar(v, level="Starter"):
    finish = btn(v.t("Finish"), "quiet", "m")
    return topbar(v, left=level_chip(v, level), right=finish + grownups(v))


def playing(v, pip_state="idle", says="", found=(), bonus=(), states=None, path=(), fresh=None,
            tracing=False, helping=False, ribbon=None, look=(-4, 3)):
    p = v.pad

    def the_board(side):
        return board(LETTERS, side, states, path, ribbon=ribbon)

    if v.portrait:
        pip_size = 72 if v.phone else 104
        side = 361 if v.phone else 560
        return (playing_bar(v)
                + f'<main class="col" style="flex:1;padding:0 {p}px;gap:{8 if v.phone else 14}px;justify-content:space-between">'
                + pip_says(pip_state, says, pip_size, look=look)
                + goal_grid(v, found, bonus, fresh, columns=2 if v.phone else 3)
                + f'<div class="line" style="justify-content:center">{the_board(side)}</div>'
                + f'<div style="padding-bottom:{2 if v.phone else 8}px">{actions(v, tracing, helping=helping)}</div></main>')
    side = v.inner_h - (20 if v.tablet else 24)
    if v.key == "tl":
        got = sum(1 for w, _ in GOALS if w in found)
        column = (pip_says(pip_state, says, 92, look=look)
                  + goals(v, goal_items(found, fresh), 1, bonus=list(bonus), style="gap:8px")
                  + actions(v, tracing, stacked=True, helping=helping))
    else:
        column = (pip_says(pip_state, says, 104, look=look) + goal_grid(v, found, bonus, fresh)
                  + actions(v, tracing, stacked=True, helping=helping))
    return (playing_bar(v)
            + f'<main style="flex:1;display:flex;gap:{p}px;padding:0 {p}px;align-items:flex-start">'
            + the_board(side)
            + f'<div class="col" style="flex:1;height:{side}px;justify-content:space-between;gap:10px">{column}</div></main>')


EXTRA = """<style>
.bonuscell{flex-wrap:nowrap;justify-content:flex-start;padding:4px 12px;border-radius:18px;background:var(--paper);overflow:hidden;min-width:0}
.bonuscell .lbl{color:var(--text-soft);line-height:1.1}
.pp .bonuscell{padding:2px 8px;border-radius:12px}
.tl .slot{min-height:46px}
.tl .bubble,.desk .bubble{font-size:calc(22px*var(--s));padding:12px 16px}
.tl .bubble{font-size:calc(20px*var(--s));padding:12px 14px;text-wrap:balance}
.tl .pipsays{gap:10px}
</style>"""


def play(**kw):
    return lambda v: EXTRA + playing(v, **kw)


screen("play-empty", "Playing: a new board", "Five empty slots, each with one dot a letter and the socket of its jewel. Pip asks for the words.",
       group="Playing", vps=("tp", "tl", "pp", "desk"), app="04-solo-playing-empty")(
    lambda v: EXTRA + playing(v, "idle", v.t("Can you find my %1 words?", 5)))

screen("play-tracing", "Playing: a word in progress",
       "Tiles in the path turn mango, lift and carry their order. The ribbon runs under the tiles, so no letter is ever covered. Pip watches the finger and shows the word.",
       group="Playing", vps=("tp", "tl", "pp"), app="06-solo-playing-word-in-progress")(
    lambda v: EXTRA + playing(v, "look", f'<span dir="ltr" style="letter-spacing:.14em">mop</span>', found=("ant", "pie"),
                              path=PATH_MOP, tracing=True, look=(-5, 2) if not v.portrait else (1, 5)))

screen("play-found", "Playing: a word found",
       "The tiles turn mint with a check, the slot fills with the word and its jewel, Pip cheers.",
       group="Playing", app="05-solo-playing-two-found")(
    lambda v: EXTRA + playing(v, "cheer", v.t("You found it!"), found=("ant", "pie", "mop"), fresh="mop", bonus=("tin",),
                              states={8: "found", 7: "found", 3: "found"}))

screen("play-hint", "Playing: help",
       "A category clue in Pip's words, a solid ring and a play mark on the start tile, a dashed ring and a 2 on the next one when the parent allows two letters.",
       group="Playing", vps=("tp", "tl", "pp"))(
    lambda v: EXTRA + playing(v, "thinking", "It cleans the floor.", found=("ant", "pie"), states={8: "start", 7: "second"}, helping=True))

screen("play-not-a-word", "Playing: not a word",
       "The tiles tilt, take a dashed ring and a cross mark, then settle. Pip stays cheerful. Nothing red, no buzzer.",
       group="Playing", vps=("tp", "pp"))(
    lambda v: EXTRA + playing(v, "thinking", "Hmm, not that one.", found=("ant", "pie"), states={6: "wrong", 7: "wrong", 4: "wrong"}))

screen("play-bonus", "Playing: a bonus word",
       "A real word that is not a goal: it earns a star in the bonus cell. Never an error.",
       group="Playing", vps=("tp", "pp"))(
    lambda v: EXTRA + playing(v, "happy", "Tin! A bonus word!", found=("ant", "pie"), bonus=("sit", "tin"),
                              states={2: "found", 4: "found", 5: "found"}))

screen("play-night", "Playing: night", "The night scheme: the water darkens, the tiles stay the same toy.",
       group="Playing", vps=("tp", "tl", "pp"), app="25-solo-playing-dark", theme="night")(
    lambda v: EXTRA + playing(v, "idle", v.t("Can you find my %1 words?", 5), found=("ant", "pie"), bonus=("tin",)))

screen("play-hebrew", "Playing: Hebrew, right to left",
       "The chrome mirrors: way back on the right, the panel on the left, Pip's bubble points the other way. The board and the English words never mirror.",
       group="Playing", vps=("tp", "tl", "pp"), lang="he")(
    lambda v: EXTRA + playing(v, "look", f'<span dir="ltr" style="letter-spacing:.14em">mop</span>', found=("ant", "pie"),
                              path=PATH_MOP, tracing=True, bonus=("tin",)))


# The Open level: today's full-dictionary board, with no goal words.
def open_level(v):
    words = ["paint", "saint", "spin", "tap", "pie", "ant", "mop"]
    rows = "".join(f'<div class="slot full">{jewel("bonus", 26 if v.phone else 32)}<span class="word" dir="ltr">{w}</span></div>' for w in words)

    def panel(cols, limit):
        shown = "".join(rows.split('<div class="slot full">')[i] and '<div class="slot full">' + rows.split('<div class="slot full">')[i] for i in range(1, limit + 1))
        return (f'<section class="goals panel"><div class="goalhead"><h2>{v.t("Words I found")}</h2><span class="count">{len(words)}</span></div>'
                f'<div class="slots" style="grid-template-columns:repeat({cols},minmax(0,1fr))">{shown}</div></section>')

    letters = list("SATPINEOM")
    says = pip_says("happy", "How many can you find?", 72 if v.phone else 104)
    bar = playing_bar(v, "Open")
    if v.portrait:
        side = 361 if v.phone else 560
        return (bar + f'<main class="col" style="flex:1;padding:0 {v.pad}px;gap:{8 if v.phone else 14}px;justify-content:space-between">'
                f'{says}{panel(3, 6)}<div class="line" style="justify-content:center">{board(letters, side)}</div>'
                f'<div style="padding-bottom:6px">{actions(v, False)}</div></main>')
    side = v.inner_h - (20 if v.tablet else 24)
    return (bar + f'<main style="flex:1;display:flex;gap:{v.pad}px;padding:0 {v.pad}px">{board(letters, side)}'
            f'<div class="col" style="flex:1;height:{side}px;justify-content:space-between">{says}{panel(2, 6)}{actions(v, False, stacked=True)}</div></main>')


screen("play-open", "Playing: the Open level",
       "No goal slots: the words found fill a list, newest first. The three pebbles of the level chip are all lit.",
       group="Playing", vps=("tp", "tl", "pp"))(lambda v: EXTRA + open_level(v))
