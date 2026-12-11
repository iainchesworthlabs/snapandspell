// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// The two icons the parent area needs that the kit's LagoonIcon lacks, on the same 24 x 24 grid
// (docs/design/lagoon/source/art.py).
Item {
    id: root

    // "lock" or "keyboard".
    property string name: "lock"
    property real size: 24
    property color color: LagoonTheme.text

    readonly property var paths: ({
            "lock": "M7.5 10.5 H16.5 Q19 10.5 19 13 V18 Q19 20.5 16.5 20.5 H7.5 Q5 20.5 5 18 V13 Q5 10.5 7.5 10.5 Z M8 10.5 V7.5 A4 4 0 0 1 16 7.5 V10.5",
            "keyboard": "M5 6 H19 Q21.5 6 21.5 8.5 V15.5 Q21.5 18 19 18 H5 Q2.5 18 2.5 15.5 V8.5 Q2.5 6 5 6 Z M6 10 H6.1 M10 10 H10.1 M14 10 H14.1 M18 10 H18.1 M8 14 H16"
        })

    implicitWidth: size
    implicitHeight: size
    Accessible.ignored: true

    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: 2.4
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.paths[root.name] ?? "" }
        }
    }
}
