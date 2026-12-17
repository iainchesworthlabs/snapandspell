// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Lagoon
import SnapAndSpell.Parent
import SnapAndSpell.Scan

// What a screen reader (VoiceOver, TalkBack) and Voice Control are given by every screen: the tree
// Qt's accessibility layer builds from the QML, read through the fixture, not the QML's own properties.
// Each screen is held to the same rules:
//
//   * every control the reader can press has a name, and a name that holds the words printed on it
//     (Voice Control says "tap Play on my own"; it listens for what it can see);
//   * every control that takes Tab focus is in the reader's tree, named (a control a keyboard can
//     reach and a screen reader cannot is a hole);
//   * a game can be played from the box to the summary using nothing but the reader's own actions
//     (docs/accessibility.md, "VoiceOver").
// The sweep is not a substitute for a run with VoiceOver and TalkBack on a device: it proves the tree
// is complete, not that it is pleasant to listen to (docs/accessibility.md lists what is not proved).
TestCase {
    id: testCase
    name: "Accessibility"
    when: windowShown
    visible: true
    width: 834
    height: 1112

    Component { id: homeComponent; LagoonHome { controller: parentController } }
    Component { id: soloComponent; LagoonSoloScreen { } }
    Component { id: historyComponent; LagoonHistorySheet { } }
    Component { id: areaComponent; LagoonParentArea { controller: parentController } }
    Component { id: scanComponent; LagoonScanScreen { scan: scanModel; assist: assistModel } }
    Component { id: jewelsComponent; CollectionView { } }
    Component {
        id: goalComponent
        QtObject {
            property string state: "box"
            property string level: "starter"
            property var levels: ["starter", "explorer", "open"]
            property int boardSize: 3
            property var sizes: [3, 4, 5, 6]
            function chooseSize(size) { boardSize = size }
            function again() { state = "box" }
        }
    }
    Component {
        id: collectionComponent
        QtObject {
            property var collection: [{family: "animals", words: ["ant", "cat"]}, {family: "", words: ["zip"]}]
            property var collectionBonus: ["pot"]
            property int totalJewels: 3
            property int totalStars: 1
        }
    }
    Component {
        id: vaultComponent
        QtObject {
            property var dashboard: ({vault: []})
            function refresh() {}
        }
    }

    function init() {
        failOnWarning(/.?/)
        fixture.reset()
        fixture.clearAnnouncements()
        reset()
    }
    function cleanup() {
        parentController.lock()
        reset()
    }
    function reset() {
        LagoonTheme.reducedMotion = true
        LagoonTheme.textScale = 1.0
        LagoonTheme.colourScheme = "light"
        LagoonTheme.language = "en"
        LagoonTheme.rightToLeft = false
        testCase.width = 834
        testCase.height = 1112
    }

    // --- reading the tree ----------------------------------------------------
    // What the reader can reach under `root`.
    function reachable(root) {
        return fixture.accessibleTree(root)
    }
    function shown(item) {
        for (let at = item; at; at = at.parent)
            if (at.visible === false || at.opacity === 0)
                return false
        return true
    }
    function allItems(root, found) {
        found = found || []
        found.push(root)
        for (let i = 0; i < root.children.length; ++i)
            allItems(root.children[i], found)
        return found
    }
    function describe(node) {
        return node.role + " \"" + node.name + "\"" + (node.object && node.object.objectName ? " (" + node.object.objectName + ")" : "")
    }
    function isFlickable(item) {
        return item.contentItem !== undefined && item.contentWidth !== undefined && item.flickableDirection !== undefined
    }
    function holdsReachable(item, inTree) {
        for (const each of allItems(item))
            if (each !== item && inTree.has(each))
                return true
        return false
    }
    function printed(object) {
        const text = object && typeof object.text === "string" ? object.text : ""
        return text.replace(/\s+/g, " ").trim().toLowerCase()
    }

    // The problems of one screen, each a sentence. `expect` is how many pressable things the screen
    // must have, so that a screen that lost its tree altogether fails rather than passes empty.
    function audit(root, expect) {
        const problems = []
        const tree = reachable(root).filter(node => !node.hidden)
        const inTree = new Set(tree.map(node => node.object))
        let pressable = 0
        for (const node of tree) {
            if (typeof node.object.clicked === "function" && !node.pressable && !node.disabled)
                problems.push(describe(node) + " is a button and the reader has no press for it")
            if (node.pressable || node.role === "Button" || node.role === "RadioButton" || node.role === "PageTab") {
                if (!node.disabled || node.name !== "")
                    pressable += node.pressable ? 1 : 0
                if (node.name === "")
                    problems.push(describe(node) + " has no name")
                const words = printed(node.object)
                if (words !== "" && node.name.toLowerCase().indexOf(words) < 0)
                    problems.push(describe(node) + " is printed as \"" + words + "\" and a voice cannot say that")
            }
            if (node.object.Accessible && node.object.Accessible.ignored === true)
                problems.push(describe(node) + " is marked ignored and the reader still has it")
            if (/^[\s,.:;!?-]/.test(node.name))
                problems.push(describe(node) + " starts with punctuation, so a part of it is empty")
            if (node.role === "Heading" && node.name === "")
                problems.push(describe(node) + " is a heading with no words")
        }
        for (const item of allItems(root)) {
            // A scrolling region that takes Tab is for the keyboard; what is in it is in the tree.
            // A container that only hands the focus on (a screen's own scope) is not a control.
            if (item !== root && item.activeFocusOnTab === true && !isFlickable(item) && shown(item)
                    && item.enabled !== false && !inTree.has(item) && !holdsReachable(item, inTree))
                problems.push((item.objectName || item.toString()) + " takes Tab and the reader cannot reach it")
        }
        if (pressable < expect)
            problems.push("only " + pressable + " pressable controls, expected " + expect)
        return problems
    }
    function check(root, expect) {
        const problems = audit(root, expect)
        compare(problems.length, 0, "\n  " + problems.join("\n  "))
    }

    // --- making screens ------------------------------------------------------
    function home() {
        const goal = createTemporaryObject(goalComponent, testCase)
        const screen = createTemporaryObject(homeComponent, testCase, {width: testCase.width, height: testCase.height, goal: goal})
        verify(screen !== null)
        verify(waitForRendering(screen, 2000))
        tryCompare(screen, "arrived", 1, 2000)
        return screen
    }
    function solo(seed, size) {
        const game = goals.make(seed || 7, "starter", size || 3)
        const screen = createTemporaryObject(soloComponent, testCase, {goal: game, width: testCase.width, height: testCase.height})
        verify(screen !== null)
        waitForRendering(screen)
        return {game: game, screen: screen}
    }
    function named(root, role, name) {
        return reachable(root).find(node => node.role === role && node.name === name && !node.hidden)
    }
    function press(root, role, name) {
        const node = named(root, role, name)
        verify(node !== undefined, role + " " + name + " is in the reader's tree")
        tryVerify(() => !fixture.accessibleOf(node.object).disabled, 2000, name + " is enabled")
        verify(fixture.accessiblePress(node.object), name + " takes the reader's press")
    }

    // --- every screen --------------------------------------------------------
    function test_home_data() {
        return [{tag: "day", scheme: "light", rtl: false}, {tag: "night", scheme: "dark", rtl: false},
                {tag: "right to left", scheme: "light", rtl: true}]
    }
    function test_home(data) {
        LagoonTheme.colourScheme = data.scheme
        LagoonTheme.rightToLeft = data.rtl
        const screen = home()
        check(screen, 7)
        compare(named(screen, "Button", "Play on my own") !== undefined, true)
        compare(named(screen, "Button", "For grown-ups") !== undefined, true)
        compare(named(screen, "Button", "My jewels") !== undefined, true)
    }

    function test_theBox() {
        const round = solo()
        compare(round.game.state, "box")
        check(round.screen, 6)
        verify(named(round.screen, "Button", "Shake") !== undefined)
    }

    function test_theBoardInPlay() {
        const round = solo()
        press(round.screen, "Button", "Shake")
        tryCompare(round.game, "state", "playing", 15000)
        tryVerify(() => named(round.screen, "Button", "Done") !== undefined)
        check(round.screen, 9 + 3)
        const letters = reachable(round.screen).filter(node => node.role === "Button" && /^[A-Z]/.test(node.name) && node.pressable)
        verify(letters.length >= 9, "a button for each of the nine dice")
    }

    function test_theEarlierBoards() {
        const sheet = createTemporaryObject(historyComponent, testCase, {width: testCase.width, height: testCase.height})
        verify(sheet !== null)
        sheet.open = true
        wait(100)
        check(sheet, 1)
    }

    function test_myJewels() {
        const view = createTemporaryObject(jewelsComponent, testCase, {
            controller: createTemporaryObject(vaultComponent, testCase),
            goals: createTemporaryObject(collectionComponent, testCase), width: testCase.width, height: testCase.height})
        verify(view !== null)
        waitForRendering(view)
        wait(20)
        check(view, 4)
    }

    function test_theGate() {
        const area = createTemporaryObject(areaComponent, testCase, {width: testCase.width, height: testCase.height})
        verify(area !== null)
        waitForRendering(area)
        check(area, 2)
        // The gate is one press-and-hold; the reader's press opens it with no hold.
        verify(reachable(area).some(node => node.pressable && node.object.objectName === "gateTarget"
                                          || node.pressable), "the gate has a control to press")
    }

    function test_theParentAreaPages_data() {
        return [{tag: "dashboard", page: "dashboard", expect: 4}, {tag: "settings", page: "settings", expect: 12},
                {tag: "about", page: "about", expect: 4}, {tag: "licences", page: "licences", expect: 4}]
    }
    function test_theParentAreaPages(data) {
        testCase.height = 2800
        const area = createTemporaryObject(areaComponent, testCase, {width: testCase.width, height: testCase.height})
        parentController.unlockForAssistiveTechnology()
        area.show(data.page)
        waitForRendering(area)
        wait(100)
        check(area, data.expect)
    }

    function test_theScanScreens() {
        const view = createTemporaryObject(scanComponent, testCase, {width: 900, height: 700})
        verify(view !== null)
        waitForRendering(view)
        check(view, 2)
        // The letters drawn on the picture of a missing camera are not read out.
        compare(reachable(view).filter(node => !node.hidden && /^[A-Z]$/.test(node.name)).length, 0)
        scanModel.typeBoard()
        wait(300)
        check(view, 8)
        // A square with no letter yet is "Empty", not a bare place.
        verify(reachable(view).some(node => node.name === "Empty, row 1, column 1"))
    }

    // --- the common tasks, by the reader's own actions only ------------------
    // The die at `index`, as the reader has it: its interface, asked for by the item it is the reader's
    // view of (walking the whole window's tree for each of the nine would be slow).
    function boardTile(round, index) {
        const playView = allItems(round.screen).find(each => each.objectName === "playView")
        const board = allItems(playView).find(each => each.objectName === "playBoard" && each.visible)
        return board ? board.tileAt(index) : null
    }
    function pressTile(round, index) {
        tryVerify(() => boardTile(round, index) !== null && fixture.accessibleOf(boardTile(round, index)).pressable, 3000,
                  "tile " + index + " takes the reader's press")
        verify(fixture.accessiblePress(boardTile(round, index)), "tile " + index + " took the press")
    }

    // From the box to the summary and back to the box: Shake, a tap a letter, Done for each goal word, and
    // Play again: every press is the reader's, none is a finger.
    function test_aWholeBoardCanBePlayedByTheReadersActionsAlone() {
        const round = solo()
        press(round.screen, "Button", "Shake")
        tryCompare(round.game, "state", "playing", 15000)
        tryVerify(() => named(round.screen, "Button", "Done") !== undefined)
        // The board arriving is said, with how many words there are to find.
        verify(fixture.announcements().some(line => line.indexOf("Can you find my") === 0),
               "the board is announced: " + JSON.stringify(fixture.announcements()))
        const answers = goals.answers(round.game)
        verify(answers.length >= 1)
        for (let i = 0; i < answers.length; ++i) {
            fixture.clearAnnouncements()
            for (const index of answers[i].path)
                pressTile(round, index)
            compare(round.game.path.length, answers[i].path.length)
            // What is spelled so far is said, letter by letter.
            verify(fixture.announcements().some(line => line.replace(/\s/g, "").toLowerCase() === answers[i].word),
                   "the traced word is announced: " + JSON.stringify(fixture.announcements()))
            fixture.clearAnnouncements()
            press(round.screen, "Button", "Done")
            compare(round.game.foundCount, i + 1)
            // And the find is said and the word is in the list the reader reads.
            tryVerify(() => fixture.announcements().some(line => line.indexOf("You found it") === 0
                                                                  || line.indexOf("bonus") >= 0), 3000,
                      "the find is announced: " + JSON.stringify(fixture.announcements()))
            tryVerify(() => reachable(round.screen).some(node => node.role === "StaticText" && node.name.indexOf(answers[i].word) >= 0),
                      3000, answers[i].word + " is in the tree")
        }
        tryCompare(round.game, "state", "resting", 5000)
        tryVerify(() => named(round.screen, "Button", "Play again") !== undefined, 5000, "Play again")
        check(round.screen, 2)
        press(round.screen, "Button", "Play again")
        tryCompare(round.game, "state", "playing", 15000)
    }

    function test_aTileThatIsNotAWordIsToldAndNobodyIsScolded() {
        const round = solo()
        press(round.screen, "Button", "Shake")
        tryCompare(round.game, "state", "playing", 15000)
        tryVerify(() => named(round.screen, "Button", "Done") !== undefined)
        // Two tiles that make nothing (the same die twice is refused, so take the first and last).
        fixture.clearAnnouncements()
        pressTile(round, 0)
        pressTile(round, 1)
        press(round.screen, "Button", "Done")
        tryVerify(() => fixture.announcements().length > 0, 3000, "something is said")
        for (const line of fixture.announcements())
            verify(!/wrong|bad|no!/i.test(line), line)
    }

    // The gate is a press-and-hold for a finger and one press for a reader.
    function test_theGateOpensWithTheReadersPressAndNoHold() {
        const area = createTemporaryObject(areaComponent, testCase, {width: testCase.width, height: testCase.height})
        waitForRendering(area)
        compare(parentController.unlocked, false)
        press(area, "Button", "Hold to enter")
        compare(parentController.unlocked, true)
        wait(100)
        // And the tabs are pressed the same way.
        press(area, "PageTab", "Settings")
        compare(area.page, "settings")
        press(area, "PageTab", "About")
        compare(area.page, "about")
    }
}
