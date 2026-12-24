// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell.Scan
import SnapAndSpell.Lagoon
import "SizeMatrix.js" as SizeMatrix

// Mode A's way in, in Lagoon (apps/app/qml/scan/LagoonScanScreen.qml and LagoonCheckScreen.qml),
// held to what tst_scan.qml holds the screens it replaces to: the no-camera screen and its retry,
// the refused and broken camera's words, the live view and Capture, the reading notice, the typed
// board, every board size, a correction through the letter picker, Turn, "Start over" and "Scan
// again", the stepper, "Start playing" and its question about ringed tiles, and the way back.
TestCase {
    id: testCase
    name: "LagoonScan"
    when: windowShown
    visible: true

    width: 900
    height: 700

    Component { id: screenComponent; LagoonScanScreen { } }

    SignalSpy { id: playSpy; signalName: "playRequested" }
    SignalSpy { id: closedSpy; signalName: "closed" }

    function init() {
        failOnWarning(/.?/)
        fixture.reset()
        LagoonTheme.rightToLeft = false
        LagoonTheme.reducedMotion = true
        LagoonTheme.textScale = 1.0
        LagoonTheme.colourScheme = "light"
        testCase.width = 900
        testCase.height = 700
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

    // Shown to a person: itself and everything above it.
    function shown(item) {
        for (let at = item; at; at = at.parent) {
            if (at.visible === false || at.opacity === 0) {
                return false
            }
        }
        return true
    }

    function buttonNamed(root, name) {
        const named = allItems(root).filter(item => typeof item.clicked === "function"
                                            && (item.accessibleName === name || item.text === name))
        const visible = named.find(item => shown(item))
        return visible !== undefined ? visible : null
    }

    function textsShown(root) {
        return allItems(root).filter(item => typeof item.text === "string" && item.text !== "" && shown(item))
                             .map(item => item.text)
    }

    function click(item) {
        mouseClick(item, item.width / 2, item.height / 2)
    }

    // A button in a sheet, once the sheet has faded in: how long that takes is the machine's.
    function clickWhenShown(root, name) {
        tryVerify(() => buttonNamed(root, name) !== null, 5000, name)
        wait(100)
        click(buttonNamed(root, name))
    }

    function screen(width, height) {
        testCase.width = width || 900
        testCase.height = height || 700
        const view = createTemporaryObject(screenComponent, testCase,
                                           { width: testCase.width, height: testCase.height,
                                             scan: scanModel, assist: assistModel })
        verify(view !== null)
        return view
    }

    function itemNamed(root, objectName) {
        return allItems(root).find(item => item.objectName === objectName)
    }

    function checkScreen(root) {
        return allItems(root).find(item => item.picked !== undefined && item.boardRows !== undefined)
    }

    function tiles(root) {
        return allItems(root).filter(item => typeof item.row === "number" && typeof item.column === "number"
                                             && item.activeFocusOnTab === true)
    }

    function tileAt(root, row, column) {
        return tiles(root).find(cell => cell.row === row && cell.column === column)
    }

    function waitForTiles(root) {
        wait(100)
        tryVerify(() => {
            const first = tileAt(root, 0, 0)
            const next = tileAt(root, 0, 1)
            const below = tileAt(root, 1, 0)
            return first !== undefined && next !== undefined && below !== undefined
                   && next.x > first.x && next.y === first.y && below.y > first.y
        })
    }

    function sheetTitled(root, title) {
        return allItems(root).find(item => item.title === title && item.maxWidth !== undefined
                                           && item.open !== undefined)
    }

    function fill(letter) {
        for (let index = 0; index < scanModel.rows * scanModel.columns; ++index) {
            scanModel.setTile(index, letter)
        }
    }

    // --- scan.ready with no camera ------------------------------------------
    function test_readySaysThereIsNoCamera() {
        const view = screen()
        tryCompare(scanModel, "cameraProblem", "unavailable")
        const texts = textsShown(view)
        verify(texts.indexOf(ScanWording.noCamera) >= 0)
        verify(texts.indexOf(ScanWording.cameraAbsent) >= 0)
        verify(shown(itemNamed(view, "noCameraPicture")))
        verify(buttonNamed(view, ScanWording.capture) === null)
        // The typed board is the way on, and the main action.
        const type = buttonNamed(view, ScanWording.typeBoard)
        verify(type !== null)
        compare(type.kind, "primary")
        verify(type.height >= LagoonTheme.targetPrimary)
        const retry = buttonNamed(view, ScanWording.tryCameraAgain)
        verify(retry !== null)
        click(retry)
        compare(scanModel.state, "ready")
        compare(scanModel.cameraProblem, "unavailable")
        verify(textsShown(view).indexOf(ScanWording.cameraAbsent) >= 0)
        compare(view.previewShown, false)
    }

    function test_eachCameraProblemHasItsHeadline() {
        compare(LagoonScanWording.cameraHeadline("no_camera"), ScanWording.noCamera)
        compare(LagoonScanWording.cameraHeadline("unavailable"), ScanWording.noCamera)
        compare(LagoonScanWording.cameraHeadline("permission"), LagoonScanWording.cameraRefusedTitle)
        compare(LagoonScanWording.cameraHeadline("permission_denied"), LagoonScanWording.cameraRefusedTitle)
        compare(LagoonScanWording.cameraHeadline("failed"), LagoonScanWording.cameraBrokenTitle)
    }

    // --- a camera the person refused ----------------------------------------
    function refusedScreen(width, height, behindGate) {
        fixture.useRefusedCamera()
        const view = screen(width, height)
        view.behindGate = behindGate
        tryCompare(scanModel, "cameraProblem", "permission")
        wait(50)
        return view
    }

    function test_aRefusedCameraOffersAGrownUpTheSettings() {
        const view = refusedScreen(900, 700, true)
        verify(textsShown(view).indexOf(ScanWording.cameraRefused) >= 0)
        const settings = buttonNamed(view, LagoonScanWording.openSettings)
        verify(settings !== null)
        // The typed board stays the main action.
        compare(buttonNamed(view, ScanWording.typeBoard).kind, "primary")
        compare(settings.kind, "secondary")
        click(settings)
        compare(fixture.settingsOpened(), 1)

        // Back without a change, the screen is as it was.
        fixture.returnFromSettings(false)
        compare(scanModel.cameraProblem, "permission")
        verify(buttonNamed(view, LagoonScanWording.openSettings) !== null)
    }

    function test_theCameraStartsWhenItWasAllowedInTheSettings() {
        if (!fixture.mediaBackendAvailable) {
            skip("Qt Multimedia has no backend on this machine")
        }
        const view = refusedScreen(900, 700, true)
        click(buttonNamed(view, LagoonScanWording.openSettings))
        fixture.returnFromSettings(true)
        compare(scanModel.cameraCapturing, true)
        verify(buttonNamed(view, LagoonScanWording.openSettings) === null)
        verify(buttonNamed(view, ScanWording.capture) !== null)
    }

    function test_theSettingsAreNotOfferedToAChildOrForAnotherProblem() {
        // Reached without the gate ("New board"): nothing on the screen leaves the app.
        const child = refusedScreen(900, 700, false)
        verify(buttonNamed(child, LagoonScanWording.openSettings) === null)
        verify(buttonNamed(child, ScanWording.tryCameraAgain) !== null)
        child.destroy()

        fixture.reset()
        const none = screen()
        none.behindGate = true
        compare(scanModel.cameraProblem, "unavailable")
        verify(buttonNamed(none, LagoonScanWording.openSettings) === null)
    }

    function test_theSettingsButtonFitsEveryWindow_data() {
        const rows = []
        for (const size of [{w: 834, h: 1112}, {w: 1112, h: 834}, {w: 393, h: 852}, {w: 852, h: 393},
                            {w: 360, h: 640}, {w: 667, h: 375}]) {
            for (const scale of [1.0, 1.5, 2.0]) {
                for (const language of ["en", "de", "he"]) {
                    rows.push({tag: size.w + "x" + size.h + " at " + scale + " " + language,
                               w: size.w, h: size.h, scale: scale, language: language})
                }
            }
        }
        return rows
    }

    function test_theSettingsButtonFitsEveryWindow(data) {
        fixture.useLanguage(data.language)
        LagoonTheme.rightToLeft = data.language === "he"
        LagoonTheme.textScale = data.scale
        const view = refusedScreen(data.w, data.h, true)
        const names = [ScanWording.typeBoard, LagoonScanWording.openSettings]
        // A phone on its side at big text has room for two buttons.
        if (data.h >= 500 || data.scale < 1.3) {
            names.push(ScanWording.tryCameraAgain)
        }
        const buttons = names.map(name => buttonNamed(view, name))
        const boxes = buttons.map(button => {
            verify(button !== null)
            verify(button.height >= LagoonTheme.targetMin - 0.5, "tall enough: " + button.height)
            const at = button.mapToItem(view, 0, 0)
            verify(at.x >= 0 && at.x + button.width <= data.w, "across: " + at.x)
            verify(at.y >= 0 && at.y + button.height <= data.h, "down: " + at.y)
            return {x: at.x, y: at.y, w: button.width, h: button.height}
        })
        for (let i = 0; i < boxes.length; ++i) {
            for (let j = i + 1; j < boxes.length; ++j) {
                const a = boxes[i], b = boxes[j]
                verify(a.x + a.w <= b.x || b.x + b.w <= a.x || a.y + a.h <= b.y || b.y + b.h <= a.y,
                       "buttons " + i + " and " + j + " are apart")
            }
        }
        // The sentence that says why keeps room to be read (it scrolls where it does not fit), or
        // at least the room it has without the button: the smallest phone at 200% has little.
        const words = itemNamed(view, "noCameraWords")
        const withSettings = words.height
        view.behindGate = false
        wait(50)
        verify(withSettings >= Math.min(40, words.height), "words: " + withSettings + " of " + words.height)
        fixture.useLanguage("en")
    }

    // --- scan.ready with a camera -------------------------------------------
    function test_aRunningCameraShowsThePreviewAndOffersCapture() {
        if (!fixture.mediaBackendAvailable) {
            skip("Qt Multimedia has no backend on this machine")
        }
        fixture.useCamera()
        const view = screen()
        tryCompare(scanModel, "cameraAvailable", true)
        compare(scanModel.cameraCapturing, true)
        compare(view.previewShown, true)
        verify(allItems(view).some(item => item.objectName === "cameraPreview"))
        const capture = buttonNamed(view, ScanWording.capture)
        verify(capture !== null)
        compare(capture.kind, "primary")
        const type = buttonNamed(view, ScanWording.typeBoard)
        compare(type.kind, "secondary")
        verify(textsShown(view).indexOf(ScanWording.readyTitle) >= 0)
        verify(textsShown(view).indexOf(ScanWording.cameraAbsent) < 0)
        verify(!shown(itemNamed(view, "readingNotice")))

        // Capture asks for a frame, and until it is read the screen says so. Called on the model, so
        // that the state is looked at before the fake camera's frame has been read.
        scanModel.capture()
        compare(scanModel.state, "reading")
        verify(shown(itemNamed(view, "readingNotice")))
        verify(textsShown(view).indexOf(ScanWording.reading) >= 0)
        verify(buttonNamed(view, ScanWording.capture) === null)
        verify(buttonNamed(view, ScanWording.typeBoard) === null)
        // The way back from reading is to the frame.
        view.back()
        compare(scanModel.state, "ready")
        verify(!shown(itemNamed(view, "readingNotice")))

    }

    function test_aReadThatFailsIsSaidAboveTheButtons() {
        if (!fixture.mediaBackendAvailable) {
            skip("Qt Multimedia has no backend on this machine")
        }
        fixture.useCamera()
        const view = screen()
        tryCompare(scanModel, "cameraAvailable", true)
        // The fake camera runs out of frames: a first capture is dropped, and the next gets none.
        scanModel.capture()
        scanModel.readAgain()
        scanModel.capture()
        // The screen's patience is four seconds.
        tryCompare(scanModel, "state", "ready", 8000)
        verify(scanModel.readProblem !== "")
        verify(shown(itemNamed(view, "readProblemNotice")))
        verify(textsShown(view).indexOf(ScanWording.readAgainMessage) >= 0)
        verify(buttonNamed(view, ScanWording.capture) !== null)
    }

    function test_aPhoneOnItsSideHasCaptureInViewBesideTheFrame() {
        if (!fixture.mediaBackendAvailable) {
            skip("Qt Multimedia has no backend on this machine")
        }
        fixture.useCamera()
        const view = screen(844, 390)
        tryCompare(scanModel, "cameraAvailable", true)
        wait(100)
        const capture = buttonNamed(view, ScanWording.capture)
        const at = capture.mapToItem(view, 0, 0)
        verify(at.y >= 0 && at.y + capture.height <= view.height, "Capture is in view: " + at.y)
        const frame = allItems(view).find(item => item.guideLength !== undefined)
        verify(frame.mapToItem(view, 0, 0).x + frame.width <= at.x + 0.5, "the frame is beside Capture")
        verify(frame.height >= 96)
    }

    function test_theFrameHasFourCornerGuides() {
        const view = screen()
        compare(allItems(view).filter(item => item.objectName === "frameCorner").length, 4)
    }

    // --- scan.ready -> scan.check -------------------------------------------
    function test_typingABoardOpensTheCheckScreen() {
        const view = screen()
        click(buttonNamed(view, ScanWording.typeBoard))

        compare(view.scanState, "check")
        compare(scanModel.rows, 4)
        compare(scanModel.draftFromCamera, false)
        waitForTiles(view)
        const texts = textsShown(view)
        verify(texts.indexOf(ScanWording.checkTitle) >= 0)
        verify(texts.indexOf(ScanWording.startOver) >= 0)
        verify(texts.indexOf(ScanWording.scanAgain) < 0)
        verify(texts.indexOf(ScanWording.startPlaying) >= 0)
        verify(buttonNamed(view, ScanWording.turn) === null)
        verify(texts.indexOf(ScanWording.doubtfulHint) < 0)
    }

    function test_aBlankTypedBoardSaysWhatToDoAndCannotStart() {
        const view = screen()
        scanModel.typeBoard()
        waitForTiles(view)
        verify(textsShown(view).indexOf(ScanWording.typedHint) >= 0)
        const yes = buttonNamed(view, ScanWording.startPlaying)
        compare(yes.enabled, false)

        scanModel.setTile(0, "A")
        verify(textsShown(view).indexOf(ScanWording.typedHint) < 0)
        verify(textsShown(view).indexOf(ScanWording.incomplete) >= 0)
        compare(yes.enabled, false)

        fill("A")
        compare(yes.enabled, true)
        verify(textsShown(view).indexOf(ScanWording.typedReady) >= 0)
    }

    // --- the board sizes ------------------------------------------------------
    function sizeChoice(root) {
        return allItems(root).find(item => item.options !== undefined && item.current !== undefined)
    }

    function test_theSizesOfferedAreTheGamesAndASizeTheReaderCountedIsShown() {
        const view = screen()
        scanModel.typeBoard()
        waitForTiles(view)
        const group = sizeChoice(view)
        compare(group.options.map(option => option.value), [3, 4, 5, 6])
        compare(group.current, 4)
        verify(scanModel.resize(7, 7))
        wait(50)
        compare(group.options.map(option => option.value), [3, 4, 5, 6, 7])
        compare(group.current, 7)
    }

    function test_everyBoardSizeIsDrawnAndItsTilesCanBeTouched_data() {
        const rows = []
        for (const size of [3, 4, 5, 6]) {
            for (const window of [{w: 834, h: 1112}, {w: 1112, h: 834}, {w: 393, h: 852}]) {
                rows.push({tag: size + "x" + size + " in " + window.w + "x" + window.h,
                           side: size, w: window.w, h: window.h})
            }
        }
        return rows
    }

    function test_everyBoardSizeIsDrawnAndItsTilesCanBeTouched(data) {
        const view = screen(data.w, data.h)
        scanModel.typeBoard()
        wait(100)
        click(buttonNamed(view, ScanWording.sizeChoice(data.side)))
        compare(scanModel.rows, data.side)
        compare(scanModel.columns, data.side)
        waitForTiles(view)
        tryCompare(testCase, "width", data.w)
        const cells = tiles(view)
        compare(cells.length, data.side * data.side)
        for (const cell of cells) {
            verify(cell.width >= LagoonTheme.targetMin - 0.5, "tile " + cell.width)
            const at = cell.mapToItem(view, 0, 0)
            verify(at.x >= 0 && at.x + cell.width <= data.w, "across: " + at.x)
            verify(at.y >= 0 && at.y + cell.height <= data.h, "down: " + at.y)
        }
    }

    // --- the secondary action -------------------------------------------------
    function test_typedBoardsStartOverOnAFreshTypedBoard() {
        const view = screen()
        scanModel.typeBoard()
        scanModel.setTile(0, "A")
        waitForTiles(view)
        click(buttonNamed(view, ScanWording.startOver))
        compare(scanModel.state, "check")
        compare(scanModel.letters[0], "")
        compare(scanModel.draftFromCamera, false)
    }

    function test_scanAgainReturnsACameraBoardToTheFrame() {
        verify(fixture.readDoubtfulBoard())
        const view = screen()
        waitForTiles(view)
        verify(buttonNamed(view, ScanWording.startOver) === null)
        verify(buttonNamed(view, ScanWording.turn) !== null)
        click(buttonNamed(view, ScanWording.scanAgain))
        compare(scanModel.state, "ready")
        compare(scanModel.rows, 0)
        compare(view.scanState, "ready")
    }

    function test_turnTurnsTheBoard() {
        verify(fixture.readDoubtfulBoard())
        const before = scanModel.letters.slice()
        const view = screen()
        waitForTiles(view)
        click(buttonNamed(view, ScanWording.turn))
        // A quarter turn of a 2x2: the bottom left comes to the top left.
        compare(scanModel.letters[0], before[2])
        compare(scanModel.letters[1], before[0])
    }

    function test_theActionsAreOneStartPlayingAndASecondary_data() {
        return [
            {tag: "tablet portrait", w: 834, h: 1112, beside: false},
            {tag: "tablet landscape", w: 1112, h: 834, beside: true},
            {tag: "phone", w: 393, h: 852, beside: false},
            {tag: "phone on its side", w: 844, h: 390, beside: true}
        ]
    }

    function test_theActionsAreOneStartPlayingAndASecondary(data) {
        const view = screen(data.w, data.h)
        scanModel.typeBoard()
        waitForTiles(view)
        const primary = buttonNamed(view, ScanWording.startPlaying)
        const secondary = buttonNamed(view, ScanWording.startOver)
        compare(primary.kind, "primary")
        compare(secondary.kind, "secondary")
        verify(primary.height >= LagoonTheme.targetPrimaryCompact)
        verify(secondary.height >= LagoonTheme.targetChild)
        for (const button of [primary, secondary]) {
            const at = button.mapToItem(view, 0, 0)
            verify(at.x >= 0 && at.x + button.width <= view.width)
            verify(at.y >= 0 && at.y + button.height <= view.height, "in view: " + at.y)
        }
        const first = tileAt(view, 0, 0)
        if (data.beside) {
            // The board is on the leading side, the actions beside it.
            verify(first.mapToItem(view, 0, 0).x < primary.mapToItem(view, 0, 0).x)
        } else {
            verify(first.mapToItem(view, 0, 0).y < primary.mapToItem(view, 0, 0).y)
        }
    }

    function test_rightToLeftMirrorsTheScreenAndNotTheBoard() {
        LagoonTheme.rightToLeft = true
        const view = screen(1112, 834)
        compare(view.mirrored, true)
        scanModel.typeBoard()
        waitForTiles(view)
        const primary = buttonNamed(view, ScanWording.startPlaying)
        // The actions are on the left, the board on the right, its letters still left to right.
        verify(primary.mapToItem(view, 0, 0).x + primary.width < view.width / 2)
        verify(tileAt(view, 0, 0).mapToItem(view, 0, 0).x > primary.mapToItem(view, 0, 0).x + primary.width)
        verify(tileAt(view, 0, 1).x > tileAt(view, 0, 0).x)
        const back = buttonNamed(view, ScanWording.back)
        verify(back.mapToItem(view, 0, 0).x > view.width / 2)
    }

    // --- the stepper ---------------------------------------------------------
    function test_theStepperMovesWithTheStep() {
        const view = screen()
        compare(view.step, 1)
        const badges = allItems(view).filter(item => item.objectName === "stepBadge")
        compare(badges.length, 3)
        compare(badges.map(badge => badge.status), ["current", "ahead", "ahead"])
        const texts = textsShown(view)
        verify(texts.indexOf(ScanWording.stepPlace) >= 0)
        verify(texts.indexOf(ScanWording.stepCheck) >= 0)
        verify(texts.indexOf(ScanWording.stepPlay) >= 0)

        scanModel.typeBoard()
        compare(view.step, 2)
        compare(badges.map(badge => badge.status), ["done", "current", "ahead"])
    }

    // --- the letter picker ---------------------------------------------------
    function waitForLetters(root) {
        wait(100)
        tryVerify(() => {
            const a = buttonNamed(root, "A")
            const b = buttonNamed(root, "B")
            return a !== null && b !== null && b.x > a.x && b.y === a.y
        })
    }

    function test_aCorrectionSetsTheTilesLetter() {
        const view = screen()
        scanModel.typeBoard()
        waitForTiles(view)
        const check = checkScreen(view)
        compare(tiles(view).length, 16)
        click(tileAt(view, 0, 0))
        compare(check.picked, 0)
        waitForLetters(view)
        click(buttonNamed(view, "A"))
        compare(scanModel.letters[0], "A")
        compare(check.picked, -1)
    }

    function test_theLetterPickerIsASheetOverTheWholeScreen() {
        const view = screen(834, 1112)
        scanModel.typeBoard()
        scanModel.setTile(0, "O")
        waitForTiles(view)
        const check = checkScreen(view)
        const sheet = sheetTitled(view, ScanWording.pickerTitle)
        compare(sheet.open, false)
        click(tileAt(view, 0, 0))
        compare(sheet.open, true)
        compare(sheet.mapToItem(view, 0, 0).y, 0)
        compare(sheet.height, view.height)
        waitForLetters(view)
        // The tile's own letter is marked.
        compare(buttonNamed(view, "O").on, true)
        compare(buttonNamed(view, "A").on, false)
        const use = buttonNamed(view, ScanWording.useLetters)
        compare(use.enabled, false)
        verify(use.mapToItem(view, 0, 0).y + use.height <= view.height)
        keyClick(Qt.Key_Escape)
        compare(check.picked, -1)
        compare(sheet.open, false)
        compare(scanModel.letters[0], "O")
    }

    function test_quAndOtherLettersCanBeUsed() {
        const view = screen()
        scanModel.typeBoard()
        waitForTiles(view)
        click(tileAt(view, 0, 0))
        waitForLetters(view)
        click(buttonNamed(view, ScanWording.pickerQu))
        compare(scanModel.letters[0], "QU")

        click(tileAt(view, 0, 1))
        waitForLetters(view)
        const field = allItems(view).find(item => item.maximumLength === 3)
        field.text = "TH"
        click(buttonNamed(view, ScanWording.useLetters))
        compare(scanModel.letters[1], "TH")
        compare(checkScreen(view).picked, -1)
    }

    function test_theLettersFieldTakesLettersAndStartsEmptyForEachTile() {
        const view = screen()
        scanModel.typeBoard()
        waitForTiles(view)
        click(tileAt(view, 0, 0))
        waitForLetters(view)
        const field = allItems(view).find(item => item.maximumLength === 3)
        field.forceActiveFocus()
        for (const key of [Qt.Key_T, Qt.Key_4, Qt.Key_H])
            keyClick(key)
        compare(field.text.toUpperCase(), "TH")
        keyClick(Qt.Key_Escape)
        compare(checkScreen(view).picked, -1)
        compare(scanModel.letters[0], "")

        click(tileAt(view, 0, 1))
        compare(field.text, "")
    }

    function test_aDoubtfulTileIsRingedAndCanBeSettled() {
        verify(fixture.readDoubtfulBoard())
        compare(scanModel.doubtful.length, 3)
        const view = screen()
        waitForTiles(view)
        const ringed = allItems(view).filter(item => item.status === "doubtful" && item.letter !== undefined)
        compare(ringed.length, 3)
        verify(textsShown(view).indexOf(ScanWording.doubtfulHint) >= 0)

        const check = checkScreen(view)
        click(tileAt(view, 0, 1))
        compare(check.picked, 1)
        waitForLetters(view)
        compare(scanModel.alternatives(1).length, 1)
        // The reader's other thought comes first.
        click(buttonNamed(view, "O"))
        compare(scanModel.letters[1], "O")
        compare(scanModel.doubtful.length, 2)
    }

    // --- Start playing -------------------------------------------------------
    function test_startPlayingWaitsForAWholeBoard() {
        const view = screen()
        playSpy.target = view
        playSpy.clear()
        scanModel.typeBoard()
        scanModel.setTile(0, "A")
        waitForTiles(view)
        const yes = buttonNamed(view, ScanWording.startPlaying)
        compare(yes.enabled, false)
        click(yes)
        compare(playSpy.count, 0)
        compare(assistModel.active, false)
    }

    function test_startPlayingAsksBeforeItPlaysRingedTiles() {
        verify(fixture.readDoubtfulBoard())
        scanModel.setTile(2, "E")
        compare(scanModel.complete, true)
        const view = screen()
        playSpy.target = view
        playSpy.clear()
        waitForTiles(view)
        const check = checkScreen(view)
        const yes = buttonNamed(view, ScanWording.startPlaying)
        click(yes)
        compare(check.askingRinged, true)
        compare(playSpy.count, 0)
        const question = sheetTitled(view, ScanWording.ringedTitle)
        compare(question.open, true)
        compare(question.mapToItem(view, 0, 0).y, 0)

        clickWhenShown(view, ScanWording.checkThem)
        compare(question.open, false)
        compare(playSpy.count, 0)

        click(yes)
        compare(question.open, true)
        keyClick(Qt.Key_Escape)
        compare(question.open, false)
        compare(playSpy.count, 0)

        click(yes)
        clickWhenShown(view, ScanWording.playAnyway)
        compare(check.askingRinged, false)
        verify(playSpy.count === 1 || check.problem === "noGame")
    }

    function test_startPlayingHandsTheConfirmedBoardToTheAssistant() {
        const view = screen()
        playSpy.target = view
        playSpy.clear()
        scanModel.typeBoard()
        fill("A")
        waitForTiles(view)
        click(buttonNamed(view, ScanWording.startPlaying))
        compare(checkScreen(view).askingRinged, false)
        compare(playSpy.count, 1)
        verify(assistModel.active)
        compare(assistModel.rows, 4)
        compare(assistModel.tiles.length, 16)
        compare(assistModel.tiles[0], "A")
    }

    // --- the way back ---------------------------------------------------------
    function test_backFromTheCheckScreenReturnsToTheFrame() {
        const view = screen()
        closedSpy.target = view
        closedSpy.clear()
        scanModel.typeBoard()
        click(buttonNamed(view, ScanWording.back))
        compare(scanModel.state, "ready")
        compare(scanModel.rows, 0)
        compare(closedSpy.count, 0)
    }

    // The system back comes in as the screen's back(): a sheet goes, and the board under it stays.
    function test_backClosesASheetBeforeItLeavesTheBoard() {
        const view = screen()
        scanModel.typeBoard()
        scanModel.setTile(0, "O")
        waitForTiles(view)
        const check = checkScreen(view)
        click(tileAt(view, 0, 0))
        compare(check.picked, 0)
        view.back()
        compare(check.picked, -1)
        compare(scanModel.state, "check")
        compare(scanModel.letters[0], "O")

        check.askingRinged = true
        view.back()
        compare(check.askingRinged, false)
        compare(scanModel.state, "check")
        view.back()
        compare(scanModel.state, "ready")
    }

    function test_theWayBackLeavesModeAFromTheReadyScreen() {
        const view = screen()
        closedSpy.target = view
        closedSpy.clear()
        click(buttonNamed(view, ScanWording.back))
        compare(closedSpy.count, 1)
        compare(scanModel.state, "ready")
    }

    // --- the sheets at every size ---------------------------------------------
    function test_theSheetsFitEverySize_data() {
        return SizeMatrix.sizes.map(size => ({
            tag: size.w + "x" + size.h + " text " + Math.round(size.scale * 100) + "%",
            w: size.w, h: size.h, scale: size.scale
        }))
    }

    function test_theSheetsFitEverySize(data) {
        LagoonTheme.textScale = data.scale
        verify(fixture.readDoubtfulBoard())
        const view = screen(data.w, data.h)
        const check = checkScreen(view)
        wait(100)

        check.picked = 1
        wait(150)
        const picker = sheetTitled(view, ScanWording.pickerTitle)
        compare(picker.open, true)
        let found = SizeMatrix.audit(picker, LagoonTheme.targetMin)
        compare(found.length, 0, "picker: " + found.join("\n"))
        check.picked = -1

        check.askingRinged = true
        wait(150)
        const question = sheetTitled(view, ScanWording.ringedTitle)
        found = SizeMatrix.audit(question, LagoonTheme.targetMin)
        compare(found.length, 0, "question: " + found.join("\n"))
        check.askingRinged = false
    }
}
