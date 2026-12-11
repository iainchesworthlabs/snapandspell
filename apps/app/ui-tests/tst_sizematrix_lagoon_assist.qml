// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell
import SnapAndSpell.Scan
import SnapAndSpell.Lagoon

// The size matrix over the Lagoon real-board screen, playing: with nothing found, and with a word
// found and a word being traced.
//
// TEST DATA: the board is SAT across the top and PIN below it.
SizeMatrixCase {
    id: matrix

    name: "SizeMatrixLagoonAssist"
    subjects: [emptyComponent, playingComponent]

    // The matrix sets the Toybox theme; the Lagoon screens read their own.
    Binding { target: LagoonTheme; property: "textScale"; value: Theme.textScale }
    Binding { target: LagoonTheme; property: "reducedMotion"; value: Theme.reducedMotion }
    Binding { target: LagoonTheme; property: "rightToLeft"; value: Theme.rightToLeft }
    Binding { target: LagoonTheme; property: "language"; value: Theme.language }

    readonly property var board: ["S", "A", "T", "X", "P", "I", "N", "X",
                                  "X", "X", "X", "X", "X", "X", "X", "X"]

    Component {
        id: emptyComponent
        Item {
            readonly property bool prepared: { fixture.reset(); assistModel.begin(4, 4, matrix.board); return true }
            LagoonAssistScreen { anchors.fill: parent; assist: assistModel }
        }
    }

    Component {
        id: playingComponent
        Item {
            readonly property bool prepared: {
                fixture.reset()
                assistModel.begin(4, 4, matrix.board)
                for (const i of [0, 1, 2]) {
                    assistModel.tapTile(i)
                }
                assistModel.done()
                assistModel.tapTile(4)
                assistModel.tapTile(5)
                return true
            }
            LagoonAssistScreen { anchors.fill: parent; assist: assistModel }
        }
    }
}
