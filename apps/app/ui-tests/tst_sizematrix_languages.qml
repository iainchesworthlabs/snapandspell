// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon
import SnapAndSpell.Parent

// The size matrix in other languages, on the shapes where words have the least room: a phone upright, small
// and on its side, and big text on one. German for the long translations, Hebrew for the right-to-left
// layout (the bar, the panel and the tabs mirror; the board's tiles do not), Japanese for the wide scripts in
// their own face. The screens a person meets first or most: Home, My jewels, the parent area with its gate
// open, and Solo Play's box and board. Every control that takes Tab focus is at least 48 dp each way, wholly
// inside the window, with no truncated label and on no other control (apps/app/ui-tests/SizeMatrix.js).
SizeMatrixCase {
    name: "SizeMatrixLanguages"
    settle: 700
    sizes: [
        {w: 390, h: 844, scale: 1.0},
        {w: 360, h: 640, scale: 1.0},
        {w: 844, h: 390, scale: 1.0},
        {w: 390, h: 844, scale: 1.5}
    ]
    languages: [
        {code: "de", rtl: false},
        {code: "he", rtl: true},
        {code: "ja", rtl: false}
    ]
    subjects: [homeComponent, jewelsComponent, areaComponent, boxComponent, playComponent]

    Component { id: homeComponent; LagoonHome { controller: parentController; showBackground: false } }
    Component { id: jewelsComponent; CollectionView { controller: parentController; showBackground: false } }
    Component {
        id: areaComponent
        LagoonParentArea {
            controller: parentController
            showBackground: false
            Component.onCompleted: parentController.unlockForAssistiveTechnology()
        }
    }
    Component {
        id: boxComponent
        Item {
            id: host
            readonly property var game: { fixture.reset(); return goals.make(7, "starter", 3) }
            LagoonSoloScreen { anchors.fill: parent; goal: host.game; showBackground: false }
        }
    }
    Component {
        id: playComponent
        Item {
            id: host
            readonly property var game: { fixture.reset(); return goals.make(7, "starter", 3) }
            LagoonSoloScreen { anchors.fill: parent; goal: host.game; showBackground: false }
            // The board is made by a job: it is in play, with its slots, when this is true.
            readonly property bool auditReady: host.game.state === "playing"
            Timer {
                interval: 50
                running: true
                onTriggered: host.game.start()
            }
        }
    }
}
