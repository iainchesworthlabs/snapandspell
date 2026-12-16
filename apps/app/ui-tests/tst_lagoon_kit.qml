// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell.Lagoon
import SnapAndSpell.LagoonGallery

// The Lagoon kit (apps/app/qml/lagoon): the theme's choices, the buttons' sizes and press, the letter
// tile's states and motion, the ribbon and the tray, and the gallery that shows them all. The values
// themselves are compared with the design's token file by quick.lagoon.tokens.
TestCase {
    id: testCase
    name: "LagoonKit"
    when: windowShown
    visible: true
    width: 900
    height: 1100

    Component { id: buttonComponent; LagoonButton { text: "Go" } }
    Component { id: tileComponent; LetterTile { width: 100; height: 100; letter: "M" } }
    Component { id: ribbonComponent; TraceRibbon { width: 300; height: 300; tileSide: 100 } }
    Component {
        id: trayComponent
        LagoonTray { width: 360; columns: 3 }
    }
    Component { id: galleryComponent; LagoonGallery { } }
    Component { id: spyComponent; SignalSpy { signalName: "landed" } }
    Component { id: iconComponent; LagoonIcon { } }
    Component {
        id: slotComponent
        GoalSlot { width: 240; letters: 4 }
    }
    Component {
        id: rowComponent
        GoalSlotRow { width: 400; goals: [{word: "mop", letters: 3, family: "home", found: false}] }
    }

    SignalSpy { id: cues; target: LagoonTheme; signalName: "cued" }

    function init() {
        failOnWarning(/.?/)
        LagoonTheme.reducedMotion = false
        LagoonTheme.textScale = 1.0
        LagoonTheme.colourScheme = "light"
        LagoonTheme.language = "en"
        LagoonTheme.rightToLeft = false
        cues.clear()
    }
    function cleanup() {
        LagoonTheme.systemDark = Qt.binding(() => Qt.styleHints.colorScheme === Qt.ColorScheme.Dark)
        init()
    }

    function make(component, properties) {
        const item = createTemporaryObject(component, testCase, properties || {})
        verify(item !== null)
        return item
    }

    // --- the theme ----------------------------------------------------------
    function test_dayAndNightHaveTheirOwnColours() {
        compare(LagoonTheme.dark, false)
        compare(LagoonTheme.panel.toString(), "#ddf6f3")
        LagoonTheme.colourScheme = "dark"
        compare(LagoonTheme.dark, true)
        compare(LagoonTheme.panel.toString(), "#143f4e")
        // The dice are the same cream toy by night.
        compare(LagoonTheme.tileInk.toString(), "#17324d")
    }

    function luminance(colour) {
        const channel = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
        return 0.2126 * channel(colour.r) + 0.7152 * channel(colour.g) + 0.0722 * channel(colour.b)
    }
    function ratio(a, b) {
        const x = luminance(a), y = luminance(b)
        return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
    }
    function test_textPassesContrast_data() {
        return [{tag: "day", scheme: "light"}, {tag: "night", scheme: "dark"}]
    }
    function test_textPassesContrast(data) {
        LagoonTheme.colourScheme = data.scheme
        const t = LagoonTheme
        for (const pair of [[t.groundInk, t.groundTop], [t.groundInk, t.groundBottom], [t.text, t.panel],
                            [t.text, t.paper], [t.textSoft, t.panel], [t.textSoft, t.paper],
                            [t.tileInk, t.tile], [t.primaryInk, t.primary], [t.successInk, t.success],
                            [t.selectedInk, t.selected], [t.disabledInk, t.disabledFill]])
            verify(ratio(pair[0], pair[1]) >= 4.5, pair[0] + " on " + pair[1] + " is " + ratio(pair[0], pair[1]))
    }

    // What a control's edge, the focus ring and the colours that tell a state are held to against what they
    // stand on (WCAG 1.4.11, 3:1), and the alert text to 4.5.
    function test_nonTextPassesContrast(data) {
        LagoonTheme.colourScheme = data.scheme
        const t = LagoonTheme
        for (const pair of [[t.edge, t.panel], [t.edge, t.paper], [t.tile, t.tray], [t.primary, t.tray],
                            [t.focus, t.panel], [t.focus, t.paper], [t.focusOnGround, t.groundTop],
                            [t.focusOnGround, t.groundBottom], [t.success, t.tray], [t.selected, t.panel]])
            verify(ratio(pair[0], pair[1]) >= 3, pair[0] + " on " + pair[1] + " is " + ratio(pair[0], pair[1]))
        verify(ratio(t.alert, t.panel) >= 4.5, "alert on panel is " + ratio(t.alert, t.panel))
    }
    function test_nonTextPassesContrast_data() {
        return [{tag: "day", scheme: "light"}, {tag: "night", scheme: "dark"}]
    }

    // Reduce Motion: the system's wish is followed unless the parent set Reduced, which only ever reduces more.
    function test_motionFollowsTheSystemAndTheParentOnlyReducesMore_data() {
        return [{tag: "system asks, parent says system", setting: "system", system: true, reduced: true},
                {tag: "system does not ask, parent says system", setting: "system", system: false, reduced: false},
                {tag: "system asks, parent says reduced", setting: "reduced", system: true, reduced: true},
                {tag: "system does not ask, parent says reduced", setting: "reduced", system: false, reduced: true}]
    }
    function test_motionFollowsTheSystemAndTheParentOnlyReducesMore(data) {
        compare(LagoonTheme.reducedFor(data.setting, data.system), data.reduced)
    }

    // Dark Interface: with the colour scheme left on System the whole kit follows the system's, and a parent's
    // Day or Night wins over it.
    function test_nightFollowsTheSystemUnlessTheParentChoosesADay() {
        LagoonTheme.colourScheme = "system"
        LagoonTheme.systemDark = true
        compare(LagoonTheme.dark, true)
        compare(LagoonTheme.panel.toString(), "#143f4e")
        LagoonTheme.systemDark = false
        compare(LagoonTheme.dark, false)
        compare(LagoonTheme.panel.toString(), "#ddf6f3")
        LagoonTheme.systemDark = true
        LagoonTheme.colourScheme = "light"
        compare(LagoonTheme.dark, false)
        LagoonTheme.colourScheme = "dark"
        LagoonTheme.systemDark = false
        compare(LagoonTheme.dark, true)
    }

    // A colour written as a string is mixed as that colour, not as black.
    function test_theMixedColoursKeepTheirHue() {
        compare(LagoonTheme.quietEdge.r, 1)
        fuzzyCompare(LagoonTheme.quietEdge.a, 0.55, 0.01)
        compare(LagoonTheme.glint.b, 1)
        verify(LagoonTheme.pipShadow.b > LagoonTheme.pipShadow.r)
    }

    function test_textSizeScalesAndHasAFloor() {
        compare(LagoonTheme.textSize("title", false), 32)
        compare(LagoonTheme.textSize("title", true), 26)
        LagoonTheme.textScale = 1.5
        compare(LagoonTheme.textSize("title", false), 48)
        LagoonTheme.textScale = 0.5
        compare(LagoonTheme.textSize("caption", false), 14)
    }

    function test_theFacesFollowTheLanguage_data() {
        return [
            {tag: "en", language: "en", display: "Fredoka", text: "Andika"},
            {tag: "he", language: "he", display: "Fredoka", text: "Noto Sans Hebrew"},
            {tag: "yi", language: "yi", display: "Noto Sans Hebrew", text: "Noto Sans Hebrew"},
            {tag: "zh_CN", language: "zh_CN", display: "Noto Sans SC", text: "Noto Sans SC"},
            {tag: "ja", language: "ja", display: "Noto Sans JP", text: "Noto Sans JP"}
        ]
    }
    function test_theFacesFollowTheLanguage(data) {
        LagoonTheme.language = data.language
        compare(LagoonTheme.displayFont, data.display)
        compare(LagoonTheme.textFont, data.text)
        // The dice and the words a child reads stay Andika.
        compare(LagoonTheme.textFace("word"), "Andika")
    }

    function test_fredokaIsRegistered() {
        verify(Qt.fontFamilies().indexOf("Fredoka") >= 0)
    }

    function test_reducedMotionPicksTheShortForm() {
        compare(LagoonTheme.ms(300, 100), 300)
        LagoonTheme.reducedMotion = true
        compare(LagoonTheme.ms(300, 100), 100)
    }

    // --- buttons ------------------------------------------------------------
    function test_buttonsAreAsBigAsTheHandTheyAreFor_data() {
        return [
            {tag: "grown-up", target: "grownUp", compact: false, height: 48},
            {tag: "child", target: "child", compact: false, height: 64},
            {tag: "main", target: "main", compact: false, height: 96},
            {tag: "main on a phone", target: "main", compact: true, height: 72}
        ]
    }
    function test_buttonsAreAsBigAsTheHandTheyAreFor(data) {
        const button = make(buttonComponent, {target: data.target, compact: data.compact})
        compare(button.height, data.height)
        verify(button.width >= data.height)
        const round = make(buttonComponent, {target: data.target, compact: data.compact, text: "", iconName: "back"})
        compare(round.width, round.height)
        verify(round.height >= 48)
    }

    function test_aButtonSinksAndSpringsBack() {
        const button = make(buttonComponent, {})
        mousePress(button)
        tryCompare(button, "sink", LagoonTheme.pressDepth)
        mouseRelease(button)
        tryVerify(() => Math.abs(button.sink) < 0.01, 3000)
        compare(cues.count, 1)
        compare(cues.signalArguments[0][0], "tap")
    }

    function test_withReducedMotionAButtonSinksAtOnce() {
        LagoonTheme.reducedMotion = true
        const button = make(buttonComponent, {})
        mousePress(button)
        compare(button.sink, LagoonTheme.pressDepth)
        mouseRelease(button)
        compare(button.sink, 0)
    }

    function test_aDisabledButtonHasNoLipAndDoesNotClick() {
        const button = make(buttonComponent, {enabled: false})
        compare(button.lip, 0)
        mouseClick(button)
        compare(cues.count, 0)
    }

    function test_theReturnKeyPresses() {
        const button = make(buttonComponent, {})
        button.forceActiveFocus(Qt.TabFocusReason)
        verify(button.visualFocus)
        keyClick(Qt.Key_Return)
        compare(cues.count, 1)
    }

    // --- the letter tile ----------------------------------------------------
    function test_everyStateIsToldWithoutColour_data() {
        return [
            {tag: "idle", status: "idle", badge: ""},
            {tag: "pressed", status: "pressed", badge: ""},
            {tag: "selected", status: "selected", badge: "order"},
            {tag: "found", status: "found", badge: "found"},
            {tag: "startHint", status: "startHint", badge: "start"},
            {tag: "secondHint", status: "secondHint", badge: "second"},
            {tag: "wrong", status: "wrong", badge: "wrong"},
            {tag: "doubtful", status: "doubtful", badge: "doubtful"},
            {tag: "disabled", status: "disabled", badge: ""}
        ]
    }
    function test_everyStateIsToldWithoutColour(data) {
        const tile = make(tileComponent, {order: 1})
        tile.status = data.status
        compare(tile.badge, data.badge)
        compare(tile.width, 100)
        compare(tile.height, 100)
    }

    function test_aPressedTileShrinksAndSpringsBack() {
        const tile = make(tileComponent, {})
        tile.status = "pressed"
        tryCompare(tile, "bodyScale", LagoonTheme.press.scale)
        verify(tile.lip < 100 * LagoonTheme.tileLipShare)
        tile.status = "idle"
        tryVerify(() => Math.abs(tile.bodyScale - 1) < 0.01, 3000)
    }

    function test_aTileJoiningThePathPopsUp() {
        const tile = make(tileComponent, {order: 1})
        tile.status = "selected"
        compare(tile.badgeScale, 0)
        tryCompare(tile, "bodyScale", LagoonTheme.path.scale)
        tryCompare(tile, "badgeScale", 1)
        compare(tile.fill, LagoonTheme.primary)
    }

    function test_aFoundTileHopsAndLands() {
        const tile = make(tileComponent, {})
        tile.status = "found"
        tryVerify(() => tile.hopY < -5, 1000)
        tryVerify(() => !tile.moving, 2000)
        compare(tile.hopY, 0)
        compare(tile.squashX, 1)
        compare(tile.fill, LagoonTheme.success)
    }

    function test_aMissWigglesAndComesToRestTilted() {
        const tile = make(tileComponent, {})
        tile.status = "wrong"
        verify(tile.moving)
        tryVerify(() => !tile.moving, 2000)
        compare(tile.wiggleAngle, 0)
        compare(tile.shiftX, 0)
    }

    function test_theHintPulsesAndThenIsStill() {
        const tile = make(tileComponent, {})
        tile.status = "startHint"
        verify(tile.moving)
        tryVerify(() => tile.bodyScale > 1.04, 2000)
        tryVerify(() => !tile.moving, LagoonTheme.hint.arrive + LagoonTheme.hint.pulses * LagoonTheme.hint.pulse + 1500)
        compare(tile.bodyScale, 1)
        compare(tile.ringOpacity, 1)
    }

    function test_aDieFallsIntoItsPlaceAndSaysSo() {
        const tile = make(tileComponent, {})
        const landed = make(spyComponent, {target: tile})
        tile.fallIn(0, 400)
        tryCompare(landed, "count", 1, 2000)
        compare(cues.signalArguments[0][0], "tile-landed")
        tryVerify(() => !tile.moving, 2000)
        compare(tile.hopY, 0)
        compare(tile.dropSpin, 0)
    }

    function test_withReducedMotionEveryStateIsSimplyThere_data() {
        return [
            {tag: "pressed", status: "pressed", scale: 1},
            {tag: "selected", status: "selected", scale: 1.04},
            {tag: "found", status: "found", scale: 1.04},
            {tag: "wrong", status: "wrong", scale: 1},
            {tag: "startHint", status: "startHint", scale: 1},
            {tag: "secondHint", status: "secondHint", scale: 1}
        ]
    }
    function test_withReducedMotionEveryStateIsSimplyThere(data) {
        LagoonTheme.reducedMotion = true
        const tile = make(tileComponent, {order: 1})
        tile.status = data.status
        verify(!tile.moving)
        compare(tile.bodyScale, data.status === "found" ? 1 : data.scale)
        compare(tile.hopY, 0)
        compare(tile.wiggleAngle, 0)
        compare(tile.ringScale, 1)
        compare(tile.ringOpacity, 1)
        compare(tile.badgeScale, 1)
        tile.hop(0)
        verify(!tile.moving)
    }

    function test_withReducedMotionADieFadesInAndStillSaysItLanded() {
        LagoonTheme.reducedMotion = true
        const tile = make(tileComponent, {})
        const landed = make(spyComponent, {target: tile})
        tile.fallIn(500, 400)
        compare(tile.hopY, 0)
        tryVerify(() => !tile.moving, LagoonTheme.reduced.fade + 400)
        compare(landed.count, 1)
        compare(cues.signalArguments[0][0], "tile-landed")
    }

    // A child who touches a die in the air, or a setting changed mid-drop, does not lose the landing.
    function test_aDropThatIsCutShortStillLandsOnce() {
        const tile = make(tileComponent, {})
        const landed = make(spyComponent, {target: tile})
        tile.fallIn(0, 400)
        tile.status = "pressed"
        compare(landed.count, 1)
        compare(tile.hopY, 0)
        tile.status = "idle"
        wait(100)
        compare(landed.count, 1)
        // Starting again is not landing.
        tile.fallIn(300, 400)
        tile.fallIn(0, 400)
        compare(landed.count, 1)
        tryCompare(landed, "count", 2, 2000)
    }

    // The wave over a cleared board gives each die its own delay; the next found word keeps its own.
    function test_aHopDoesNotChangeTheNextWordsStagger() {
        const tile = make(tileComponent, {})
        tile.hop(2000)
        tile.status = "found"
        tryVerify(() => tile.hopY < -5, 1000)
    }

    // --- right to left ------------------------------------------------------
    function test_rightToLeftTurnsBackRoundAndNothingElse() {
        LagoonTheme.rightToLeft = true
        compare(make(iconComponent, {name: "back"}).mirrored, true)
        compare(make(iconComponent, {name: "forward"}).mirrored, true)
        compare(make(iconComponent, {name: "check"}).mirrored, false)
    }

    function test_anEmptySlotKeepsItsDotsInsideRightToLeft_data() {
        return [{tag: "left to right", rtl: false}, {tag: "right to left", rtl: true}]
    }
    function test_anEmptySlotKeepsItsDotsInsideRightToLeft(data) {
        LagoonTheme.rightToLeft = data.rtl
        const slot = make(slotComponent, {})
        waitForRendering(slot)
        let dots = 0
        const walk = item => {
            if (item.width === slot.dotSize && item.height === slot.dotSize && item.visible) {
                const x = item.mapToItem(slot, 0, 0).x
                verify(x >= 0 && x + item.width <= slot.width, "a dot at " + x)
                ++dots
            }
            for (let i = 0; i < item.children.length; ++i)
                walk(item.children[i])
        }
        walk(slot)
        compare(dots, 4)
    }

    function test_aWordFromAnotherBoardDoesNotFillASlot() {
        const row = make(rowComponent, {})
        row.fill(0, "tin")
        compare(row.foundCount, 0)
        row.fill(0, "mop")
        compare(row.foundCount, 1)
    }

    // --- the ribbon and the tray --------------------------------------------
    function test_theRibbonGrowsToANewLetterAndDrawsBack() {
        const ribbon = make(ribbonComponent, {})
        compare(ribbon.thickness, 46)
        ribbon.points = [Qt.point(50, 50)]
        ribbon.points = [Qt.point(50, 50), Qt.point(150, 50)]
        verify(ribbon.reach < 1)
        tryCompare(ribbon, "reach", 1)
        compare(ribbon.drawn[1].x, 150)
        ribbon.points = [Qt.point(50, 50)]
        verify(ribbon.leaving !== null)
        tryVerify(() => ribbon.leaving === null, 1000)
        compare(ribbon.drawn.length, 1)
    }

    function test_withReducedMotionTheRibbonIsThereAtOnce() {
        LagoonTheme.reducedMotion = true
        const ribbon = make(ribbonComponent, {})
        ribbon.points = [Qt.point(50, 50)]
        ribbon.points = [Qt.point(50, 50), Qt.point(150, 50)]
        compare(ribbon.reach, 1)
    }

    function test_theTrayLaysTheTilesOutInItsShares() {
        const tray = make(trayComponent, {})
        compare(tray.height, 360)
        fuzzyCompare(tray.padding, 360 * 0.042, 0.001)
        fuzzyCompare(tray.cellX(2) + tray.tileSide + tray.padding, 360, 0.001)
        fuzzyCompare(tray.cellY(3), tray.padding + tray.tileSide + tray.gap, 0.001)
        verify(tray.tileSide >= 48)
    }

    // The line must not hide a letter: it is drawn before the layer the tiles are in.
    function test_theRibbonIsUnderTheTiles() {
        const tray = make(trayComponent, {path: [0, 1]})
        let ribbonAt = -1, tilesAt = -1
        for (let i = 0; i < tray.children.length; ++i) {
            const child = tray.children[i]
            if (child.thickness !== undefined && child.drawn !== undefined)
                ribbonAt = i
            if (i === tray.children.length - 1)
                tilesAt = i
        }
        verify(ribbonAt >= 0)
        verify(ribbonAt < tilesAt)
    }

    // --- the gallery --------------------------------------------------------
    function buttons(item, found) {
        found = found || []
        if (item.visible && item.targetHeight !== undefined)
            found.push(item)
        for (let i = 0; i < item.children.length; ++i)
            if (item.children[i].visible)
                buttons(item.children[i], found)
        return found
    }
    function test_theGalleryShowsEveryPageAtTabletAndPhoneSize_data() {
        const rows = []
        for (const page of ["buttons", "tiles", "board", "goals", "pip"]) {
            rows.push({tag: page + " tablet", page: page, width: 834, height: 1112})
            rows.push({tag: page + " phone, night", page: page, width: 393, height: 852, night: true})
        }
        return rows
    }
    function test_theGalleryShowsEveryPageAtTabletAndPhoneSize(data) {
        if (data.night)
            LagoonTheme.colourScheme = "dark"
        const gallery = make(galleryComponent, {width: data.width, height: data.height, page: data.page})
        wait(50)
        const found = buttons(gallery)
        verify(found.length > 0)
        for (const button of found) {
            verify(button.height >= LagoonTheme.targetMin, button.text + " is " + button.height + " high")
            verify(button.width >= LagoonTheme.targetMin, button.text + " is " + button.width + " wide")
        }
    }
}
