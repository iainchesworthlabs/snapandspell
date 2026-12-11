// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Parent
import SnapAndSpell.Scan
import SnapAndSpell.Lagoon
import SnapAndSpell.LagoonGallery

// A picture of every screen and dialog of the application, from the offscreen app (docs/testing.md,
// "Screenshots"). Not a test: the file is not called tst_*.qml, so the harness does not register it, and it
// asserts only that a screen could be made. It writes PNG files into the directory the fixture names
// (SNS_SHOTS_DIR, else <build>/screenshots), numbered in the order of docs/design/toybox/DESIGN.md
// section 8:
//
//   cmake --build --preset <preset> --target sns_screenshots
//
// Light, then dark, then a larger text size, then the right-to-left, Chinese and Japanese Home, then five frames
// of the board scene (the closed box, the shake, the lid lifting, the drop under way, the settled board).
// Then the Lagoon kit's gallery, as `lagoon-*.png`: each page at tablet and phone size, by day and night.
TestCase {
    id: testCase
    name: "Capture"
    when: windowShown
    visible: true
    width: 1160
    height: 740

    readonly property string out: fixture.shotsDirectory()

    Component { id: homeComponent; Home { controller: parentController } }
    Component { id: soloComponent; SoloScreen { } }
    Component { id: jewelsComponent; JewelsScreen { } }
    Component { id: areaComponent; ParentArea { } }
    Component { id: scanComponent; ScanScreen { } }
    Component { id: checkComponent; CheckScreen { } }
    Component { id: assistComponent; AssistScreen { } }
    Component { id: galleryComponent; KitGallery { } }
    Component { id: sheetComponent; SheetGallery { } }
    Component { id: lagoonComponent; LagoonGallery { } }

    function init() {
        fixture.reset()
        Navigation.home()
        Theme.rightToLeft = false
        Theme.language = "en"
        Theme.reducedMotion = false
        Theme.textScale = 1.0
    }

    function shot(item, name) {
        wait(250)
        const image = grabImage(item)
        image.save(out + name + ".png")
    }

    function allItems(root, found) {
        found = found || []
        found.push(root)
        const kids = root.children
        for (let i = 0; i < kids.length; ++i) allItems(kids[i], found)
        return found
    }
    function control(root, text) {
        for (const item of allItems(root))
            if (item.label === text && typeof item.checkable === "boolean") return item
        return null
    }
    function make(component, props, w, h) {
        const o = createTemporaryObject(component, testCase, Object.assign({ width: w || 1160, height: h || 740 }, props || {}))
        verify(o !== null)
        return o
    }
    function pathFor(word) {
        const tiles = soloModel.tiles, columns = soloModel.columns, rows = soloModel.rows
        const upper = word.toUpperCase()
        function walk(at, used, depth) {
            if (tiles[at] !== upper[depth]) return null
            if (depth === upper.length - 1) return used.concat([at])
            for (let dr = -1; dr <= 1; ++dr) for (let dc = -1; dc <= 1; ++dc) {
                const r = Math.floor(at / columns) + dr, c = at % columns + dc
                if ((dr === 0 && dc === 0) || r < 0 || r >= rows || c < 0 || c >= columns) continue
                const next = r * columns + c
                if (used.indexOf(next) >= 0) continue
                const f = walk(next, used.concat([at]), depth + 1)
                if (f !== null) return f
            }
            return null
        }
        for (let first = 0; first < tiles.length; ++first) { const f = walk(first, [], 0); if (f !== null) return f }
        return null
    }
    function findWord(word) {
        for (const i of pathFor(word)) soloModel.tapTile(i)
        soloModel.done()
        soloModel.wordShown()
    }

    function test_01_home() {
        shot(make(homeComponent), "01-home-light")
    }
    function test_02_home_dark_small() {
        const h = make(homeComponent, {}, 900, 620)
        shot(h, "02-home-min-size")
    }
    function test_03_solo_box() {
        shot(make(soloComponent, { solo: soloModel }), "03-solo-box")
    }
    function test_04_solo_playing() {
        const s = make(soloComponent, { solo: soloModel })
        soloModel.shake()
        tryCompare(soloModel, "state", "playing")
        shot(s, "04-solo-playing-empty")
        findWord("sit"); findWord("tap")
        shot(s, "05-solo-playing-two-found")
        const p = pathFor("pat")
        for (const i of p) soloModel.tapTile(i)
        shot(s, "06-solo-playing-word-in-progress")
        soloModel.clearPath()
    }
    function test_05_solo_summary() {
        const s = make(soloComponent, { solo: soloModel })
        soloModel.shake()
        tryCompare(soloModel, "state", "playing")
        for (const w of ["sit", "sat", "tap", "pat", "nip"]) findWord(w)
        tryVerify(() => soloModel.state === "cleared", 3000)
        shot(s, "07-solo-summary")
    }
    function test_06_jewels() {
        shot(make(jewelsComponent, { controller: parentController }), "08-my-jewels")
    }
    function test_06b_gate() {
        const g = make(areaComponent, { controller: parentController }, 1160, 740)
        shot(g, "09-parent-gate")
        parentController.lock()
    }
    function test_07_parent() {
        const a = make(areaComponent, { controller: parentController }, 1160, 1500)
        parentController.unlockForAssistiveTechnology()
        wait(250)
        shot(a, "10-parent-dashboard")
        mouseClick(control(a, ParentWording.tabSettings)); wait(250)
        shot(a, "11-parent-settings")
        mouseClick(control(a, ParentWording.tabAbout)); wait(250)
        shot(a, "12-parent-about")
        mouseClick(control(a, ParentWording.tabLicences)); wait(250)
        shot(a, "13-parent-licences")
        parentController.lock()
    }
    function test_08_scan() {
        shot(make(scanComponent, { scan: scanModel, assist: assistModel }), "14-scan-no-camera")
        fixture.useCamera()
        shot(make(scanComponent, { scan: scanModel, assist: assistModel }), "15-scan-camera-live")
    }
    function test_09_check() {
        fixture.readDoubtfulBoard()
        shot(make(checkComponent, { scan: scanModel, assist: assistModel }), "16-scan-check-doubtful")
    }
    function test_09b_assist() {
        verify(assistModel.begin(4, 4, ["S","A","T","X","P","I","N","X","X","X","X","X","X","X","X","X"]))
        const v = make(assistComponent, { assist: assistModel }, 1100, 700)
        shot(v, "22-assist-board")
        for (const i of [0,1,2]) assistModel.tapTile(i)
        shot(v, "23-assist-word-in-progress")
    }
    function test_09c_dark() {
        Theme.colourScheme = "dark"
        shot(make(homeComponent), "24-home-dark")
        const sc = make(soloComponent, { solo: soloModel })
        soloModel.shake()
        tryCompare(soloModel, "state", "playing")
        findWord("sit")
        shot(sc, "25-solo-playing-dark")
        Theme.colourScheme = "light"
    }
    function test_10_kit() {
        shot(make(galleryComponent, {}, 1160, 900), "17-kit-gallery")
        shot(make(sheetComponent, {}), "18-sheet")
    }
    function test_11_dark_and_scale() {
        Theme.textScale = 1.5
        shot(make(homeComponent), "19-home-text-150")
        Theme.textScale = 1.0
    }
    function test_12_hebrew() {
        fixture.useLanguage("he")
        Theme.rightToLeft = true
        Theme.language = "he"
        shot(make(homeComponent), "20-home-hebrew-rtl")
        fixture.useLanguage("zh_CN")
        Theme.rightToLeft = false
        Theme.language = "zh_CN"
        shot(make(homeComponent), "21-home-chinese")
        fixture.useLanguage("ja")
        Theme.language = "ja"
        shot(make(homeComponent), "26-home-japanese")
        fixture.useLanguage("en")
        Theme.language = "en"
    }
    // A frame of the board scene at a moment of its play.
    function frame(scene, name) {
        const image = grabImage(scene)
        image.save(out + name + ".png")
    }
    Component { id: sceneComponent; BoardScene { width: 1000; height: 620 } }
    function test_13_scene() {
        const scene = make(sceneComponent, {}, 1000, 620)
        const board = { rows: 4, columns: 4, faces: [], up: [],
                        tiles: ["S", "A", "T", "E", "P", "I", "N", "R", "O", "L", "D", "M", "U", "G", "H", "K"] }
        scene.show({ rows: 4, columns: 4, tiles: [], faces: [], up: [] })
        frame(scene, "27-scene-closed-box")
        scene.play(board, 4242)
        wait(190)
        frame(scene, "28-scene-shake")
        tryCompare(scene, "stage", "lid", 4000)
        wait(110)
        frame(scene, "29-scene-lid")
        tryCompare(scene, "stage", "drop", 2000)
        wait(220)
        frame(scene, "30-scene-drop")
        tryCompare(scene, "busy", false, 4000)
        frame(scene, "31-scene-settled")
    }

    // The Lagoon scanner and real-board screens, as `lagoon-scan-*.png` and `lagoon-assist-*.png`: every
    // state at the design's sizes (tp, tl, pp, desk, and a phone on its side, pl), with some by night,
    // right to left and at 150% text. Motion is turned down so that each picture shows a state.
    Component { id: lagoonScanComponent; LagoonScanScreen { } }
    Component { id: lagoonAssistComponent; LagoonAssistScreen { } }

    function test_98_lagoon_scan_data() {
        const sizes = {tp: {w: 834, h: 1112}, tl: {w: 1112, h: 834}, pp: {w: 393, h: 852},
                       pl: {w: 852, h: 393}, desk: {w: 1160, h: 740}, small: {w: 360, h: 640}}
        const rows = []
        function add(state, shapes, extra) {
            for (const key of shapes) {
                const row = Object.assign({state: state, w: sizes[key].w, h: sizes[key].h,
                                           scheme: "light", rtl: false, scale: 1.0, side: 4}, extra || {})
                const name = state.indexOf("assist") === 0 ? "lagoon-" + state : "lagoon-scan-" + state
                row.tag = name + (row.side !== 4 ? "-" + row.side + "x" + row.side : "") + "--" + key
                          + (row.scheme === "dark" ? "-night" : "") + (row.rtl ? "-rtl" : "")
                          + (row.scale > 1 ? "-text150" : "")
                rows.push(row)
            }
        }
        const all = ["tp", "tl", "pp", "pl", "desk"]
        for (const state of ["camera", "no-camera", "check", "letter-picker", "assist", "assist-tracing"])
            add(state, all)
        for (const state of ["reading", "read-failed", "check-blank", "check-typed", "ringed-question",
                             "assist-found", "assist-help", "assist-miss", "assist-history",
                             "assist-history-empty"])
            add(state, ["tp", "tl", "pp", "pl"])
        for (const side of [3, 5, 6]) {
            add("check-typed", ["tp", "tl", "pp", "pl"], {side: side})
            add("assist", ["tp", "tl", "pp", "pl"], {side: side})
        }
        add("assist", ["small"], {side: 6})
        for (const state of ["camera", "no-camera", "check", "letter-picker", "assist-tracing", "assist-history"])
            add(state, ["tp", "pp"], {scheme: "dark"})
        for (const state of ["no-camera", "check", "letter-picker", "assist-tracing"])
            add(state, ["tl", "pp"], {rtl: true})
        for (const state of ["camera", "no-camera", "check", "letter-picker", "ringed-question",
                             "assist-found", "assist-history"])
            add(state, ["pp", "pl", "tl"], {scale: 1.5})
        return rows
    }

    // The mockups' board, and boards of the other sizes cut from the same letters.
    function lagoonLetters(side) {
        const letters = "SATEPINROLDMUGHKCAIUERNABOTELACKSATE".split("")
        if (side === 4)
            return letters.slice(0, 16)
        const out = []
        for (let row = 0; row < side; ++row)
            for (let column = 0; column < side; ++column)
                out.push(row < 2 && column < 3 ? "SATPIN"[row * 3 + column] : letters[(row * side + column) % 36])
        return out
    }
    function lagoonType(side) {
        scanModel.typeBoard()
        scanModel.resize(side, side)
        const letters = lagoonLetters(side)
        for (let i = 0; i < letters.length; ++i)
            scanModel.setTile(i, letters[i])
    }
    function lagoonTrace(side, word) {
        // SAT across the top row, PIN across the second.
        const at = {S: 0, A: 1, T: 2, P: side, I: side + 1, N: side + 2}
        for (const letter of word)
            assistModel.tapTile(at[letter])
    }

    function test_98_lagoon_scan(data) {
        const state = data.state
        const camera = state === "camera" || state === "reading" || state === "read-failed"
        if (camera && !fixture.mediaBackendAvailable)
            skip("Qt Multimedia has no backend on this machine")
        LagoonTheme.colourScheme = data.scheme
        LagoonTheme.reducedMotion = true
        LagoonTheme.rightToLeft = data.rtl
        LagoonTheme.textScale = data.scale
        testCase.width = data.w
        testCase.height = data.h
        let view
        if (state.indexOf("assist") === 0) {
            if (state === "assist-history") {
                for (const side of [3, 4, 3, 4]) {
                    verify(assistModel.begin(side, side, lagoonLetters(side)))
                    lagoonTrace(side, "SAT"); assistModel.done()
                    lagoonTrace(side, "PIN"); assistModel.done()
                    assistModel.leave()
                }
            }
            verify(assistModel.begin(data.side, data.side, lagoonLetters(data.side)))
            view = make(lagoonAssistComponent, {assist: assistModel}, data.w, data.h)
            wait(100)
            if (state === "assist-tracing" || state === "assist-found" || state === "assist-help") {
                for (const word of ["SAT", "PIN"]) { lagoonTrace(data.side, word); assistModel.done() }
            }
            if (state === "assist-found") {
                lagoonTrace(data.side, "NIP"); assistModel.done()
            } else if (state === "assist-tracing") {
                lagoonTrace(data.side, "TAP")
            } else if (state === "assist-help") {
                wait(1000)
                assistModel.askHelp()
            } else if (state === "assist-miss") {
                lagoonTrace(data.side, "NSA"); assistModel.done()
            } else if (state.indexOf("assist-history") === 0) {
                allItems(view).find(item => item.hasBoards !== undefined).open = true
            }
        } else {
            if (camera)
                fixture.useCamera()
            else if (state === "check" || state === "letter-picker" || state === "ringed-question") {
                if (state === "ringed-question") {
                    fixture.readDoubtfulBoard()
                    scanModel.setTile(2, "E")
                } else {
                    lagoonType(4)
                }
            } else if (state === "check-blank") {
                scanModel.typeBoard()
            } else if (state === "check-typed") {
                lagoonType(data.side)
            }
            // The mockups' check screen is a camera board with two doubts; the fixture's reading is a 2x2.
            if (state === "check")
                fixture.readDoubtfulBoard()
            view = make(lagoonScanComponent, {scan: scanModel, assist: assistModel}, data.w, data.h)
            wait(100)
            const check = allItems(view).find(item => item.picked !== undefined && item.boardRows !== undefined)
            if (state === "letter-picker")
                check.picked = 9
            else if (state === "ringed-question")
                check.askingRinged = true
            else if (state === "reading")
                scanModel.capture()
            else if (state === "read-failed") {
                // The fake camera has one frame: taken and dropped, the next capture gets none.
                scanModel.capture()
                scanModel.readAgain()
                scanModel.capture()
                tryCompare(scanModel, "state", "ready", 8000)
            }
        }
        // Long enough for a sheet to have faded in, in a debug build.
        wait(500)
        shot(view, data.tag)
        LagoonTheme.reducedMotion = false
        LagoonTheme.rightToLeft = false
        LagoonTheme.textScale = 1.0
        LagoonTheme.colourScheme = "system"
        testCase.width = 1160
        testCase.height = 740
    }

    // The Lagoon gallery. Motion is turned down for the pictures, so that each shows a state and not a
    // moment; the last one is the celebration held still part way.
    function test_99_lagoon_gallery_data() {
        const rows = []
        for (const page of ["buttons", "tiles", "board", "goals", "pip"])
            for (const size of [{key: "tablet", w: 834, h: 1112}, {key: "phone", w: 393, h: 852}])
                for (const scheme of [{key: "day", value: "light"}, {key: "night", value: "dark"}])
                    rows.push({tag: "lagoon-" + page + "-" + size.key + "-" + scheme.key,
                               page: page, w: size.w, h: size.h, scheme: scheme.value})
        rows.push({tag: "lagoon-celebration-tablet-day", page: "board", w: 834, h: 1112, scheme: "light",
                   confetti: true})
        return rows
    }
    function test_99_lagoon_gallery(data) {
        LagoonTheme.colourScheme = data.scheme
        LagoonTheme.reducedMotion = true
        testCase.width = data.w
        testCase.height = data.h
        const gallery = make(lagoonComponent, { page: data.page }, data.w, data.h)
        wait(100)
        // A page taller than the screen is pictured whole.
        const tall = Math.max(data.h, Math.ceil(gallery.wantedHeight))
        testCase.height = tall
        gallery.height = tall
        wait(100)
        if (data.confetti)
            gallery.freezeConfetti()
        shot(gallery, data.tag)
        LagoonTheme.reducedMotion = false
        LagoonTheme.colourScheme = "system"
        testCase.width = 1160
        testCase.height = 740
    }
}
