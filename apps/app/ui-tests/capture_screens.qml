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
    // Home in Lagoon, as `lagoon-home*--<shape>.png`, named like the renders in
    // docs/design/lagoon/screens. The level and the size come from a stand-in for the GoalModel.
    Component { id: lagoonHomeComponent; LagoonHome { controller: parentController } }
    Component {
        id: lagoonHomeGoalComponent
        QtObject {
            property string state: "box"
            property string level: "starter"
            property int boardSize: 3
            property var sizes: [3, 4, 5, 6]
        }
    }
    function test_01b_lagoon_home_data() {
        const shapes = {tp: [834, 1112], pp: [393, 852], tl: [1112, 834], desk: [1160, 740], side: [750, 381]}
        const rows = []
        function add(name, keys, extra) {
            for (const key of keys)
                rows.push(Object.assign({tag: "lagoon-" + name + "--" + key, w: shapes[key][0], h: shapes[key][1]},
                                        extra))
        }
        add("home", ["tp", "pp", "tl", "desk", "side"], {})
        add("home-night", ["tp", "pp"], {scheme: "dark"})
        add("home-text150", ["tp", "pp"], {scale: 1.5})
        add("home-hebrew", ["tp", "pp"], {language: "he", rtl: true})
        add("home-chinese", ["tp", "pp"], {language: "zh_CN"})
        add("home-japanese", ["tp", "pp"], {language: "ja"})
        // The page as the renders draw it, with no level and no size choice.
        add("home-no-choices", ["tp", "pp"], {bare: true})
        return rows
    }
    function test_01b_lagoon_home(data) {
        fixture.useLanguage(data.language || "en")
        LagoonTheme.language = data.language || "en"
        LagoonTheme.rightToLeft = data.rtl === true
        LagoonTheme.colourScheme = data.scheme || "light"
        LagoonTheme.textScale = data.scale || 1.0
        // Still, so that the picture is a state and not a moment.
        LagoonTheme.reducedMotion = true
        testCase.width = data.w
        testCase.height = data.h
        const goal = data.bare ? null : createTemporaryObject(lagoonHomeGoalComponent, testCase)
        const home = make(lagoonHomeComponent, { goal: goal }, data.w, data.h)
        // The page has arrived: a picture taken before is of it half faded in.
        tryCompare(home, "arrived", 1, 5000)
        shot(home, data.tag)
        fixture.useLanguage("en")
        LagoonTheme.language = "en"
        LagoonTheme.rightToLeft = false
        LagoonTheme.colourScheme = "system"
        LagoonTheme.textScale = 1.0
        LagoonTheme.reducedMotion = false
        testCase.width = 1160
        testCase.height = 740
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

    // A still of a Lagoon screen, once its pages have finished changing.
    function lagoonShot(item, name) {
        wait(900)
        grabImage(item).save(out + name + ".png")
    }

    // Solo Play in Lagoon, as `play-<screen>--<variant>.png`, named after the renders in
    // docs/design/lagoon/screens: tp tablet portrait, tl tablet landscape, pp phone, desk desktop.
    // Stills are taken with motion turned down; the box's three frames are moments of it.
    Component { id: lagoonSoloComponent; LagoonSoloScreen { } }
    Component { id: lagoonHistoryComponent; LagoonHistorySheet { } }

    function lagoonPart(root, name) {
        for (const item of allItems(root))
            if (item.objectName === name) return item
        return null
    }
    function lagoonHand(game, path) {
        for (const index of path) game.tapTile(index)
        game.done()
    }
    // Deals a board without waiting for the dice to be watched.
    function lagoonDeal(game) {
        game.start()
        tryVerify(() => game.state !== "making", 20000)
        game.sceneSettled()
        compare(game.state, "playing")
        wait(150)
    }
    // A 4 x 4 starter board with five goal words, two bonus words and a word the finder of the
    // pictures can hand in. Looked for once.
    property int lagoonSeedFound: 0
    function lagoonSeed() {
        if (lagoonSeedFound > 0) return lagoonSeedFound
        for (let seed = 1; seed < 40; ++seed) {
            const game = goals.make(seed, "starter", 4)
            lagoonDeal(game)
            if (game.targetCount >= 5 && goals.bonusAnswers(game).length >= 2) {
                lagoonSeedFound = seed
                return seed
            }
        }
        fail("no seed makes a board with five goal words and two bonus words")
    }

    function test_80_lagoon_play_data() {
        const sizes = { tp: [834, 1112], tl: [1112, 834], pp: [393, 852], desk: [1160, 740] }
        const shots = [
            { name: "box", on: ["tp", "tl", "pp", "desk"] },
            { name: "box-shaking", on: ["tp", "pp"] },
            { name: "box-lid", on: ["tp", "pp"] },
            { name: "box-drop", on: ["tp", "pp"] },
            { name: "play-empty", on: ["tp", "tl", "pp", "desk"] },
            { name: "play-tracing", on: ["tp", "tl", "pp"] },
            { name: "play-found", on: ["tp", "tl", "pp", "desk"] },
            { name: "play-bonus", on: ["tp", "pp"] },
            { name: "play-hint", on: ["tp", "tl", "pp"] },
            { name: "play-not-a-word", on: ["tp", "pp"] },
            { name: "play-open", on: ["tp", "tl", "pp"] },
            { name: "play-night", on: ["tp", "tl", "pp"] },
            { name: "play-hebrew", on: ["tp", "tl", "pp"] },
            { name: "play-text150", on: ["tp", "tl", "pp"] },
            { name: "play-cleared-moment", on: ["tp"] },
            { name: "summary-cleared", on: ["tp", "tl", "pp", "desk"] },
            { name: "summary-finished", on: ["tp", "tl", "pp"] },
            { name: "history", on: ["tp", "tl", "pp"] }
        ]
        const rows = []
        for (const shot of shots)
            for (const key of shot.on)
                rows.push({ tag: "lagoon-" + shot.name + "--" + key, name: shot.name,
                            w: sizes[key][0], h: sizes[key][1] })
        return rows
    }
    function test_80_lagoon_play(data) {
        LagoonTheme.colourScheme = data.name === "play-night" ? "dark" : "light"
        LagoonTheme.reducedMotion = true
        LagoonTheme.textScale = data.name === "play-text150" ? 1.5 : 1.0
        if (data.name === "play-hebrew") {
            fixture.useLanguage("he")
            LagoonTheme.rightToLeft = true
            LagoonTheme.language = "he"
        }
        testCase.width = data.w
        testCase.height = data.h
        // The box offers a 3 x 3, as its renders do; the boards played are 4 x 4, for five words.
        const box = data.name.startsWith("box")
        const game = goals.make(box ? 7 : lagoonSeed(), data.name === "play-open" ? "open" : "starter",
                                box ? 3 : 4)
        const screen = make(lagoonSoloComponent, { goal: game }, data.w, data.h)
        wait(50)
        if (data.name.startsWith("box")) {
            if (data.name !== "box") {
                LagoonTheme.reducedMotion = false
                const view = lagoonPart(screen, "boxView")
                game.start()
                if (data.name === "box-shaking") {
                    wait(180)
                } else if (data.name === "box-lid") {
                    tryCompare(view, "stage", "lid", 20000)
                    wait(330)
                } else {
                    tryCompare(view, "stage", "drop", 20000)
                    wait(560)
                }
                grabImage(screen).save(out + data.tag + ".png")
            } else {
                lagoonShot(screen, data.tag)
            }
        } else if (data.name === "history") {
            const home = make(lagoonHomeComponent, { goal: game }, data.w, data.h)
            const sheet = make(lagoonHistoryComponent, { goal: game }, data.w, data.h)
            const older = []
            for (const board of [["SATPINEOM", 5], ["DOGUCNSAH", 3], ["BEDRUNMAP", 4],
                                 ["CATHOLPEGWIRNUSD", 6], ["JAMGELPUB", 2], ["VANODIMTO", 4]]) {
                const size = Math.sqrt(board[0].length)
                older.push({ rows: size, columns: size, tiles: board[0].split(""),
                             found: new Array(board[1]).fill("word") })
            }
            lagoonDeal(game)
            lagoonHand(game, goals.answers(game)[0].path)
            lagoonHand(game, goals.answers(game)[1].path)
            game.finish()
            screen.visible = false
            sheet.older = older
            sheet.open = true
            wait(400)
            lagoonShot(testCase, data.tag)
            home.visible = false
        } else {
            lagoonDeal(game)
            const answers = data.name === "play-open" ? [] : goals.answers(game)
            const bonus = goals.bonusAnswers(game)
            const view = lagoonPart(screen, "playView")
            const board = lagoonPart(view, "playBoard")
            const some = () => { lagoonHand(game, answers[0].path); lagoonHand(game, answers[1].path); wait(1500) }
            switch (data.name) {
            case "play-empty":
                break
            case "play-tracing":
            case "play-hebrew":
                some()
                for (const index of answers[2].path) game.tapTile(index)
                break
            case "play-found":
            case "play-text150":
                some()
                lagoonHand(game, bonus[0].path)
                wait(1000)
                lagoonHand(game, answers[2].path)
                break
            case "play-bonus":
                some()
                lagoonHand(game, bonus[0].path)
                wait(1000)
                lagoonHand(game, bonus[1].path)
                break
            case "play-hint":
                some()
                game.askHelp()
                game.askHelp()
                break
            case "play-not-a-word":
                some()
                lagoonHand(game, [0, 1])
                break
            case "play-open":
                for (let i = 0; i < Math.min(7, bonus.length); ++i) lagoonHand(game, bonus[i].path)
                wait(1000)
                break
            case "play-night":
                some()
                lagoonHand(game, bonus[0].path)
                wait(1200)
                break
            case "play-cleared-moment":
                for (let i = 0; i + 1 < answers.length; ++i) lagoonHand(game, answers[i].path)
                wait(1000)
                LagoonTheme.reducedMotion = false
                lagoonHand(game, answers[answers.length - 1].path)
                wait(1500)
                break
            case "summary-cleared":
                lagoonHand(game, bonus[0].path)
                lagoonHand(game, bonus[1].path)
                for (const answer of answers) lagoonHand(game, answer.path)
                tryCompare(game, "state", "resting", 5000)
                break
            case "summary-finished":
                some()
                lagoonHand(game, answers[2].path)
                lagoonHand(game, bonus[0].path)
                game.finish()
                break
            }
            if (data.name === "play-cleared-moment")
                grabImage(screen).save(out + data.tag + ".png")
            else
                lagoonShot(screen, data.tag)
        }
        LagoonTheme.textScale = 1.0
        LagoonTheme.reducedMotion = false
        LagoonTheme.colourScheme = "system"
        LagoonTheme.rightToLeft = false
        LagoonTheme.language = "en"
        fixture.useLanguage("en")
        testCase.width = 1160
        testCase.height = 740
    }

    // My jewels in Lagoon (CollectionView.qml), as `lagoon-jewels-*.png`: the data of the design's renders
    // (docs/design/lagoon/screens/jewels, jewels-empty), then a full collection, night, right to left and
    // large text. Motion is turned down so that each picture shows a state.
    Component {
        id: collectionGoals
        QtObject {
            property var collection: []
            property var collectionBonus: []
            property int totalJewels: 0
            property int totalStars: 0
        }
    }
    Component {
        id: collectionController
        QtObject {
            property var dashboard: ({vault: []})
            function refresh() {}
        }
    }
    Component { id: collectionComponent; CollectionView { } }
    function test_98_collection_data() {
        const tp = {w: 834, h: 1112}, tl = {w: 1112, h: 834}, pp = {w: 393, h: 852}, desk = {w: 1160, h: 740}
        const row = (tag, size, extra) => Object.assign({tag: "lagoon-jewels-" + tag, data: "drawn"}, size, extra || {})
        return [
            row("tp", tp), row("tl", tl), row("pp", pp), row("desk", desk),
            row("empty-tp", tp, {data: "empty"}), row("empty-tl", tl, {data: "empty"}),
            row("empty-pp", pp, {data: "empty"}),
            // Tall enough to show the two shelves that are not drawn: words in no family, and earlier words.
            row("other-shelves", {w: 834, h: 1400}, {data: "other"}),
            row("full-tp", tp, {data: "full"}), row("full-pp", pp, {data: "full"}),
            row("night-tl", tl, {scheme: "dark"}), row("night-pp", pp, {scheme: "dark"}),
            row("empty-night-pp", pp, {data: "empty", scheme: "dark"}),
            row("rtl-tl", tl, {rtl: true}), row("rtl-empty-tl", tl, {rtl: true, data: "empty"}),
            row("text150-pp", pp, {scale: 1.5}), row("text150-tp", tp, {scale: 1.5}),
            row("empty-text150-pp", pp, {scale: 1.5, data: "empty"}),
            row("phone-landscape", {w: 852, h: 393}), row("empty-phone-landscape", {w: 852, h: 393}, {data: "empty"})
        ]
    }
    function test_98_collection(data) {
        LagoonTheme.colourScheme = data.scheme || "light"
        LagoonTheme.reducedMotion = true
        LagoonTheme.rightToLeft = data.rtl === true
        LagoonTheme.textScale = data.scale || 1.0
        CollectionMemory.forget()
        const drawn = {animals: ["ant", "cat", "dog", "pig"], body: ["leg", "arm", "lip"], clothes: ["pin", "hat"],
                       colors: ["red"], family: ["mum", "dad"], food: ["pie", "egg", "jam"],
                       home: ["mop", "tap", "bed", "cup", "pan"], nature: ["mud", "sun"], transport: ["bus", "van"]}
        const more = ["bat", "bee", "cow", "fox", "hen", "owl", "rat", "yak", "frog", "duck", "goat", "lion", "crab"]
        const families = ["animals", "body", "clothes", "colors", "family", "food", "home", "nature", "shapes",
                          "transport", ""]
        let jewels = 0
        const collection = families.map(family => {
            const words = data.data === "empty" ? []
                        : data.data === "full" ? (drawn[family] || []).concat(more)
                        : data.data === "other" && family === "" ? ["sat", "nap", "pit"] : (drawn[family] || [])
            jewels += words.length
            return {family: family, words: words}
        })
        const bonus = data.data === "empty" ? [] : ["tin", "sit", "pot"]
        const goals = createTemporaryObject(collectionGoals, testCase,
            {collection: collection, collectionBonus: bonus, totalJewels: jewels, totalStars: bonus.length})
        const controller = createTemporaryObject(collectionController, testCase,
            {dashboard: {vault: data.data === "full" || data.data === "other" ? [{word: "zip"}, {word: "net"}] : []}})
        testCase.width = data.w
        testCase.height = data.h
        shot(make(collectionComponent, {goals: goals, controller: controller}, data.w, data.h), data.tag)
        LagoonTheme.colourScheme = "system"
        LagoonTheme.reducedMotion = false
        LagoonTheme.rightToLeft = false
        LagoonTheme.textScale = 1.0
        testCase.width = 1160
        testCase.height = 740
    }

    // The real board played with goal words (LagoonRealBoardScreen.qml), as `lagoon-real-*.png`: the
    // start, a word found, a board with no list word, and the cleared board's summary.
    Component { id: lagoonRealComponent; LagoonRealBoardScreen { } }
    function test_99_lagoon_real_board_data() {
        const tp = {w: 834, h: 1112}, tl = {w: 1112, h: 834}, pp = {w: 393, h: 852}, side = {w: 852, h: 393}
        const row = (tag, size, extra) => Object.assign({tag: "lagoon-real-" + tag}, size, extra || {})
        return [
            row("start--tp", tp), row("start--tl", tl), row("start--pp", pp), row("start--side", side),
            row("found--tp", tp, {found: 2}), row("found--pp", pp, {found: 2}),
            row("none--tp", tp, {none: true}), row("none--pp", pp, {none: true}),
            row("cleared--tp", tp, {found: 3}), row("cleared--pp", pp, {found: 3}),
            row("hebrew--tp", tp, {language: "he", found: 1}), row("hebrew--pp", pp, {language: "he"}),
            row("chinese--pp", pp, {language: "zh_CN"}), row("japanese--pp", pp, {language: "ja"})
        ]
    }
    function test_99_lagoon_real_board(data) {
        const language = data.language || "en"
        fixture.useLanguage(language)
        LagoonTheme.language = language
        LagoonTheme.rightToLeft = language === "he"
        LagoonTheme.colourScheme = "light"
        LagoonTheme.reducedMotion = true
        testCase.width = data.w
        testCase.height = data.h
        const letters = data.none ? ["X", "X", "X", "X", "X", "X", "X", "X", "X"]
                                  : ["C", "A", "T", "D", "O", "G", "P", "I", "G"]
        verify(assistModel.begin(3, 3, letters))
        const game = goals.make(7, "starter", 3)
        const screen = make(lagoonRealComponent,
                            {assist: assistModel, goal: game, rightToLeft: language === "he"}, data.w, data.h)
        const answers = goals.answersOn(game)
        for (let i = 0; i < (data.found || 0); ++i) {
            for (const index of answers[i].path)
                game.tapTile(index)
            game.done()
        }
        // A cleared board is on its summary once the celebration is over.
        if (data.found === 3)
            tryCompare(game, "state", "resting", 8000)
        wait(data.found ? 2200 : 300)
        shot(screen, data.tag)
        fixture.useLanguage("en")
        LagoonTheme.language = "en"
        LagoonTheme.rightToLeft = false
        LagoonTheme.colourScheme = "system"
        LagoonTheme.reducedMotion = false
        testCase.width = 1160
        testCase.height = 740
    }

    // The parent area in Lagoon, as `lagoon-parent*.png`, named after the renders of
    // docs/design/lagoon/screens (<screen>--<size>), and after them night, right-to-left, 150 % text and
    // empty.
    Component { id: lagoonParentComponent; LagoonParentArea { } }
    function test_60_lagoon_parent_data() {
        const sizes = {tp: [834, 1112], tl: [1112, 834], pp: [393, 852], desk: [1160, 740]}
        const rows = []
        const add = (screen, keys, extra) => {
            for (const key of keys)
                rows.push(Object.assign({tag: "lagoon-" + screen + "--" + key, screen: screen,
                                         w: sizes[key][0], h: sizes[key][1]}, extra || {}))
        }
        add("parent-gate", ["tp", "tl", "pp", "desk"], {page: "gate"})
        add("parent-gate-holding", ["tp", "tl", "pp"], {page: "gate", holding: true})
        add("parent-dashboard", ["tp", "tl", "pp", "desk"], {page: "dashboard"})
        add("parent-settings", ["tp", "tl", "pp", "desk"], {page: "settings", countDown: true})
        add("parent-settings-more", ["tp", "tl", "pp"], {page: "settings", countDown: true, toEnd: true})
        add("parent-settings-german", ["tp", "pp"], {page: "settings", countDown: true, language: "de"})
        add("parent-about", ["tp", "tl", "pp", "desk"], {page: "about"})
        add("parent-licences", ["tp", "tl", "pp", "desk"], {page: "licences"})
        add("parent-reset", ["tp", "tl", "pp"], {page: "settings", toEnd: true, reset: true})
        add("parent-gate-night", ["tp"], {page: "gate", holding: true, night: true})
        add("parent-dashboard-night", ["tp", "pp"], {page: "dashboard", night: true})
        add("parent-settings-night", ["pp"], {page: "settings", night: true})
        add("parent-dashboard-hebrew", ["tp", "pp"], {page: "dashboard", language: "he"})
        add("parent-settings-hebrew", ["pp"], {page: "settings", language: "he"})
        add("parent-gate-text150", ["pp"], {page: "gate", scale: 1.5})
        add("parent-dashboard-text150", ["pp"], {page: "dashboard", scale: 1.5})
        add("parent-settings-text150", ["pp"], {page: "settings", scale: 1.5})
        add("parent-dashboard-empty", ["tp"], {page: "dashboard", empty: true})
        add("parent-gate-side", ["pp"], {page: "gate", w: 852, h: 393})
        return rows
    }
    function test_60_lagoon_parent(data) {
        if (data.empty) fixture.resetParentWithEmptyStore()
        fixture.useParentGoals(!data.empty)
        if (data.countDown) {
            parentController.setSetting("timer", "down")
            parentController.setSetting("timerLength", 5)
        }
        const language = data.language || "en"
        fixture.useLanguage(language)
        LagoonTheme.language = language
        LagoonTheme.rightToLeft = language === "he"
        LagoonTheme.colourScheme = data.night ? "dark" : "light"
        LagoonTheme.textScale = data.scale || 1.0
        LagoonTheme.reducedMotion = true
        testCase.width = data.w
        testCase.height = data.h
        const area = make(lagoonParentComponent,
                          { controller: parentController, rightToLeft: language === "he" }, data.w, data.h)
        if (data.page !== "gate") {
            parentController.unlockForAssistiveTechnology()
            area.show(data.page)
            wait(200)
            if (data.toEnd) area.current.toEnd()
            if (data.reset) area.current.ask("boards")
            shot(area, data.tag)
        } else if (data.holding) {
            const hold = allItems(area).find(item => item.objectName === "gateHoldTarget")
            wait(100)
            mousePress(hold, hold.width / 2, hold.height / 2)
            fixture.advance(1000)
            parentController.gateTick(parentController.now())
            shot(area, data.tag)
            mouseRelease(hold, hold.width / 2, hold.height / 2)
        } else {
            shot(area, data.tag)
        }
        parentController.lock()
        fixture.useLanguage("en")
        LagoonTheme.language = "en"
        LagoonTheme.rightToLeft = false
        LagoonTheme.colourScheme = "system"
        LagoonTheme.textScale = 1.0
        LagoonTheme.reducedMotion = false
        testCase.width = 1160
        testCase.height = 740
    }

    // The Lagoon scanner and real-board screens, as `lagoon-scan-*.png` and `lagoon-assist-*.png`: every
    // state at the design's sizes (tp, tl, pp, desk, and a phone on its side, pl), with some by night,
    // right to left and at 150% text. Motion is turned down so that each picture shows a state.
    Component { id: lagoonScanComponent; LagoonScanScreen { } }
    Component { id: lagoonAssistComponent; LagoonAssistScreen { } }

    function test_97_lagoon_scan_data() {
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

    function test_97_lagoon_scan(data) {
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
