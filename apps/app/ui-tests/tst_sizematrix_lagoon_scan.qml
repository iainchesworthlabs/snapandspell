// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell
import SnapAndSpell.Scan
import SnapAndSpell.Lagoon

// The size matrix over the Lagoon scanner, at every shape and at 150% text: scan.ready without a
// camera and with one, and the check of a typed board and of a camera board with doubts. The sheets
// are audited open in tst_lagoon_scan.qml, and the other board sizes are held to their 48 there at
// the design's sizes: six tiles across cannot be 48 each on a phone on its side.
//
// TEST DATA: the board is SAT across the top and PIN below it.
SizeMatrixCase {
    id: matrix

    name: "SizeMatrixLagoonScan"
    subjects: [readyComponent, cameraComponent, typedComponent, readComponent]
    // Subject 1 is the live view, a VideoOutput.
    skipSubjects: fixture.mediaBackendAvailable ? [] : [1]
    skipReason: "Qt Multimedia has no backend on this machine"

    // The matrix sets the Toybox theme; the Lagoon screens read their own.
    Binding { target: LagoonTheme; property: "textScale"; value: Theme.textScale }
    Binding { target: LagoonTheme; property: "reducedMotion"; value: Theme.reducedMotion }
    Binding { target: LagoonTheme; property: "rightToLeft"; value: Theme.rightToLeft }
    Binding { target: LagoonTheme; property: "language"; value: Theme.language }

    readonly property var board: ["S", "A", "T", "X", "P", "I", "N", "X",
                                  "X", "X", "X", "X", "X", "X", "X", "X"]

    Component {
        id: readyComponent
        Item {
            readonly property bool prepared: { fixture.reset(); return true }
            LagoonScanScreen { anchors.fill: parent; scan: scanModel; assist: assistModel }
        }
    }

    Component {
        id: cameraComponent
        Item {
            readonly property bool prepared: { fixture.reset(); fixture.useCamera(); return true }
            LagoonScanScreen { anchors.fill: parent; scan: scanModel; assist: assistModel }
        }
    }

    Component {
        id: typedComponent
        Item {
            readonly property bool prepared: {
                fixture.reset()
                scanModel.typeBoard()
                for (let i = 0; i < 16; ++i) {
                    scanModel.setTile(i, matrix.board[i])
                }
                return true
            }
            LagoonScanScreen { anchors.fill: parent; scan: scanModel; assist: assistModel }
        }
    }

    Component {
        id: readComponent
        Item {
            readonly property bool prepared: { fixture.reset(); fixture.readDoubtfulBoard(); return true }
            LagoonScanScreen { anchors.fill: parent; scan: scanModel; assist: assistModel }
        }
    }
}
