// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Lagoon
import SnapAndSpell.Parent
import SnapAndSpell.Scan

// Every Lagoon screen as the window shows it on a device with a notch and a home indicator: inside
// SafeStage, with safe-area insets added the way Qt reports a device's (SafeArea). One background
// covers the whole window, no screen draws a second one inside the safe area (a seam), and nothing
// that can be pressed lies under an inset.
TestCase {
    id: testCase
    name: "SafeArea"
    when: windowShown
    visible: true
    width: 900
    height: 1200

    Component {
        id: deviceComponent
        Item {
            id: device
            property real insetTop: 0
            property real insetBottom: 0
            property real insetSide: 0
            property alias stage: safe
            SafeArea.additionalMargins.top: device.insetTop
            SafeArea.additionalMargins.bottom: device.insetBottom
            SafeArea.additionalMargins.left: device.insetSide
            SafeArea.additionalMargins.right: device.insetSide
            SafeStage {
                id: safe
                anchors.fill: parent
            }
        }
    }

    Component { id: homeComponent; LagoonHome { controller: parentController; showBackground: false } }
    Component { id: collectionComponent; CollectionView { controller: parentController; showBackground: false } }
    Component { id: parentAreaComponent; LagoonParentArea { controller: parentController; showBackground: false } }
    Component { id: soloComponent; LagoonSoloScreen { showBackground: false } }
    Component { id: realComponent; LagoonRealBoardScreen { showBackground: false } }
    Component { id: scanComponent; LagoonScanScreen { showBackground: false } }
    Component { id: assistComponent; LagoonAssistScreen { showBackground: false } }

    function init() {
        fixture.reset()
        LagoonTheme.reducedMotion = true
        LagoonTheme.textScale = 1.0
        LagoonTheme.colourScheme = "light"
        LagoonTheme.rightToLeft = false
        LagoonTheme.language = "en"
    }

    function cleanup() {
        parentController.lock()
    }

    function cleanupTestCase() {
        LagoonTheme.reducedMotion = false
        LagoonTheme.colourScheme = "system"
    }

    function shown(root, found) {
        found = found || []
        if (root.visible === false || root.opacity === 0)
            return found
        found.push(root)
        const kids = root.children
        for (let i = 0; i < kids.length; ++i)
            shown(kids[i], found)
        return found
    }

    function pressable(item) {
        if (!item.enabled || item.width <= 0 || item.height <= 0)
            return false
        const mouseArea = item.containsMouse !== undefined && item.pressedButtons !== undefined
        const button = item.down !== undefined && item.checkable !== undefined
        return mouseArea || button
    }

    // The part of an item that can be seen, in the device's coordinates: what a scrolling list has
    // clipped away cannot be pressed.
    function seen(item, device) {
        const at = item.mapToItem(device, 0, 0, item.width, item.height)
        let left = at.x, top = at.y, right = at.x + at.width, bottom = at.y + at.height
        for (let up = item.parent; up && up !== device; up = up.parent) {
            if (!up.clip)
                continue
            const box = up.mapToItem(device, 0, 0, up.width, up.height)
            left = Math.max(left, box.x)
            top = Math.max(top, box.y)
            right = Math.min(right, box.x + box.width)
            bottom = Math.min(bottom, box.y + box.height)
        }
        return {left: left, top: top, right: right, bottom: bottom}
    }

    function shapes() {
        return [{tag: "phone-portrait", w: 393, h: 852, top: 59, bottom: 34, side: 0},
                {tag: "phone-landscape", w: 852, h: 393, top: 0, bottom: 21, side: 59},
                {tag: "tablet-portrait", w: 834, h: 1112, top: 24, bottom: 20, side: 0}]
    }

    function device(data) {
        testCase.width = data.w
        testCase.height = data.h
        const made = createTemporaryObject(deviceComponent, testCase,
                                           {width: data.w, height: data.h, insetTop: data.top,
                                            insetBottom: data.bottom, insetSide: data.side})
        verify(made !== null)
        tryCompare(made.stage.inside, "height", data.h - data.top - data.bottom)
        tryCompare(made.stage.inside, "width", data.w - 2 * data.side)
        return made
    }

    function show(on, component, properties) {
        const inside = on.stage.inside
        const screen = createTemporaryObject(component, inside, properties || {})
        verify(screen !== null)
        screen.width = Qt.binding(() => inside.width)
        screen.height = Qt.binding(() => inside.height)
        waitForRendering(screen)
        wait(250)
        return screen
    }

    function check(on, data, what) {
        const backgrounds = shown(on).filter(item => item.objectName === "stageBackground"
                                             || item.objectName === "lagoonBackground")
        compare(backgrounds.length, 1, what + ": backgrounds")
        const water = backgrounds[0].mapToItem(on, 0, 0, backgrounds[0].width, backgrounds[0].height)
        compare(water, Qt.rect(0, 0, data.w, data.h), what + ": the background covers the window")

        const targets = shown(on).filter(item => pressable(item))
        verify(targets.length > 0, what + ": something to press")
        for (const target of targets) {
            const box = seen(target, on)
            if (box.right <= box.left || box.bottom <= box.top)
                continue
            const name = what + ": " + (target.objectName || target.toString())
            // An edge with no inset has nothing to be under.
            verify(data.side === 0 || box.left >= data.side - 0.5, name + " is under the left inset, at " + box.left)
            verify(data.side === 0 || box.right <= data.w - data.side + 0.5,
                   name + " is under the right inset, to " + box.right)
            verify(data.top === 0 || box.top >= data.top - 0.5, name + " is under the top inset, at " + box.top)
            verify(data.bottom === 0 || box.bottom <= data.h - data.bottom + 0.5,
                   name + " is under the bottom inset, to " + box.bottom)
        }
    }

    function test_home_data() { return shapes() }
    function test_home(data) {
        const on = device(data)
        show(on, homeComponent)
        check(on, data, "home")
    }

    function test_myJewels_data() { return shapes() }
    function test_myJewels(data) {
        const on = device(data)
        show(on, collectionComponent)
        check(on, data, "my jewels")
    }

    function test_parentArea_data() { return shapes() }
    function test_parentArea(data) {
        const on = device(data)
        const area = show(on, parentAreaComponent)
        check(on, data, "gate")
        parentController.unlockForAssistiveTechnology()
        wait(250)
        for (const page of ["dashboard", "settings", "about", "licences"]) {
            area.show(page)
            wait(250)
            check(on, data, page)
        }
    }

    function test_soloPlay_data() { return shapes() }
    function test_soloPlay(data) {
        const on = device(data)
        const game = goals.make(7, "starter", 3)
        show(on, soloComponent, {goal: game})
        check(on, data, "playing")
        game.finish()
        wait(400)
        check(on, data, "summary")
    }

    function test_realBoard_data() { return shapes() }
    function test_realBoard(data) {
        const on = device(data)
        verify(assistModel.begin(3, 3, ["C", "A", "T", "D", "O", "G", "P", "I", "G"]))
        show(on, realComponent, {assist: assistModel, goal: goals.make(7, "starter", 3)})
        check(on, data, "real board")
    }

    function test_scanner_data() { return shapes() }
    function test_scanner(data) {
        const on = device(data)
        scanModel.readAgain()
        show(on, scanComponent, {scan: scanModel, assist: assistModel})
        check(on, data, "scanner")
    }

    function test_assistant_data() { return shapes() }
    function test_assistant(data) {
        const on = device(data)
        verify(assistModel.begin(3, 3, ["C", "A", "T", "D", "O", "G", "P", "I", "G"]))
        show(on, assistComponent, {assist: assistModel})
        check(on, data, "assistant")
    }

    // A sheet's dimming covers the window, the notch and home-indicator strips too.
    Component { id: scrimHostComponent; Item { property alias scrim: dim; WindowScrim { id: dim } } }

    function test_scrim_covers_the_window_data() { return shapes() }
    function test_scrim_covers_the_window(data) {
        const on = device(data)
        const inside = on.stage.inside
        const host = createTemporaryObject(scrimHostComponent, inside)
        verify(host !== null)
        host.width = Qt.binding(() => inside.width)
        host.height = Qt.binding(() => inside.height)
        tryCompare(host.scrim, "width", data.w)
        tryCompare(host.scrim, "height", data.h)
        const at = host.scrim.mapToItem(on, 0, 0)
        compare(at.x, 0)
        compare(at.y, 0)
        verify(inside.y > 0 || inside.x > 0 || data.top + data.bottom + data.side === 0)
    }
}
