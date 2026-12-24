// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// The size matrix over Solo Play in Lagoon: the box, and a goal-word board in play with a word's letters
// in hand, at the design's sizes and 150% text. Every interactive item is at least 48 dp each way,
// wholly inside the window (or inside what scrolls), carries no truncated label and lies on no other
// control (apps/app/ui-tests/SizeMatrix.js). Each subject makes a fresh goal-word game first (the
// shipped children's lists, the `goals` fixture), then the screen over it.
SizeMatrixCase {
    name: "SizeMatrixLagoonSolo"
    // The shake and the drop take a moment to be over.
    settle: 900
    subjects: [boxComponent, playComponent]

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
