// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Lagoon

// What the Solo Play suites have in common: a goal-word board driven through the screens, over the
// real GoalModel and the shipped children's lists (the `goals` fixture), with reduced motion, and the
// helpers to make a round, shake it, find its board and press its buttons. tst_lagoon_play.qml plays
// the game; tst_lagoon_play_fit.qml holds the screens to the shapes of the devices. They are two
// files so that neither is near the time a suite is allowed.
TestCase {
    id: testCase
    when: windowShown
    visible: true
    width: 834
    height: 1112

    Component { id: screenComponent; LagoonSoloScreen { } }
    SignalSpy { id: cueSpy; target: LagoonTheme; signalName: "cued" }
    // What the screen asked to be heard, for the suites that derive from this one.
    property alias cues: cueSpy

    function init() {
        fixture.reset()
        LagoonTheme.reducedMotion = true
        LagoonTheme.textScale = 1.0
        LagoonTheme.colourScheme = "light"
        LagoonTheme.rightToLeft = false
        LagoonTheme.language = "en"
        cueSpy.clear()
        testCase.width = 834
        testCase.height = 1112
    }

    function cleanupTestCase() {
        LagoonTheme.reducedMotion = false
        LagoonTheme.colourScheme = "system"
    }

    function allItems(root, found) {
        found = found || []
        found.push(root)
        const kids = root.children
        for (let i = 0; i < kids.length; ++i)
            allItems(kids[i], found)
        return found
    }
    // The visible item of that name: each page has its own bar.
    function item(root, name) {
        for (const each of allItems(root))
            if (each.objectName === name && each.visible)
                return each
        return null
    }
    function page(screen, name) {
        for (const each of allItems(screen))
            if (each.objectName === name)
                return each
        return null
    }
    function cued(kind) {
        for (let i = 0; i < cueSpy.count; ++i)
            if (cueSpy.signalArguments[i][0] === kind)
                return true
        return false
    }

    function make(seed, level, size, w, h) {
        testCase.width = w || 834
        testCase.height = h || 1112
        return show(goals.make(seed || 7, level || "starter", size || 3))
    }
    // A screen over that game.
    function show(game) {
        const screen = createTemporaryObject(screenComponent, testCase,
                                             { goal: game, width: testCase.width, height: testCase.height })
        verify(screen !== null)
        waitForRendering(screen)
        return { game: game, screen: screen }
    }
    function press(screen, name) {
        const control = item(screen, name)
        verify(control !== null, name + " is on the screen")
        tryVerify(() => control.enabled, 2000, name + " can be pressed")
        mouseClick(control)
    }
    // From the box to the playing screen, by the Shake button.
    function shake(round) {
        press(round.screen, "shakeButton")
        tryCompare(round.game, "state", "playing", 15000)
        const playView = page(round.screen, "playView")
        tryVerify(() => item(playView, "playBoard") !== null && item(playView, "playBoard").width > 100)
    }
    function boardOf(round) {
        return item(page(round.screen, "playView"), "playBoard")
    }
    function tap(round, index) {
        const die = boardOf(round).tileAt(index)
        mouseClick(die, die.width / 2, die.height / 2)
    }
    // A word, a tap a letter, then Done.
    function hand(round, path) {
        for (const index of path)
            tap(round, index)
        compare(round.game.path.length, path.length)
        press(round.screen, "doneButton")
    }
    function bubbleText(round) {
        return item(page(round.screen, "playView"), "playBubble").text
    }
    function panel(round) {
        return item(page(round.screen, "playView"), "playGoals")
    }
}
