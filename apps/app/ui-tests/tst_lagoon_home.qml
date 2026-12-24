// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Lagoon

// Home in Lagoon (apps/app/qml/home/LagoonHome.qml): the ways on, the level and the board size, the
// sizes of the targets at every shape of window, reduced motion and right to left.
TestCase {
    id: testCase
    name: "LagoonHome"
    when: windowShown
    visible: true
    width: 1200
    height: 1200

    Component { id: homeComponent; LagoonHome { controller: parentController } }
    // What Home reads of a GoalModel.
    Component {
        id: goalComponent
        QtObject {
            property string state: "box"
            property string level: "starter"
            property var levels: ["starter", "explorer", "open"]
            property int boardSize: 3
            property var sizes: [3, 4, 5, 6]
            property var calls: []
            function chooseSize(size) {
                calls.push("size " + size)
                if (state === "box")
                    boardSize = size
            }
            function again() {
                calls.push("again")
                state = "box"
            }
        }
    }

    SignalSpy { id: soloSpy; signalName: "soloRequested" }
    SignalSpy { id: parentSpy; signalName: "parentRequested" }
    SignalSpy { id: collectionSpy; signalName: "collectionRequested" }
    SignalSpy { id: boardsSpy; signalName: "boardsRequested" }

    function init() {
        failOnWarning(/.?/)
        fixture.reset()
        reset()
    }
    function cleanup() {
        reset()
    }
    function reset() {
        LagoonTheme.reducedMotion = false
        LagoonTheme.textScale = 1.0
        LagoonTheme.colourScheme = "light"
        LagoonTheme.language = "en"
        LagoonTheme.rightToLeft = false
    }

    function home(width, height, properties) {
        const goal = createTemporaryObject(goalComponent, testCase)
        const screen = createTemporaryObject(homeComponent, testCase,
                                             Object.assign({ width: width || 834, height: height || 1060, goal: goal },
                                                           properties || {}))
        verify(screen !== null)
        verify(waitForRendering(screen, 2000))
        // The page has finished sliding in.
        tryCompare(screen, "arrived", 1, 2000)
        return screen
    }
    function part(screen, name) {
        const item = findChild(screen, name)
        verify(item !== null, name)
        return item
    }
    function press(item) {
        mouseClick(item, item.width / 2, item.height / 2)
    }
    function spies(screen) {
        for (const spy of [soloSpy, parentSpy, collectionSpy, boardsSpy]) {
            spy.target = screen
            spy.clear()
        }
    }
    function counts() {
        return [soloSpy.count, parentSpy.count, collectionSpy.count, boardsSpy.count].join(" ")
    }
    function box(screen, item) {
        const at = item.mapToItem(screen, 0, 0)
        return { left: at.x, top: at.y, right: at.x + item.width, bottom: at.y + item.height }
    }

    // --- the ways on --------------------------------------------------------
    function test_eachWayOnAsksForItsScreen() {
        const screen = home()
        spies(screen)
        press(part(screen, "homePlay"))
        compare(counts(), "1 0 0 0")
        press(part(screen, "homeJewels"))
        compare(counts(), "1 0 1 0")
        press(part(screen, "homeBoards"))
        compare(counts(), "1 0 1 1")
        // The real board is behind the parent gate, as the parent area is.
        press(part(screen, "homeRealBoard"))
        compare(counts(), "1 1 1 1")
        press(part(screen, "homeGrownUps"))
        compare(counts(), "1 2 1 1")
    }

    function test_playHasTheKeyboardAndSpaceOpensIt() {
        const screen = home()
        spies(screen)
        screen.forceActiveFocus()
        tryCompare(part(screen, "homePlay"), "activeFocus", true)
        keyClick(Qt.Key_Space)
        compare(counts(), "1 0 0 0")
        keyClick(Qt.Key_Escape)
        keyClick(Qt.Key_Back)
        compare(counts(), "1 0 0 0")
    }

    function test_theControlsAreNamedByWhatTheySay() {
        const screen = home()
        compare(part(screen, "homePlay").accessibleName, "Play on my own")
        compare(part(screen, "homeGrownUps").accessibleName, "For grown-ups")
        compare(part(screen, "homeRealBoard").Accessible.name, "Play with a real board")
        compare(part(screen, "homeJewels").Accessible.name, "My jewels")
        compare(part(screen, "homeBoards").Accessible.name, "Earlier boards")
        compare(part(screen, "homeGreeting").text, "Hello! Do you want to play?")
    }

    // --- the level and the size ---------------------------------------------
    function test_theLevelIsShownAndCannotBePressed() {
        const screen = home()
        const chip = part(screen, "homeLevel")
        compare(chip.visible, true)
        compare(chip.title, "Starter")
        compare(chip.pebbles, 1)
        compare(chip.clicked, undefined)
        screen.goal.level = "explorer"
        compare(chip.title, "Explorer")
        compare(chip.pebbles, 2)
        screen.goal.level = "open"
        compare(chip.title, "Open")
        compare(chip.pebbles, 3)
    }

    function test_inAShortWindowTheLevelIsInTheBar() {
        const screen = home(750, 381)
        compare(part(screen, "homeLevel").visible, false)
        const chip = part(screen, "homeLevelInBar")
        compare(chip.visible, true)
        compare(chip.title, "Starter")
        verify(box(screen, chip).right <= box(screen, part(screen, "homeGrownUps")).left)
    }

    function test_aSizeIsChosenThroughTheModel() {
        const screen = home()
        const three = part(screen, "homeSize3")
        const five = part(screen, "homeSize5")
        compare(three.chosen, true)
        compare(five.chosen, false)
        press(five)
        compare(screen.goal.calls, ["size 5"])
        compare(five.chosen, true)
        compare(three.chosen, false)
        // The check mark says it without colour.
        compare(findChild(five, "tick").visible, true)
        compare(findChild(three, "tick").visible, false)
    }

    function test_aFinishedBoardIsPutAwayBeforeTheSizeChanges() {
        const screen = home()
        screen.goal.state = "resting"
        press(part(screen, "homeSize4"))
        compare(screen.goal.calls, ["again", "size 4"])
        compare(screen.goal.boardSize, 4)
    }

    function test_aBoardInPlayKeepsItsSize() {
        const screen = home()
        screen.goal.state = "playing"
        const four = part(screen, "homeSize4")
        compare(four.enabled, false)
        press(four)
        compare(screen.goal.calls, [])
    }

    function test_withNoModelThereIsNoLevelAndNoSize() {
        const screen = home(834, 1060, { goal: null })
        compare(part(screen, "homeLevel").visible, false)
        compare(findChild(screen, "homeSize3"), null)
        spies(screen)
        press(part(screen, "homePlay"))
        compare(counts(), "1 0 0 0")
    }

    function test_theSizeChoiceCanBeLeftOut() {
        const screen = home(834, 1060, { showSizeChoice: false })
        compare(findChild(screen, "homeSize3"), null)
        compare(part(screen, "homeLevel").visible, true)
    }

    // --- every shape of window ----------------------------------------------
    function test_shapes_data() {
        return [
            { tag: "phone", w: 393, h: 777, scale: 1.0 },
            { tag: "small phone", w: 360, h: 640, scale: 1.0 },
            { tag: "phone, large text", w: 393, h: 777, scale: 1.5 },
            { tag: "phone on its side", w: 750, h: 381, scale: 1.0 },
            { tag: "tablet", w: 834, h: 1064, scale: 1.0 },
            { tag: "tablet, large text", w: 834, h: 1064, scale: 1.5 },
            { tag: "tablet on its side", w: 1112, h: 790, scale: 1.0 },
            { tag: "desktop", w: 1160, h: 740, scale: 1.0 },
            { tag: "desktop, large text", w: 1160, h: 740, scale: 1.5 },
            { tag: "least desktop window", w: 900, h: 620, scale: 1.0 },
            { tag: "very large window", w: 1200, h: 1200, scale: 1.0 }
        ]
    }

    function test_shapes(data) {
        for (const rtl of [false, true]) {
            LagoonTheme.rightToLeft = rtl
            LagoonTheme.textScale = data.scale
            const screen = home(data.w, data.h)
            const where = data.tag + (rtl ? ", right to left" : "")

            const play = part(screen, "homePlay")
            const atPlay = box(screen, play)
            verify(atPlay.top >= 0 && atPlay.bottom <= screen.height + 0.5,
                   where + ": Play is in view without scrolling, it ends at " + atPlay.bottom)
            verify(play.height >= (screen.small ? LagoonTheme.targetPrimaryCompact : LagoonTheme.targetPrimary),
                   where + ": Play is " + play.height + " high")
            for (const size of [3, 4, 5, 6]) {
                const option = part(screen, "homeSize" + size)
                verify(option.height >= LagoonTheme.targetChild, where + ": a size is " + option.height + " high")
                verify(option.width >= LagoonTheme.targetMin, where + ": a size is " + option.width + " wide")
            }
            const grownUps = part(screen, "homeGrownUps")
            verify(grownUps.width >= LagoonTheme.targetMin && grownUps.height >= LagoonTheme.targetMin, where)

            // Nothing runs off the sides, and no card lies on another.
            const cards = ["homePlayCard", "homeJewels", "homeBoards", "homeRealBoard"].map(n => part(screen, n))
            const boxes = cards.map(c => box(screen, c))
            for (let i = 0; i < cards.length; ++i) {
                const a = boxes[i]
                verify(a.left >= -0.5 && a.right <= screen.width + 0.5,
                       where + ": " + cards[i].objectName + " is across the screen")
                if (i > 0)
                    verify(cards[i].height >= LagoonTheme.targetChild || screen.low, where + ": " + cards[i].objectName)
                verify(cards[i].height >= LagoonTheme.targetMin, where + ": " + cards[i].objectName)
                for (let j = i + 1; j < cards.length; ++j) {
                    const b = boxes[j]
                    verify(a.right <= b.left + 0.5 || b.right <= a.left + 0.5
                           || a.bottom <= b.top + 0.5 || b.bottom <= a.top + 0.5,
                           where + ": " + cards[i].objectName + " lies on " + cards[j].objectName)
                }
            }
            screen.destroy()
        }
    }

    // At the design's own sizes the whole page is in view.
    function test_theDesignSizesDoNotScroll_data() {
        return [
            { tag: "phone", w: 393, h: 777 },
            { tag: "tablet", w: 834, h: 1064 },
            { tag: "tablet on its side", w: 1112, h: 790 },
            { tag: "desktop", w: 1160, h: 740 }
        ]
    }
    function test_theDesignSizesDoNotScroll(data) {
        const screen = home(data.w, data.h)
        const scroller = part(screen, "homeScroller")
        tryVerify(() => scroller.contentHeight <= scroller.height + 1, 1000,
                  "the page is " + scroller.contentHeight + " in " + scroller.height)
    }

    // --- right to left ------------------------------------------------------
    function test_rightToLeftSwapsTheSides() {
        const screen = home(1112, 790)
        const card = part(screen, "homePlayCard")
        const jewels = part(screen, "homeJewels")
        const grownUps = part(screen, "homeGrownUps")
        const pip = part(screen, "homePip")
        const chest = part(screen, "homeChest")
        verify(box(screen, card).left < box(screen, jewels).left)
        verify(box(screen, grownUps).left > screen.width / 2)
        verify(box(screen, pip).left < box(screen, chest).left)

        LagoonTheme.rightToLeft = true
        tryVerify(() => box(screen, card).left > box(screen, jewels).left, 1000)
        tryVerify(() => box(screen, grownUps).right < screen.width / 2, 1000)
        tryVerify(() => box(screen, pip).left > box(screen, chest).left, 1000)
        // The box is a picture of dice and is never mirrored.
        compare(chest.mirror, false)
    }

    // --- motion -------------------------------------------------------------
    function test_thePageSlidesInFromTheTrailingEdge() {
        const screen = createTemporaryObject(homeComponent, testCase, { width: 834, height: 1060 })
        compare(screen.entering, true)
        verify(screen.slide > 0)
        tryCompare(screen, "arrived", 1, 2000)
        // Where the animation ends, to the rounding of a real number (it has been 0.000033 off 0).
        verify(Math.abs(screen.slide) < 0.001, "the page has arrived: it is " + screen.slide + " from home")

        LagoonTheme.rightToLeft = true
        const mirrored = createTemporaryObject(homeComponent, testCase, { width: 834, height: 1060 })
        verify(mirrored.slide < 0)
    }

    function test_pipSaysHelloThenBreathes() {
        const screen = home(834, 1060, { greetHold: 400 })
        const pip = part(screen, "homePip")
        tryCompare(pip, "pose", "idle", 2000)
        tryCompare(pip, "breathing", true, 3000)
    }

    function test_reducedMotionOnlyFadesAndPipStandsStill() {
        LagoonTheme.reducedMotion = true
        const screen = createTemporaryObject(homeComponent, testCase, { width: 834, height: 1060, greetHold: 50 })
        compare(screen.slide, 0)
        tryCompare(screen, "arrived", 1, 1000)
        const pip = part(screen, "homePip")
        wait(100)
        compare(pip.face, "happy")
        compare(pip.breathing, false)

        // A press still works, and the button has sunk or risen at once.
        spies(screen)
        press(part(screen, "homePlay"))
        compare(counts(), "1 0 0 0")
    }

    // --- large text on a phone ----------------------------------------------
    function test_aPhoneAtLargeTextKeepsPipAndDropsTheBox() {
        LagoonTheme.textScale = 1.5
        const screen = home(393, 777)
        compare(part(screen, "homeChest").visible, false)
        compare(part(screen, "homePip").visible, true)
    }
}
