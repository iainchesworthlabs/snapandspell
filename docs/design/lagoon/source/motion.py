# SPDX-License-Identifier: GPL-3.0-or-later
"""Write motion.html: the playing screen with the motion of motion.md, built from the same components as
the mockups and driven by the numbers in lagoon-tokens.json. The sounds are rough synthesised stand-ins
for the cues of sound.md."""

import json

import art
import kit

LETTERS = list("SATPINEOM")
GOALS = [("ant", "animals"), ("pie", "food"), ("pin", "clothes"), ("tap", "home"), ("mop", "home")]
CLUES = {"ant": "It is tiny and has six legs.", "pie": "You bake it and cut a slice.", "pin": "It is tiny and sharp.",
         "tap": "Water comes out of it.", "mop": "It cleans the floor."}
BONUS = ["sit", "tin", "pat", "nip", "tip", "sip", "pit", "pot", "son", "not", "tan", "nap", "man", "map", "top",
         "spin", "spit", "pint", "pain", "paint", "saint", "mope", "mine", "pine", "poem", "item", "omit", "into"]


def build():
    v = kit.Viewport("tp", 834, 1112, "Tablet portrait")
    side = 560
    slots = "".join(
        f'<div class="slot" data-word="{w}" data-family="{f}">{art.jewel(f, 36, empty=True)}<span class="dots">{"<i></i>" * len(w)}</span></div>'
        for w, f in GOALS
    )
    bonus = f'<div class="bonus bonuscell" id="bonuscell">{art.jewel("bonus", 34)}<span class="lbl" id="bonuslbl">Bonus words</span></div>'
    stage = (
        kit.status_bar(v)
        + kit.topbar(v, left=kit.level_chip(v, "Starter"), right=kit.btn("Finish", "quiet", "s") + kit.grownups(v))
        + '<main class="col" style="flex:1;padding:0 24px;gap:14px;justify-content:space-between">'
        + f'<div class="pipsays"><div id="pip">{art.pip("idle", 104)}</div><div class="bubble start" aria-live="polite"><span id="says">Can you find my 5 words?</span></div></div>'
        + '<section class="goals panel"><div class="goalhead"><h2>Words to find</h2><span class="count" id="count">0 of 5</span></div>'
        + f'<div class="slots" style="grid-template-columns:repeat(3,minmax(0,1fr))">{slots}{bonus}</div></section>'
        + f'<div class="line" style="justify-content:center"><div id="boardwrap">{kit.board(LETTERS, side)}</div></div>'
        + '<div class="line" style="gap:16px;padding-bottom:8px">'
        + '<button type="button" id="help" class="btn secondary m">' + art.icon("help", 26) + "<span>Help me</span></button>"
        + '<button type="button" id="clear" class="btn secondary m"><span>Clear</span></button>'
        + '<button type="button" id="done" class="btn primary l" style="flex:1">' + art.icon("check", 34) + "<span>Done</span></button></div></main>"
        + kit.home_indicator(v)
    )
    data = {
        "motion": kit.TOKENS["motion"],
        "letters": LETTERS,
        "goals": GOALS,
        "clues": CLUES,
        "bonus": BONUS,
        "side": side,
        "tile": kit.board_metrics(side, 3)[2],
        "pip": {s: art.pip(s, 104) for s in art.PIP_STATES},
        "jewels": {f: art.jewel(f, 36) for _, f in GOALS} | {"bonus": art.jewel("bonus", 36)},
        "check": art.icon("check", 20),
    }
    template = (kit.HERE / "source" / "motion_template.html").read_text(encoding="utf-8")
    page = template.replace("<!--STAGE-->", stage).replace("/*DATA*/null", json.dumps(data))
    (kit.HERE / "motion.html").write_text(page, encoding="utf-8", newline="\n")
