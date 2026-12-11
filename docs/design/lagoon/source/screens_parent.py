# SPDX-License-Identifier: GPL-3.0-or-later
"""The parent area: the gate, the dashboard, the settings, About, the licences and a reset.

The grown-ups' side is Lagoon turned down: the same water, panels and buttons, denser rows, 48 px
controls, no Pip. Sentences are ParentWording.qml's wherever the application already has them."""

import re

from kit import *

# Strings Lagoon adds to the parent area. German is mechanical and unreviewed, like kit.NEW_STRINGS.
DE = {
    "Level": "Stufe",
    "Which words the game asks your child to find.": "Welche Wörter das Spiel Ihr Kind suchen lässt.",
    "Words of 3 letters, each with a slot to fill.": "Wörter mit 3 Buchstaben, jedes mit eigenem Feld.",
    "Words of 4 and 5 letters, each with a slot to fill.": "Wörter mit 4 und 5 Buchstaben, jedes mit eigenem Feld.",
    "Any word in the dictionary. No slots to fill.": "Jedes Wort aus dem Wörterbuch. Keine Felder zum Füllen.",
    "Starter": "Anfänger",
    "Explorer": "Entdecker",
    "Open": "Frei",
}


def tr(v, s, *args):
    if v.lang == "de" and s in DE:
        out = DE[s]
        for i, a in enumerate(args, 1):
            out = out.replace(f"%{i}", str(a))
        return out
    return v.t(s, *args)


STYLE = """<style>
.pa-main{flex:1;min-height:0;position:relative;display:flex;flex-direction:column}
.pa-cut{overflow:hidden;-webkit-mask-image:linear-gradient(180deg,#000 calc(100% - 44px),transparent);mask-image:linear-gradient(180deg,#000 calc(100% - 44px),transparent)}
.pa-cuttop{overflow:hidden;-webkit-mask-image:linear-gradient(0deg,#000 calc(100% - 44px),transparent);mask-image:linear-gradient(0deg,#000 calc(100% - 44px),transparent)}
.pa-thumb{position:absolute;inset-inline-end:6px;width:6px;border-radius:3px;background:var(--on-ground);opacity:.55}
.pa-tabrow{flex:none;padding:0 24px 14px;display:flex;justify-content:center}
.pp .pa-tabrow{padding:2px 16px 12px}
.pp .pa-tabrow .tabs{width:100%;flex-wrap:nowrap;gap:6px;justify-content:space-between}
.pp .pa-tabrow .tab{padding:0 9px;font-size:15px;flex:1 1 auto;justify-content:center}
.pa-stack{display:flex;flex-direction:column;gap:20px;min-width:0}
.pp .pa-stack{gap:14px}
.pa-h{font:600 calc(24px*var(--s))/1.2 var(--display);color:var(--on-ground)}
.pp .pa-h{font-size:calc(20px*var(--s))}
.pa-sub{color:var(--on-ground);font:400 calc(18px*var(--s))/1.4 var(--reading)}
.pp .pa-sub{font-size:calc(16px*var(--s))}
.pa-card{padding:18px 22px;display:flex;flex-direction:column;gap:10px}
.pp .pa-card{padding:14px 16px;gap:8px;border-radius:18px}
.pa-card h2{font:600 calc(23px*var(--s))/1.2 var(--display)}
.pp .pa-card h2{font-size:calc(19px*var(--s))}
.pa-card p{font:400 calc(18px*var(--s))/1.45 var(--reading)}
.pp .pa-card p{font-size:calc(16px*var(--s))}
.pa-card p.caption{font-size:calc(15px*var(--s));color:var(--text-soft)}
.pa-group{padding:6px 22px;display:flex;flex-direction:column}
.pp .pa-group{padding:4px 14px;border-radius:18px}
.pa-group .row{padding:12px 0}
.pp .pa-group .rowtext h3{font-size:calc(17px*var(--s))}
.pp .pa-group .opt{font-size:calc(16px*var(--s));padding:4px 12px}
.pp .pa-group .seg{gap:6px}

/* the gate */
.pa-gate{display:flex;align-items:center;justify-content:center;gap:48px;padding:40px 48px;text-align:center;flex-direction:column}
.pa-gate.wide{flex-direction:row;gap:56px;text-align:start}
.pp .pa-gate{gap:22px;padding:26px 20px}
.pa-words{display:flex;flex-direction:column;gap:12px;max-width:440px}
.pa-words .lead{font:700 calc(24px*var(--s))/1.35 var(--reading)}
.pp .pa-words .lead{font-size:calc(20px*var(--s))}
.pa-keys{display:flex;align-items:center;gap:12px;font:400 calc(15px*var(--s))/1.4 var(--reading);color:var(--text-soft);text-align:start;border-top:2px solid color-mix(in srgb,var(--edge) 30%,transparent);padding-top:14px}
.pa-gate:not(.wide) .pa-keys{justify-content:center}
.pa-hold{position:relative;flex:none;display:grid;place-items:center}
.pa-hold svg.ring{position:absolute;inset:0;transform:rotate(-90deg)}
.pa-disc{position:relative;border-radius:50%;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:8px;text-align:center;padding:18px;
  background:var(--primary);color:var(--on-primary);box-shadow:0 8px 0 var(--primary-shade),0 14px 22px rgba(4,36,46,.28);font:600 calc(28px*var(--s))/1.15 var(--display)}
.pp .pa-disc{font-size:calc(23px*var(--s))}
.pa-disc.sunk{transform:translateY(6px) scale(.97);box-shadow:0 2px 0 var(--primary-shade)}
.pa-holdnote{font:700 calc(18px*var(--s))/1.3 var(--reading);text-align:center}

/* dashboard */
.pa-feature{border:4px solid var(--primary)}
.pa-actions{display:flex;flex-wrap:wrap;gap:12px;padding-top:4px;padding-bottom:5px}
.pa-actions .btn{min-height:52px}
.pp .pa-actions{gap:8px}.pp .pa-actions .btn{padding:6px 14px;font-size:calc(17px*var(--s))}.pp .pa-actions .pa-go{flex:1}
.pa-fams{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}
.pa-fam{display:flex;align-items:center;gap:12px;background:var(--paper);border-radius:16px;padding:8px 12px;min-height:60px;min-width:0}
.pp .pa-fam{gap:8px;padding:6px 8px;min-height:56px;border-radius:12px}
.pa-fam .who{display:flex;flex-direction:column;min-width:0;flex:1}
.pa-fam .top{display:flex;justify-content:space-between;align-items:baseline;gap:8px}
.pa-fam b{font:600 calc(17px*var(--s))/1.25 var(--display)}
.pp .pa-fam b{font-size:calc(15px*var(--s))}
.pa-fam .n{font:700 calc(18px*var(--s))/1 var(--reading)}
.pa-fam .ex{font:400 calc(15px*var(--s))/1.35 var(--reading);color:var(--text-soft);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.pa-fam.none{background:transparent;border:2px dashed color-mix(in srgb,var(--edge) 55%,transparent)}
.pa-levelrow{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap}
.pa-card .level{background:var(--tray);color:#fff}
.pa-levelrow .level .pebbles i{border-color:#fff}.pa-levelrow .level .pebbles i.on{border-color:var(--primary)}
.pa-sound{display:flex;gap:16px;align-items:center;background:var(--paper);border-radius:16px;padding:8px 16px}
.pa-sound .g{font:700 calc(30px*var(--s))/1 var(--reading);min-width:48px;text-align:center}
.pa-foot{color:var(--on-ground);font:400 calc(15px*var(--s))/1.4 var(--reading)}

/* settings */
.pa-levels{display:grid;gap:10px;grid-template-columns:repeat(3,minmax(0,1fr))}
.pa-levels.list{grid-template-columns:minmax(0,1fr);gap:8px}
.pa-lv{display:flex;flex-direction:column;gap:6px;padding:12px;border-radius:18px;background:var(--paper);border:2px solid var(--edge);min-height:64px;min-width:0}
.pa-lv.on{border:4px solid var(--text);padding:10px;background:color-mix(in srgb,var(--selected) 12%,var(--paper))}
.pp .pa-lv{gap:2px;padding:9px 12px}.pp .pa-lv.on{padding:7px 10px}
.pa-lv .head{display:flex;align-items:center;gap:8px;font:600 calc(20px*var(--s))/1.15 var(--display)}
.pa-lv .mark{margin-inline-start:auto;width:28px;height:28px;border-radius:50%;border:2px solid var(--edge);display:grid;place-items:center;flex:none}
.pa-lv.on .mark{background:var(--selected);color:var(--on-selected);border-color:var(--selected)}
.pa-lv p{font:400 calc(15px*var(--s))/1.35 var(--reading);color:var(--text-soft);hyphens:auto}
.pa-lv .pebbles i{border-color:var(--text)}
.pa-lv .pebbles i.on{background:var(--primary);border-color:var(--text)}
.pa-toggles{display:flex;flex-wrap:wrap;gap:8px}
.pa-notes{font:400 calc(15px*var(--s))/1.45 var(--reading);margin-top:2px}
.pa-resets{padding:16px 22px;display:flex;flex-wrap:wrap;gap:12px}
.pp .pa-resets{padding:14px;flex-direction:column;border-radius:18px}

/* about, licences */
.pa-mono{font:400 calc(14px*var(--s))/1.6 'Courier New',monospace;direction:ltr;text-align:left;overflow-wrap:anywhere}
.pa-box{position:relative;flex:1;min-height:0;background:var(--paper);color:var(--text);border-radius:18px;border:2px solid var(--edge);overflow:hidden}
.pa-box pre{margin:0;padding:16px 28px 16px 20px;white-space:pre-wrap;overflow-wrap:anywhere}
.pp .pa-box pre{padding:12px 20px 12px 12px;font-size:calc(14px*var(--s))}
.pa-box .bar{position:absolute;top:10px;bottom:10px;right:8px;width:8px;border-radius:4px;background:color-mix(in srgb,var(--edge) 20%,transparent)}
.pa-box .bar i{display:block;height:18%;border-radius:4px;background:var(--edge)}
.pa-box .fade{position:absolute;left:0;right:24px;bottom:0;height:40px;background:linear-gradient(transparent,var(--paper))}

.pa-sheetbtns{display:flex;gap:12px;justify-content:flex-end;padding-bottom:4px}
.pp .pa-sheetbtns>.btn{flex:1}
</style>"""


# --------------------------------------------------------------------------- shared frame
def wide(v):
    return not v.portrait


def bar(v, selected=None):
    """The parent area's bar: back, "Parent area" and, past the gate, the four pages. The tabs share the
    bar when the window is wide and take a row of their own when it is upright."""
    title = v.t("Parent area")
    if selected is None:
        return topbar(v, title)
    items = [v.t("Dashboard"), v.t("Settings"), v.t("About"), v.t("Licences")]
    nav = tabs(v, items, items[selected])
    if wide(v):
        return topbar(v, title, right=nav)
    return topbar(v, title) + f'<div class="pa-tabrow">{nav}</div>'


def scroller(v, content, width, scroll=None, top=4, foot=False):
    """A page that scrolls: the content, cut off softly at the foot, and the scroll thumb.
    scroll is (top share, length share) or None for a page that fits. With foot, the page is scrolled
    to its end: the content sits on the bottom edge and is cut off softly at the top."""
    cls = (" pa-cuttop" if foot else " pa-cut") if scroll else ""
    flow = "justify-content:flex-end;padding-bottom:12px" if foot else f"padding-top:{top}px"
    thumb = ""
    if scroll:
        thumb = f'<span class="pa-thumb" style="top:{scroll[0] * 100:.0f}%;height:{scroll[1] * 100:.0f}%"></span>'
    inner = min(width, v.w - 2 * v.pad)
    return (f'<main class="pa-main"><div class="pa-main{cls}" style="align-items:center;{flow}">'
            f'<div class="pa-stack" style="width:{inner}px;flex:none">{content}</div></div>{thumb}</main>')


def columns(a, b, gap=24, ratio="1fr 1fr"):
    return (f'<div style="display:grid;grid-template-columns:{ratio};gap:{gap}px;align-items:start">'
            f'<div class="pa-stack">{a}</div><div class="pa-stack">{b}</div></div>')


# --------------------------------------------------------------------------- the gate
def ring(size, share):
    stroke = 16 if size > 220 else 14
    r = (size - stroke - 6) / 2
    c = 2 * 3.14159265 * r
    arc = ""
    if share:
        arc = (f'<circle cx="{size / 2}" cy="{size / 2}" r="{r}" fill="none" stroke="var(--selected)" stroke-width="{stroke}" '
               f'stroke-linecap="round" stroke-dasharray="{c * share:.1f} {c:.1f}"/>')
    return (f'<svg class="ring" width="{size}" height="{size}" viewBox="0 0 {size} {size}" aria-hidden="true">'
            f'<circle cx="{size / 2}" cy="{size / 2}" r="{r}" fill="var(--paper)" stroke="var(--edge)" stroke-width="{stroke + 4}"/>'
            f'<circle cx="{size / 2}" cy="{size / 2}" r="{r}" fill="none" stroke="var(--disabled-fill)" stroke-width="{stroke}"/>{arc}</svg>')


def gate(v, share):
    size = 236 if v.phone else 300
    disc = size - (62 if v.phone else 74)
    holding = share > 0
    note = v.t("Keep holding until the ring is full") if holding else ""
    hold = (f'<div class="col center" style="gap:16px;flex:none;width:{size + 8}px">'
            f'<div class="pa-hold" style="width:{size}px;height:{size}px">{ring(size, share)}'
            f'<div class="pa-disc{" sunk" if holding else ""}" style="width:{disc}px;height:{disc}px">'
            f'{icon("lock", 40 if v.phone else 52)}<span>{v.t("Hold to enter")}</span></div></div>'
            + (f'<div class="pa-holdnote">{note}</div>' if holding else "") + '</div>')
    words = (f'<div class="pa-words"><h2 class="t-title">{v.t("For grown-ups")}</h2>'
             f'<p class="lead">{v.t("Press and hold for two seconds.")}</p>'
             f'<p class="t-body soft">{v.t("This keeps little fingers out of the settings and the progress.")}</p>'
             f'<div class="pa-keys">{icon("keyboard", 28)}<span>{v.t("With a keyboard, hold Space or Enter for two seconds.")}</span></div></div>')
    if wide(v):
        body_ = f'<section class="panel pa-gate wide" style="width:880px">{words}{hold}</section>'
    else:
        width = v.w - 2 * v.pad if v.phone else 580
        body_ = f'<section class="panel pa-gate" style="width:{width}px">{words}{hold}</section>'
    return (STYLE + bar(v) + f'<main class="pa-main" style="align-items:center;justify-content:center;padding:0 {v.pad}px {v.pad}px">'
            f'{body_}</main>')


screen("parent-gate", "Parent gate",
       "One large round button to press and hold, with a ring around it that fills over two seconds. The instruction, the reason and the keyboard way are beside it; no Pip on this side.",
       group="Parent area", app="09-parent-gate")(lambda v: gate(v, 0))

screen("parent-gate-holding", "Parent gate: holding",
       "Half way: the button has sunk and the ring is half full. Letting go empties it.",
       group="Parent area", vps=("tp", "tl", "pp"))(lambda v: gate(v, .5))


# --------------------------------------------------------------------------- the dashboard
FAMILIES = [
    ("animals", "Animals", 6, "ant, cat, dog"),
    ("food", "Food", 4, "pie, jam, egg"),
    ("home", "Home", 5, "mop, tap, bed"),
    ("clothes", "Clothes", 2, "pin, hat"),
    ("nature", "Nature", 3, "sun, mud, sea"),
    ("body", "Body", 2, "arm, lip"),
    ("transport", "Transport", 1, "van"),
    ("colors", "Colours", 1, "red"),
    ("family", "Family", 2, "mum, dad"),
    ("shapes", "Shapes", 0, ""),
]


def real_board(v):
    return (f'<section class="panel pa-card pa-feature"><h2>{v.t("Play with a real board")}</h2>'
            f'<p class="soft">{v.t("Set the tablet beside the board. A grown-up checks the letters before the child plays.")}</p>'
            f'<div class="pa-actions">{btn(v.t("Set up a real board"), "primary", "s", None if v.phone else "camera", cls="pa-go")}'
            f'{btn(v.t("Back to play"), "secondary", "s")}</div></section>')


def week(v):
    parts = ", ".join([v.t("%1 boards cleared", 3), v.t("%1 stars", 14), v.t("%1 new words", 2)])
    return (f'<section class="panel pa-card"><p><b>{v.t("This week: %1.", parts)}</b></p>'
            f'<p>{v.t("The longest word: %1.", "train")}</p>'
            f'<p>{v.t("The start tile was shown for %1 of %2 words.", 3, 12)}</p></section>')


def level_card(v):
    return (f'<section class="panel pa-card"><div class="pa-levelrow"><div class="line" style="gap:14px"><h2>{tr(v, "Level")}</h2>'
            f'{level_chip(v, "Starter")}</div>{btn(v.t("Change"), "secondary", "s")}</div>'
            f'<p class="caption">{tr(v, "Words of 3 letters, each with a slot to fill.")}</p></section>')


def families(v):
    cells = []
    for key, name, n, examples in FAMILIES:
        if n:
            cells.append(f'<div class="pa-fam">{jewel(key, 30 if v.phone else 36)}<div class="who"><div class="top"><b>{v.t(name)}</b>'
                         f'<span class="n">{n}</span></div><span class="ex" dir="ltr">{examples}</span></div></div>')
        else:
            cells.append(f'<div class="pa-fam none">{jewel(key, 30 if v.phone else 36, empty=True)}<div class="who"><div class="top"><b>{v.t(name)}</b></div>'
                         f'<span class="ex">{v.t("not met yet")}</span></div></div>')
    return (f'<section class="panel pa-card"><h2>{v.t("Goal words found, by family")}</h2>'
            f'<div class="pa-fams">{"".join(cells)}</div></section>')


def sounds(v):
    rows = ""
    for g, met, found, alone in (("ai", 6, 4, 3), ("ee", 5, 3, 2)):
        sentence = (v.t("Words with <i>%1</i> have been on %2. %3", g, v.t("%1 boards", met), v.t("%1 were found.", found))
                    .replace("&lt;i&gt;", "<i>").replace("&lt;/i&gt;", "</i>"))
        rows += (f'<div class="pa-sound"><span class="g">{g}</span><div><p>{sentence}</p>'
                 f'<p class="caption">{v.t("Found without a start tile: %1.", alone)}</p></div></div>')
    return f'<section class="panel pa-card"><h2>{v.t("Sounds")}</h2>{rows}</section>'


def records_head(v):
    return f'<h2 class="pa-h">{v.t("How the play is going")}</h2>'


def privacy_foot(v):
    return f'<p class="pa-foot">{v.t("Kept on this device. No recording, no network.")}</p>'


def dashboard(v):
    if wide(v):
        left = real_board(v) + records_head(v) + week(v) + level_card(v)
        right = families(v) + sounds(v) + privacy_foot(v)
        content = columns(left, right, ratio="1fr 1.08fr")
        return STYLE + bar(v, 0) + scroller(v, content, 1064, scroll=(.02, .74), top=6)
    if v.phone:
        content = real_board(v) + records_head(v) + week(v) + level_card(v) + families(v) + sounds(v)
        return STYLE + bar(v, 0) + scroller(v, content, 361, scroll=(.02, .52))
    content = real_board(v) + records_head(v) + week(v) + level_card(v) + families(v) + sounds(v)
    return STYLE + bar(v, 0) + scroller(v, content, 720, scroll=(.02, .72))


screen("parent-dashboard", "Parent dashboard",
       "The one thing to do first (play with a real board), then what the play has made: this week in three sentences, the level, and the goal words found in each word family. No time played, no streaks, no scores out of anything.",
       group="Parent area", app="10-parent-dashboard")(dashboard)


# --------------------------------------------------------------------------- settings
LEVELS = [
    ("Starter", "Words of 3 letters, each with a slot to fill."),
    ("Explorer", "Words of 4 and 5 letters, each with a slot to fill."),
    ("Open", "Any word in the dictionary. No slots to fill."),
]


def level_setting(v, as_list):
    cards = ""
    for n, (name, says) in enumerate(LEVELS, 1):
        on = name == "Starter"
        pebbles = "".join(f'<i class="{"on" if k < n else ""}"></i>' for k in range(3))
        cards += (f'<div class="pa-lv{" on" if on else ""}"><div class="head"><span class="pebbles" dir="ltr">{pebbles}</span>'
                  f'<span>{tr(v, name)}</span><span class="mark">{icon("check", 18) if on else ""}</span></div>'
                  f'<p>{tr(v, says)}</p></div>')
    return (f'<div class="row stack"><div class="rowtext"><h3>{tr(v, "Level")}</h3>'
            f'<p class="caption">{tr(v, "Which words the game asks your child to find.")}</p></div>'
            f'<div class="pa-levels{" list" if as_list else ""}">{cards}</div></div>')


def setting(v, title, options, selected, hint="", stack=False):
    """A row whose control goes under the words when it would not fit beside them."""
    labels = [o for o in options]
    long = sum(len(re.sub(r"&\w+;", "x", o)) for o in labels) + 5 * len(labels)
    room = 22 if v.phone else (30 if wide(v) else 46)
    if hint and not v.phone:
        room -= 4
    return row(title, hint, seg(labels, selected), stack=stack or long > room)


def onoff(v, title, on=True):
    return setting(v, title, [v.t("On"), v.t("Off")], v.t("On") if on else v.t("Off"))


def group(v, heading, rows):
    return (f'<div class="col" style="gap:10px"><h2 class="pa-h">{heading}</h2>'
            f'<section class="panel pa-group">{rows}</section></div>')


def play_group(v, level_list):
    t = v.t
    sounds_on = ("ai", "ee")
    toggles = "".join(f'<span class="opt s{" on" if g in sounds_on else ""}" dir="ltr">{icon("check", 18) if g in sounds_on else ""}<span>{g}</span></span>'
                      for g in ("sh", "ch", "th", "ng", "ai", "ee", "oa", "oo"))
    notes = "".join(f'<div class="pa-notes"><i>{g}</i>: {t("on %1; found on %2", t("%1 boards", met), found)}</div>'
                    for g, met, found in (("ai", 6, 4), ("ee", 5, 3)))
    focus = row(t("Focus sounds"), t("The sounds the school is on this week. The phonics board prefers words with them."),
                f'<div class="col" style="gap:8px"><div class="pa-toggles">{toggles}</div>{notes}</div>', stack=True)
    rows = (level_setting(v, level_list)
            + setting(v, t("Help"), [t("Off"), t("A start tile"), t("Two letters")], t("Two letters"),
                      t("The start tile glows to show where a word begins. Two letters is the most the game ever shows."), stack=True)
            + setting(v, t("Board"), [t("Standard"), t("Phonics")], t("Standard"),
                      t("Standard: dice and any word. Phonics: the words of a phase, with their sounds."), stack=True)
            + setting(v, t("Phase"), ["A", "B"], "A")
            + focus
            + setting(v, t("Board size"), [t("%1 x %1", n) for n in (3, 4, 5, 6)], t("%1 x %1", 3), t("The size the box offers first."), stack=True)
            + setting(v, t("Timer"), [t("Off"), t("Count up"), t("Count down")], t("Count down"),
                      t("Count up shows how long a board has been open. Count down ends the board when it reaches zero."), stack=True)
            + setting(v, t("Time on the board"), [t("%1 min", n) for n in (1, 2, 3, 5, 10, 15, 20, 30)], t("%1 min", 5), stack=True))
    return group(v, t("Play"), rows)


def sound_group(v):
    t = v.t
    rows = (setting(v, t("Sound it out"), [t("Full"), t("The word only"), t("Off")], t("Full"))
            + setting(v, t("Celebration sounds"), [t("Full"), t("Quiet"), t("Off")], t("Full"))
            + onoff(v, t("Sound")) + onoff(v, t("Vibration")) + onoff(v, t("Shake the device")))
    return group(v, t("Sound and touch"), rows)


def appearance_group(v):
    t = v.t
    rows = (setting(v, t("Motion"), [t("System"), t("Reduced")], t("System"), t("System follows the device's own setting."))
            + setting(v, t("Colour scheme"), [t("System"), t("Light"), t("Dark")], t("System"),
                      t("System follows the device's own light or dark setting."), stack=True)
            + setting(v, t("Text size"), [t("%1%", n) for n in (100, 125, 150)], t("%1%", 100)))
    return group(v, t("Appearance"), rows)


def language_group(v):
    t = v.t
    names = {"de": "Deutsch"}
    choices = [t("System"), "English", "Français", "Español", "Deutsch", "ייִדיש", "עברית", "中文", "日本語"]
    rows = row(t("Language"), t("The words on the screens. The board and its letters stay English."),
               seg(choices, names.get(v.lang, t("System"))), stack=True)
    return group(v, t("Language"), rows)


def reset_group(v):
    return (f'<div class="col" style="gap:10px"><h2 class="pa-h">{v.t("Reset")}</h2><section class="panel pa-resets">'
            f'{btn(v.t("Clear boards and finds"), "danger", "s", "trash", cls="wrap")}'
            f'{btn(v.t("Clear stars and stickers"), "danger", "s", "trash", cls="wrap")}</section></div>')


def intro(v):
    return f'<p class="pa-sub">{v.t("How the game behaves for your child.")}</p>'


def settings_top(v):
    if wide(v):
        content = columns(play_group(v, True), sound_group(v) + appearance_group(v))
        return STYLE + bar(v, 1) + scroller(v, intro(v) + content, 1064, scroll=(.02, .48))
    width = 361 if v.phone else 680
    # In German on a phone the page is shown scrolled just past its introduction, so a whole row ends it.
    head = "" if v.phone and v.lang == "de" else intro(v)
    return (STYLE + bar(v, 1)
            + scroller(v, head + play_group(v, v.phone) + sound_group(v), width, scroll=(.02, .3 if v.phone else .42)))


def settings_rest(v):
    if wide(v):
        content = columns(sound_group(v) + language_group(v), appearance_group(v) + reset_group(v))
        return STYLE + bar(v, 1) + scroller(v, content, 1064, top=8)
    content = sound_group(v) + appearance_group(v) + language_group(v) + reset_group(v)
    return STYLE + bar(v, 1) + scroller(v, content, 361 if v.phone else 680,
                                        scroll=(.62, .36) if v.phone else (.56, .42), foot=True)


screen("parent-settings", "Settings",
       "Level is the new first setting: Starter, Explorer or Open, each with one line saying what it means. Under it, every setting the application has today, in today's groups (the count-down is chosen here so that its length row shows).",
       group="Parent area", app="11-parent-settings")(settings_top)

screen("parent-settings-more", "Settings: further down",
       "The rest of the same page: sound and touch, appearance, language and the two resets.",
       group="Parent area", vps=("tp", "tl", "pp"), app="11-parent-settings")(settings_rest)

screen("parent-settings-german", "Settings in German",
       "The longest strings: controls that no longer fit beside their title move under it, and nothing is cut short.",
       group="Parent area", vps=("tp", "pp"), lang="de")(settings_top)


# --------------------------------------------------------------------------- About
def about_name(v):
    return (f'<div class="col" style="gap:4px;color:var(--on-ground)"><h2 class="t-title">{v.t("Snap and Spell")}</h2>'
            f'<p class="pa-sub">{v.t("A word-finding game for young readers, played with a grown-up.")}</p></div>')


def about_version(v):
    return (f'<section class="panel pa-card"><p><b>{v.t("Snap and Spell, version %1", "1.0.0")}</b></p>'
            f'<div class="pa-mono soft">release v1.0.0 &middot; commit e2babf0<br>branch main &middot; windows-x64, msvc<br>'
            f'language en (system)</div></section>')


def about_licence(v):
    return (f'<section class="panel pa-card"><h2>{v.t("Licence and source")}</h2>'
            f'<p>{v.t("This program is free software. You can redistribute it and change it under the terms of the GNU General Public License, version 3, or (at your option) any later version.")}</p>'
            f'<p>{v.t("The source code is public. This version is the release and the commit shown above, at:")}</p>'
            f'<div class="pa-mono">github.com/<wbr>iainchesworthlabs/<wbr>snapandspell</div></section>')


def about_privacy(v):
    return (f'<section class="panel pa-card"><div class="line" style="gap:10px">{icon("lock", 24)}<h2>{v.t("Privacy")}</h2></div>'
            f'<p><b>{v.t("Kept on this device. No recording, no network. Nothing moves between devices.")}</b></p>'
            f'<p>{v.t("This app keeps what this screen shows, on this device only: the words found, the size of each board, the day, whether a start tile was shown, the stars and stickers, the last twenty boards and your settings.")}</p>'
            f'<p>{v.t("It does not record sound or pictures, does not use the network and sends nothing anywhere. It does not keep how long anyone plays.")}</p>'
            f'<p>{v.t("Nothing moves between devices. A new device starts fresh.")}</p></section>')


def about(v):
    if wide(v):
        content = about_name(v) + columns(about_version(v) + about_licence(v), about_privacy(v))
        return STYLE + bar(v, 2) + scroller(v, content, 1000, top=8)
    content = about_name(v) + about_version(v) + about_licence(v) + about_privacy(v)
    return STYLE + bar(v, 2) + scroller(v, content, 361 if v.phone else 680, scroll=(.02, .66) if v.phone else None, top=4)


screen("parent-about", "About",
       "The name and what it is, the version as the build stamped it, the licence and where the source is, and what is and is not kept.",
       group="Parent area", app="12-parent-about")(about)


# --------------------------------------------------------------------------- Licences
def notices_text():
    """The head of the generated NOTICES.txt, assembled from the repository's fragments."""
    parts = []
    for name in ("header", "project", "application", "qt", "enable"):
        text = (ROOT / "notices/fragments" / f"{name}.txt").read_text(encoding="utf-8")
        for key, val in (("{{VERSION}}", "1.0.0"), ("{{PLATFORM}}", "Windows"), ("{{LOCATION}}", "NOTICES.txt"),
                         ("{{QT_VERSION}}", "6.12.0"), ("{{QT_SERIES}}", "6.12"), ("{{FILE:LGPL3}}", "")):
            text = text.replace(key, val)
        parts.append(text.strip())
    out = "\n\n".join(parts)
    # The rules under headings are as long as the file's widest line; a phone would wrap them.
    return re.sub(r"^([=\-~])\1{20,}$", lambda m: m.group(1) * 36, out, flags=re.M)


def reflow(text):
    """Join the hard-wrapped lines of each paragraph, so a narrow window wraps them once and not twice."""
    return re.sub(r"(?<=[^\n=\-~])\n(?=[^\n=\-~])", " ", text)


def licences(v):
    text = notices_text()
    text = reflow(text)
    paras = [v.t("This program is free software. You can redistribute it and change it under the terms of the GNU General Public License, version 3, or (at your option) any later version."),
             v.t("It is built with Qt. The English word list is ENABLE, a public-domain list. The licences of everything in a package are listed with the package."),
             v.t("Everything this build includes, and the licence of each part:")]
    card = (f'<section class="panel pa-card" style="flex:none"><h2>{v.t("Licences")}</h2>'
            + "".join(f"<p>{p}</p>" for p in paras) + "</section>")
    box = f'<div class="pa-box"><pre class="pa-mono">{esc(text)}</pre><span class="fade"></span><span class="bar"><i></i></span></div>'
    if wide(v):
        return (STYLE + bar(v, 3) + f'<main style="flex:1;min-height:0;display:flex;gap:24px;padding:8px {v.pad}px {v.pad}px;align-items:stretch">'
                f'<div class="col" style="width:370px;flex:none">{card}</div><div class="col" style="flex:1">{box}</div></main>')
    width = 361 if v.phone else 720
    return (STYLE + bar(v, 3) + f'<main class="pa-main" style="align-items:center;padding:4px {v.pad}px {v.pad if not v.phone else 8}px">'
            f'<div class="col" style="width:{width}px;flex:1;gap:{12 if v.phone else 20}px">{card}{box}</div></main>')


screen("parent-licences", "Licences",
       "What the build includes and the licence of each part: a short summary, then the generated notices in a panel with a scroll of its own.",
       group="Parent area", app="13-parent-licences")(licences)


# --------------------------------------------------------------------------- reset
def reset(v):
    buttons = (f'<div class="pa-sheetbtns">{btn(v.t("Keep"), "secondary", "m", cls="focus")}'
               f'{btn(v.t("Clear"), "danger", "m", "trash")}</div>')
    content = (f'<h2 class="t-title">{v.t("Clear boards and finds")}?</h2>'
               f'<p class="t-body">{v.t("This clears the last boards and the words found on them. Stars and stickers stay.")}</p>{buttons}')
    return settings_rest(v) + sheet(v, content, width=520)


screen("parent-reset", "Reset: the second step",
       "Pressing a reset only asks. The sheet names what goes and what stays; Keep has the focus, and the button that clears wears the danger edge and a bin.",
       group="Parent area", vps=("tp", "tl", "pp"))(reset)
