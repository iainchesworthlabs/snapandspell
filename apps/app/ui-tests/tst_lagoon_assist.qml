// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell.Scan
import SnapAndSpell.Lagoon
import "SizeMatrix.js" as SizeMatrix

// The real board's play screen in Lagoon (apps/app/qml/scan/LagoonAssistScreen.qml), held to what
// tst_assist.qml holds the screen it replaces to: the board and its traced path, the words found
// and the empty list, the help, Clear and Done, New board, Back and the earlier boards; and to the
// design's own: what Pip says, a miss, a word found again, and the board that does not mirror.
// The model is the application's AssistModel over the fixture's test dictionary (SAT, SIT, PIN,
// NIP, TAP).
//
// TEST DATA: the board is SAT across the top and PIN below it, X for the rest.
TestCase {
    id: testCase
    name: "LagoonAssist"
    when: windowShown
    visible: true

    width: 1112
    height: 834

    Component { id: screenComponent; LagoonAssistScreen { } }

    SignalSpy { id: closedSpy; signalName: "closed" }
    SignalSpy { id: newBoardSpy; signalName: "newBoardRequested" }
    SignalSpy { id: cues; target: LagoonTheme; signalName: "cued" }

    readonly property var letters: ["S", "A", "T", "X", "P", "I", "N", "X",
                                    "X", "X", "X", "X", "X", "X", "X", "X"]

    function init() {
        failOnWarning(/.?/)
        fixture.reset()
        LagoonTheme.rightToLeft = false
        LagoonTheme.reducedMotion = true
        LagoonTheme.textScale = 1.0
        LagoonTheme.colourScheme = "light"
        cues.clear()
    }

    function cleanup() {
        LagoonTheme.rightToLeft = false
        LagoonTheme.reducedMotion = false
        LagoonTheme.textScale = 1.0
        LagoonTheme.colourScheme = "system"
    }

    function allItems(root, found) {
        found = found || []
        found.push(root)
        const kids = root.children
        for (let i = 0; i < kids.length; ++i) {
            allItems(kids[i], found)
        }
        return found
    }

    function shown(item) {
        for (let at = item; at; at = at.parent) {
            if (at.visible === false || at.opacity === 0) {
                return false
            }
        }
        return true
    }

    function buttonNamed(root, name) {
        const found = allItems(root).find(item => typeof item.clicked === "function" && shown(item)
                                          && (item.accessibleName === name || item.text === name))
        return found !== undefined ? found : null
    }

    function textsShown(root) {
        return allItems(root).filter(item => typeof item.text === "string" && item.text !== "" && shown(item))
                             .map(item => item.text)
    }

    function click(item) {
        mouseClick(item, item.width / 2, item.height / 2)
    }

    function screen(width, height, side, tiles) {
        testCase.width = width || 1112
        testCase.height = height || 834
        const across = side || 4
        verify(assistModel.begin(across, across, tiles || letters))
        const view = createTemporaryObject(screenComponent, testCase,
                                           { width: testCase.width, height: testCase.height,
                                             assist: assistModel })
        verify(view !== null)
        wait(150)
        return view
    }

    function board(view) {
        return allItems(view).find(item => item.markKind !== undefined && item.tileItem !== undefined)
    }

    function tile(view, index) {
        return allItems(view).filter(item => item.objectName === "assistTile")[index]
    }

    function chips(view) {
        return allItems(view).filter(item => item.objectName === "foundWord")
    }

    function bubble(view) {
        return allItems(view).find(item => item.tail !== undefined && item.maximumWidth !== undefined).text
    }

    function trace(indices) {
        for (const index of indices) {
            assistModel.tapTile(index)
        }
        assistModel.done()
    }

    // --- the board ------------------------------------------------------------
    function test_theBoardIsTheConfirmedOne() {
        const view = screen()
        const tilesShown = allItems(view).filter(item => item.objectName === "assistTile")
        compare(tilesShown.length, 16)
        compare(tilesShown[0].letter, "S")
        compare(tilesShown[5].letter, "I")
        compare(tilesShown[0].status, "idle")
    }

    function test_everyBoardSizeIsDrawnAndItsTilesCanBeTouched_data() {
        const rows = []
        for (const side of [3, 4, 5, 6]) {
            for (const window of [{w: 834, h: 1112}, {w: 1112, h: 834}, {w: 393, h: 852}, {w: 360, h: 640}]) {
                rows.push({tag: side + "x" + side + " in " + window.w + "x" + window.h,
                           side: side, w: window.w, h: window.h})
            }
        }
        return rows
    }

    function test_everyBoardSizeIsDrawnAndItsTilesCanBeTouched(data) {
        const many = []
        for (let i = 0; i < data.side * data.side; ++i) {
            many.push("X")
        }
        const view = screen(data.w, data.h, data.side, many)
        const tilesShown = allItems(view).filter(item => item.objectName === "assistTile")
        compare(tilesShown.length, data.side * data.side)
        for (const item of tilesShown) {
            verify(item.width >= LagoonTheme.targetMin - 0.5, "tile " + item.width)
            const at = item.mapToItem(view, 0, 0)
            verify(at.x >= 0 && at.x + item.width <= data.w, "across: " + at.x)
            verify(at.y >= 0 && at.y + item.height <= data.h, "down: " + at.y)
        }
    }

    function test_aDragAcrossTheTilesTracesAWord() {
        const view = screen()
        const s = tile(view, 0)
        const a = tile(view, 1)
        const t = tile(view, 2)
        mousePress(s, s.width / 2, s.height / 2)
        mouseMove(a, a.width / 2, a.height / 2)
        mouseMove(t, t.width / 2, t.height / 2)
        compare(assistModel.path.length, 3)
        compare([s.status, a.status, t.status], ["selected", "selected", "selected"])
        compare([s.order, a.order, t.order], [1, 2, 3])
        // Pip spells it as it grows.
        compare(bubble(view), "sat")
        mouseRelease(t, t.width / 2, t.height / 2)
        compare(assistModel.found.length, 1)
        compare(assistModel.path.length, 0)
    }

    function test_theKeyboardMakesAWord() {
        const view = screen()
        board(view).forceActiveFocus()
        keyClick(Qt.Key_Space)
        keyClick(Qt.Key_Right)
        keyClick(Qt.Key_Space)
        keyClick(Qt.Key_Right)
        keyClick(Qt.Key_Space)
        compare(assistModel.path.length, 3)
        keyClick(Qt.Key_Backspace)
        compare(assistModel.path.length, 2)
        keyClick(Qt.Key_Space)
        keyClick(Qt.Key_Return)
        compare(assistModel.found.length, 1)
    }

    // --- the words found -------------------------------------------------------
    function test_theWordListHasATitleAndAnEmptyState() {
        const view = screen()
        const texts = textsShown(view)
        verify(texts.indexOf(ScanWording.wordsFound) >= 0)
        verify(texts.indexOf(ScanWording.noWordsYet) >= 0)
        verify(texts.indexOf(ScanWording.noWordsHint) >= 0)
        compare(bubble(view), LagoonScanWording.pipAsk)
    }

    function test_aFoundWordIsListedAndItsTilesTurnMint() {
        const view = screen()
        trace([0, 1, 2])
        compare(chips(view).length, 1)
        compare(chips(view)[0].word, "sat")
        verify(chips(view)[0].height >= LagoonTheme.targetMin)
        compare(chips(view)[0].activeFocusOnTab, true)
        verify(textsShown(view).indexOf(ScanWording.noWordsYet) < 0)
        compare([0, 1, 2].map(i => tile(view, i).status), ["found", "found", "found"])
        compare(bubble(view), LagoonScanWording.pipFound)
        // The mark goes by itself.
        tryCompare(tile(view, 0), "status", "idle", 3000)
    }

    function test_aPressOnAFoundWordAsksForItToBeSaid() {
        const view = screen()
        trace([0, 1, 2])
        wait(50)
        cues.clear()
        click(chips(view)[0])
        compare(cues.count, 1)
        compare(cues.signalArguments[0][0], "speak")
        compare(cues.signalArguments[0][1], "sat")
    }

    function test_aWordFoundAgainWigglesItsPlaceAndMarksNoTile() {
        LagoonTheme.reducedMotion = false
        const view = screen()
        trace([0, 1, 2])
        tryCompare(tile(view, 0), "status", "idle", 3000)
        trace([0, 1, 2])
        compare(assistModel.found.length, 1)
        compare(tile(view, 0).status, "idle")
        compare(chips(view)[0].wiggling, true)
        compare(bubble(view), LagoonScanWording.pipAgain)
        tryCompare(chips(view)[0], "wiggling", false, 2000)
    }

    function test_notAWordIsMarkedWithoutASound() {
        const view = screen()
        cues.clear()
        trace([0, 4, 8])
        compare(assistModel.found.length, 0)
        compare([0, 4, 8].map(i => tile(view, i).status), ["wrong", "wrong", "wrong"])
        compare(bubble(view), LagoonScanWording.pipMiss)
        // Nothing asks for a sound but the word's length, which sets the next tile's note.
        for (let i = 0; i < cues.count; ++i) {
            compare(cues.signalArguments[i][0], "trace")
        }
        // The next word begins at once.
        assistModel.tapTile(1)
        compare(tile(view, 0).status, "idle")
    }

    // --- the help ----------------------------------------------------------------
    function test_theHelpLightsATile() {
        const view = screen()
        const help = buttonNamed(view, LagoonScanWording.helpMe)
        verify(help !== null)
        click(help)
        verify(assistModel.litTile >= 0)
        compare(tile(view, assistModel.litTile).status, "startHint")
        compare(bubble(view), LagoonScanWording.pipStart)
        verify(cues.signalArguments.some(args => args[0] === "hint"))
    }

    // --- Clear and Done ------------------------------------------------------------
    function test_clearAndDoneWaitForAPathAndDoWhatTheySay() {
        const view = screen()
        const clear = buttonNamed(view, ScanWording.clear)
        const done = buttonNamed(view, ScanWording.done)
        compare(clear.enabled, false)
        compare(done.enabled, false)
        compare(done.kind, "primary")
        assistModel.tapTile(0)
        assistModel.tapTile(1)
        assistModel.tapTile(2)
        compare(clear.enabled, true)
        click(done)
        compare(assistModel.found.length, 1)
        assistModel.tapTile(4)
        assistModel.tapTile(5)
        click(clear)
        compare(assistModel.path.length, 0)
        compare(assistModel.found.length, 1)
    }

    function test_theActionsAreInViewAtEveryShape_data() {
        return [
            {tag: "tablet portrait", w: 834, h: 1112},
            {tag: "tablet landscape", w: 1112, h: 834},
            {tag: "desktop", w: 1160, h: 740},
            {tag: "phone", w: 393, h: 852},
            {tag: "phone on its side", w: 844, h: 390},
            {tag: "small phone on its side", w: 667, h: 375}
        ]
    }

    function test_theActionsAreInViewAtEveryShape(data) {
        const view = screen(data.w, data.h)
        for (const name of [ScanWording.clear, ScanWording.done, LagoonScanWording.helpMe,
                            ScanWording.earlierBoards, ScanWording.newBoard, ScanWording.back]) {
            const button = buttonNamed(view, name)
            verify(button !== null, name)
            const at = button.mapToItem(view, 0, 0)
            verify(at.x >= 0 && at.x + button.width <= data.w + 0.5, name + " across " + at.x)
            verify(at.y >= 0 && at.y + button.height <= data.h + 0.5, name + " down " + at.y)
            verify(button.height >= LagoonTheme.targetMin && button.width >= LagoonTheme.targetMin, name)
        }
    }

    // --- the ways out ---------------------------------------------------------------
    function test_newBoardAsksForANewScan() {
        const view = screen()
        newBoardSpy.target = view
        newBoardSpy.clear()
        click(buttonNamed(view, ScanWording.newBoard))
        compare(newBoardSpy.count, 1)
    }

    function test_backLeavesTheBoardAndGoesBack() {
        const view = screen()
        closedSpy.target = view
        closedSpy.clear()
        click(buttonNamed(view, ScanWording.back))
        compare(closedSpy.count, 1)
    }

    // --- the earlier boards -----------------------------------------------------------
    function sheet(view) {
        return allItems(view).find(item => item.title === ScanWording.earlierBoards && item.open !== undefined
                                           && item.maxWidth !== undefined)
    }

    function test_anEmptyHistoryIsASheetThatSaysSo() {
        const view = screen()
        const earlier = sheet(view)
        compare(earlier.open, false)
        const button = buttonNamed(view, ScanWording.earlierBoards)
        click(button)
        compare(earlier.open, true)
        compare(earlier.mapToItem(view, 0, 0).y, 0)
        compare(earlier.height, view.height)
        // The sheet fades in.
        tryVerify(() => textsShown(view).indexOf(ScanWording.historyEmpty) >= 0, 5000)
        const texts = textsShown(view)
        verify(texts.indexOf(ScanWording.historyEmptyHint) >= 0)
        keyClick(Qt.Key_Escape)
        compare(earlier.open, false)
        closedSpy.target = view
        closedSpy.clear()
        click(button)
        view.back()
        compare(earlier.open, false)
        compare(closedSpy.count, 0)
    }

    function test_aBoardLeftIsInTheHistoryWithACaption() {
        verify(assistModel.begin(4, 4, letters))
        trace([0, 1, 2])
        assistModel.leave()
        compare(assistModel.history.length, 1)
        const view = screen()
        click(buttonNamed(view, ScanWording.earlierBoards))
        const caption = ScanWording.historyCaption(4, 1)
        tryVerify(() => textsShown(view).indexOf(caption) >= 0, 5000)
        verify(textsShown(view).indexOf(ScanWording.historyEmpty) < 0)
    }

    function test_theHistorySheetFitsEverySize_data() {
        return SizeMatrix.sizes.map(size => ({
            tag: size.w + "x" + size.h + " text " + Math.round(size.scale * 100) + "%",
            w: size.w, h: size.h, scale: size.scale
        }))
    }

    function test_theHistorySheetFitsEverySize(data) {
        LagoonTheme.textScale = data.scale
        verify(assistModel.begin(4, 4, letters))
        trace([0, 1, 2])
        assistModel.leave()
        const view = screen(data.w, data.h)
        const earlier = sheet(view)
        earlier.open = true
        wait(150)
        const found = SizeMatrix.audit(earlier, LagoonTheme.targetMin)
        compare(found.length, 0, found.join("\n"))
        earlier.open = false
    }

    // --- the way the screen lays out --------------------------------------------------
    function test_rightToLeftSwapsTheSidesAndNotTheBoard() {
        const left = screen(1112, 834)
        verify(left.boardX < left.panelX)
        left.destroy()
        LagoonTheme.rightToLeft = true
        const view = screen(1112, 834)
        verify(view.boardX > view.panelX)
        verify(tile(view, 1).parent.x > tile(view, 0).parent.x)
        const back = buttonNamed(view, ScanWording.back)
        verify(back.mapToItem(view, 0, 0).x > view.width / 2)
    }

    function test_aTallWindowPutsTheWordsOverTheBoard() {
        const view = screen(834, 1112)
        const list = allItems(view).find(item => item.wantedHeight !== undefined)
        verify(list.y + list.height <= board(view).y)
        verify(buttonNamed(view, ScanWording.done).mapToItem(view, 0, 0).y > view.height * 0.8)
    }
}
