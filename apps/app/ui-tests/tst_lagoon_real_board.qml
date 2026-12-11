// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Scan
import SnapAndSpell.Lagoon
import "SizeMatrix.js" as SizeMatrix

// The real board played with goal words (apps/app/qml/scan/LagoonRealBoardScreen.qml): the
// confirmed board of the fixture's AssistModel, played by a GoalModel over the shipped children's
// lists (the `goals` fixture), through Solo Play's own screens.
//
// TEST DATA: CAT, DOG and PIG are the rows of the board.
TestCase {
    id: testCase
    name: "LagoonRealBoard"
    when: windowShown
    visible: true
    width: 834
    height: 1112

    Component { id: screenComponent; LagoonRealBoardScreen { } }
    SignalSpy { id: closed; signalName: "closed" }
    SignalSpy { id: newBoards; signalName: "newBoardRequested" }

    readonly property var letters: ["C", "A", "T", "D", "O", "G", "P", "I", "G"]
    readonly property var noWords: ["X", "X", "X", "X", "X", "X", "X", "X", "X"]

    function init() {
        failOnWarning(/.?/)
        fixture.reset()
        LagoonTheme.reducedMotion = true
        LagoonTheme.textScale = 1.0
        LagoonTheme.colourScheme = "light"
        LagoonTheme.rightToLeft = false
        LagoonTheme.language = "en"
        testCase.width = 834
        testCase.height = 1112
    }

    function cleanupTestCase() {
        LagoonTheme.reducedMotion = false
        LagoonTheme.rightToLeft = false
        LagoonTheme.textScale = 1.0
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
    function item(root, name) {
        for (const each of allItems(root))
            if (each.objectName === name && each.visible)
                return each
        return null
    }
    function click(target) {
        verify(target !== null)
        mouseClick(target, target.width / 2, target.height / 2)
    }

    function show(tiles, game, w, h) {
        testCase.width = w || 834
        testCase.height = h || 1112
        verify(assistModel.begin(3, 3, tiles))
        const goal = game || goals.make(7, "starter", 3)
        const screen = createTemporaryObject(screenComponent, testCase,
                                             { assist: assistModel, goal: goal,
                                               width: testCase.width, height: testCase.height })
        verify(screen !== null)
        waitForRendering(screen)
        return { game: goal, screen: screen }
    }

    function trace(game, path) {
        for (const index of path)
            game.tapTile(index)
        game.done()
    }

    function bubble(screen) {
        return item(screen, "playBubble").text
    }

    function test_theBoardHasASlotForEachWordItHolds() {
        const play = show(letters)
        compare(play.game.state, "playing")
        compare(Array.from(play.game.tiles), letters)
        compare(play.game.targetCount, 3)
        compare(item(play.screen, "playGoals").slotCount, 3)
        compare(bubble(play.screen), LagoonPlayWording.boardHides(3))
        // The earlier boards are in the bar, where the grown-ups' button is on a made board.
        verify(item(play.screen, "boardsButton") !== null)
        verify(item(play.screen, "grownUpsButton") === null)
    }

    function test_aGoalWordFillsItsSlotAndFoundAgainIsSaid() {
        const play = show(letters)
        const answer = goals.answersOn(play.game)[0]
        trace(play.game, answer.path)
        compare(play.game.foundCount, 1)
        tryCompare(item(play.screen, "playGoals"), "shownCount", 1)
        const slot = item(play.screen, "playGoals").slotAt(0)
        compare(slot.word, answer.word)
        trace(play.game, answer.path)
        compare(play.game.foundCount, 1)
        compare(bubble(play.screen), LagoonPlayWording.foundBefore)
        verify(slot.wiggling)
    }

    function test_theLastWordClearsTheBoardAndOffersANewOne() {
        const play = show(letters)
        for (const answer of goals.answersOn(play.game))
            trace(play.game, answer.path)
        tryCompare(play.game, "state", "resting", 8000)
        tryVerify(() => item(play.screen, "playAgainButton") !== null)
        const again = item(play.screen, "playAgainButton")
        compare(again.text, ScanWording.newBoard)
        newBoards.target = play.screen
        newBoards.clear()
        tryVerify(() => again.mapToItem(play.screen, 0, 0).y < play.screen.height)
        wait(400)
        click(again)
        compare(newBoards.count, 1)
        compare(play.game.state, "box")
    }

    function test_aBoardWithNoListWordSaysSoAndTakesAnyWord() {
        const play = show(noWords)
        compare(play.game.targetCount, 0)
        compare(bubble(play.screen), LagoonPlayWording.noHiddenWords)
        compare(item(play.screen, "playGoals").open, true)
    }

    function test_backKeepsTheBoardForNextTime() {
        const first = show(letters)
        trace(first.game, goals.answersOn(first.game)[0].path)
        closed.target = first.screen
        closed.clear()
        click(item(first.screen, "backButton"))
        compare(closed.count, 1)
        first.screen.destroy()
        const second = show(letters, first.game)
        compare(second.game.foundCount, 1)
        tryCompare(item(second.screen, "playGoals"), "shownCount", 1)
    }

    function test_theAssistantsOwnRoundIsNotRecorded() {
        show(letters)
        assistModel.leave()
        verify(assistModel.begin(3, 3, letters))
        compare(assistModel.history.length, 0)
    }

    function test_theEarlierBoardsOpenAndCloseWithBack() {
        const play = show(letters)
        click(item(play.screen, "boardsButton"))
        tryVerify(() => item(play.screen, "realHistory") !== null && item(play.screen, "realHistory").open)
        closed.target = play.screen
        closed.clear()
        play.screen.back()
        compare(closed.count, 0)
    }

    // The matrix's sizes and the other phones on their side.
    function shapes() {
        return SizeMatrix.sizes.concat([{w: 736, h: 414, scale: 1.0}, {w: 812, h: 375, scale: 1.0},
                                        {w: 932, h: 430, scale: 1.0}]).map(size => ({
            tag: size.w + "x" + size.h + " text " + Math.round(size.scale * 100) + "%",
            w: size.w, h: size.h, scale: size.scale
        }))
    }
    function box(screen, target) {
        const at = target.mapToItem(screen, 0, 0)
        return {x: at.x, y: at.y, w: target.width, h: target.height}
    }
    function inside(screen, data, name) {
        const target = item(screen, name)
        verify(target !== null, name)
        const at = box(screen, target)
        verify(at.x >= -0.5 && at.x + at.w <= data.w + 0.5, name + " across " + at.x)
        verify(at.y >= -0.5 && at.y + at.h <= data.h + 0.5, name + " down " + at.y + " + " + at.h)
        return at
    }
    function apart(screen, names) {
        for (let i = 0; i < names.length; ++i) {
            for (let j = i + 1; j < names.length; ++j) {
                const a = box(screen, item(screen, names[i]))
                const b = box(screen, item(screen, names[j]))
                const over = a.x < b.x + b.w - 0.5 && b.x < a.x + a.w - 0.5
                           && a.y < b.y + b.h - 0.5 && b.y < a.y + a.h - 0.5
                verify(!over, names[i] + " lies on " + names[j])
            }
        }
    }

    function test_thePlayingScreenFits_data() {
        return shapes()
    }

    function test_thePlayingScreenFits(data) {
        LagoonTheme.textScale = data.scale
        const play = show(letters, null, data.w, data.h)
        wait(150)
        const names = ["backButton", "finishButton", "boardsButton", "helpButton", "clearButton",
                       "doneButton", "playBoard", "playGoals", "playBubble"]
        for (const name of names) {
            const at = inside(play.screen, data, name)
            if (name.endsWith("Button"))
                verify(at.w >= 48 && at.h >= 48, name + " is " + at.w + "x" + at.h)
        }
        apart(play.screen, names)
        // Tiles a child can put a finger on.
        verify(item(play.screen, "playBoard").width / 3 >= 48, "board " + item(play.screen, "playBoard").width)
    }

    // The board's touch reaches beyond its tray; it must not take the foot of the bar's buttons.
    function test_theWholeOfBackCanBePressed_data() {
        return shapes()
    }

    function test_theWholeOfBackCanBePressed(data) {
        LagoonTheme.textScale = data.scale
        const play = show(letters, null, data.w, data.h)
        wait(150)
        closed.target = play.screen
        closed.clear()
        const back = item(play.screen, "backButton")
        mouseClick(back, back.width / 2, back.height - 3)
        compare(closed.count, 1)
    }

    // On a phone a slot is drawn lower than a finger needs, and is still that tall to press.
    function test_aWordSlotIsTallEnoughToPress_data() {
        return shapes()
    }

    function test_aWordSlotIsTallEnoughToPress(data) {
        LagoonTheme.textScale = data.scale
        const play = show(letters, null, data.w, data.h)
        wait(150)
        const asks = allItems(play.screen).filter(each => each.objectName === "slotAsk" && each.visible)
        verify(asks.length >= 3)
        for (const ask of asks)
            verify(ask.height >= 44, "a slot is " + ask.height + " to press")
        // And nothing written beside the slots is cut short.
        const words = allItems(item(play.screen, "playGoals")).filter(
            each => each.visible && each.text === LagoonPlayWording.bonusWords)
        for (const label of words)
            verify(!label.truncated, "'" + label.text + "' is cut short")
    }

    function test_theSummaryFits_data() {
        return shapes()
    }

    function test_theSummaryFits(data) {
        LagoonTheme.textScale = data.scale
        const play = show(letters, null, data.w, data.h)
        for (const answer of goals.answersOn(play.game))
            trace(play.game, answer.path)
        tryCompare(play.game, "state", "resting", 8000)
        tryVerify(() => item(play.screen, "playAgainButton") !== null)
        wait(600)
        const names = ["backButton", "playAgainButton", "homeButton", "summaryBubble"]
        for (const name of names)
            inside(play.screen, data, name)
        apart(play.screen, names)
    }
}
