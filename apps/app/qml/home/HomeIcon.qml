// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// The three icons Home needs that the kit's LagoonIcon does not have, drawn the same way: a stroked path
// on a 24 x 24 grid (docs/design/lagoon/source/art.py).
Item {
    id: root

    // "boards", "camera" or "lock".
    property string name: ""
    property real size: 24
    property color color: LagoonTheme.text

    readonly property var paths: ({
            "boards": "M5.5 4 H9 Q10.5 4 10.5 5.5 V9 Q10.5 10.5 9 10.5 H5.5 Q4 10.5 4 9 V5.5 Q4 4 5.5 4 Z "
                      + "M15 4 H18.5 Q20 4 20 5.5 V9 Q20 10.5 18.5 10.5 H15 Q13.5 10.5 13.5 9 V5.5 Q13.5 4 15 4 Z "
                      + "M5.5 13.5 H9 Q10.5 13.5 10.5 15 V18.5 Q10.5 20 9 20 H5.5 Q4 20 4 18.5 V15 Q4 13.5 5.5 13.5 Z "
                      + "M15 13.5 H18.5 Q20 13.5 20 15 V18.5 Q20 20 18.5 20 H15 Q13.5 20 13.5 18.5 V15 Q13.5 13.5 15 13.5 Z",
            "camera": "M3 8.5 H7 L9 5.5 H15 L17 8.5 H21 V19 H3 Z M15.6 13.5 A3.6 3.6 0 1 1 8.4 13.5 A3.6 3.6 0 1 1 15.6 13.5 Z",
            "lock": "M7.5 10.5 H16.5 Q19 10.5 19 13 V18 Q19 20.5 16.5 20.5 H7.5 Q5 20.5 5 18 V13 Q5 10.5 7.5 10.5 Z "
                    + "M8 10.5 V7.5 A4 4 0 0 1 16 7.5 V10.5"
        })
    readonly property bool known: root.paths[root.name] !== undefined

    implicitWidth: size
    implicitHeight: size

    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        visible: root.known

        ShapePath {
            strokeColor: root.color
            strokeWidth: 2.6
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.known ? root.paths[root.name] : "" }
        }
    }
}
