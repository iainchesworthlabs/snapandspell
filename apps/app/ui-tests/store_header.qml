// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Lagoon

// The App Store's product page header (docs/store/screenshots.md): one wide picture of Pip, the box and a few
// loose dice on the water of the Lagoon, with no device, no caption and no word of any language. Not a test:
// tools/store/screenshots.py runs it once for each size, with SNS_SHOTS_DIR set to a directory named
// `header-<width>x<height>` and QT_SCALE_FACTOR to 1, so the window is the picture's size in pixels.
//
// The page crops the header to different shapes (the product page, the search results), so what matters is in
// the middle: Pip and the box stand in the middle half of the width and the middle two thirds of the height,
// and the dice are only company at the sides.
TestCase {
    id: testCase
    name: "StoreHeader"
    when: windowShown
    visible: true
    width: size[0]
    height: size[1]

    readonly property string out: fixture.shotsDirectory()
    readonly property var size: {
        const parts = out.split("/").filter(part => part.length > 0)
        const match = /^header-(\d+)x(\d+)$/.exec(parts[parts.length - 1])
        return match ? [parseInt(match[1]), parseInt(match[2])] : [3840, 1646]
    }
    // The picture is drawn for 3840 x 1646 and scaled to fit the size, so that either size is the same picture
    // (the narrower one has more water above and below).
    readonly property real unit: Math.min(size[0] / 3840, size[1] / 1646)

    function allItems(root, found) {
        found = found || []
        found.push(root)
        const kids = root.children
        for (let i = 0; i < kids.length; ++i) allItems(kids[i], found)
        return found
    }
    function init() {
        fixture.reset()
        LagoonTheme.language = "en"
        LagoonTheme.rightToLeft = false
        LagoonTheme.colourScheme = "light"
        LagoonTheme.textScale = 1.0
        LagoonTheme.reducedMotion = true
    }

    // The picture of the box is the Home card's own; its address is read from the card.
    Component { id: homeScene; HomeScene { width: 900; height: 500 } }
    function chestSource() {
        const scene = createTemporaryObject(homeScene, testCase)
        verify(scene !== null)
        for (const each of allItems(scene))
            if (each.objectName === "homeChest")
                return each.source
        fail("the Home card has no picture of the box")
        return ""
    }

    Item {
        id: stage
        width: testCase.size[0]
        height: testCase.size[1]
        LagoonBackground { anchors.fill: parent }

        Pip {
            id: pip
            size: 880 * testCase.unit
            pose: "happy"
            x: stage.width / 2 - 1060 * testCase.unit
            y: stage.height / 2 + 573 * testCase.unit - size
        }
        Image {
            id: chest
            width: 1140 * testCase.unit
            height: width * 1035 / 1320
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            x: stage.width / 2 - 40 * testCase.unit
            y: stage.height / 2 + 573 * testCase.unit - height
        }
        // A few loose dice at the sides, tilted, some small and some large, so that they are company and
        // never the subject. They spell nothing.
        Repeater {
            model: [
                { letter: "S", x: -1500, y: -560, side: 190, turn: -12 },
                { letter: "P", x: -1260, y: -180, side: 150, turn: 9 },
                { letter: "L", x: -1560, y: 150, side: 220, turn: 14 },
                { letter: "A", x: -1180, y: 420, side: 140, turn: -7 },
                { letter: "E", x: 1330, y: -520, side: 170, turn: 10 },
                { letter: "T", x: 1560, y: -120, side: 230, turn: -15 },
                { letter: "O", x: 1250, y: 190, side: 150, turn: 8 },
                { letter: "D", x: 1480, y: 440, side: 180, turn: -9 }
            ]
            LetterTile {
                required property var modelData
                letter: modelData.letter
                width: modelData.side * testCase.unit
                height: width
                x: stage.width / 2 + modelData.x * testCase.unit - width / 2
                y: stage.height / 2 + modelData.y * testCase.unit - height / 2
                rotation: modelData.turn
            }
        }
    }

    function test_header() {
        chest.source = chestSource()
        wait(900)
        let saved = null
        verify(stage.grabToImage(result => saved = result.saveToFile(out + "header.png"),
                                 Qt.size(size[0], size[1])))
        tryVerify(() => saved !== null, 20000)
        verify(saved)
    }
}
