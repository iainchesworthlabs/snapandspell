// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// An icon on a 24 x 24 grid, drawn as a stroked path with round ends (docs/design/lagoon/source/art.py).
Item {
    id: root

    property string name: ""
    property real size: 24
    property color color: LagoonTheme.text

    readonly property var paths: ({
            "back": "M14.5 5 L7.5 12 L14.5 19",
            "forward": "M9.5 5 L16.5 12 L9.5 19",
            "close": "M6 6 L18 18 M18 6 L6 18",
            "check": "M4.5 12.5 L9.5 17.5 L19.5 7",
            "person": "M12 4 A4 4 0 1 1 11.99 4 M4.5 20.5 C5.5 15.5 8.5 14 12 14 S18.5 15.5 19.5 20.5",
            "help": "M9 18 H15 M10 21.5 H14 M12 2.5 A6.8 6.8 0 0 0 8 14.8 C8.8 15.5 9 16 9 18 H15 C15 16 15.2 15.5 16 14.8 A6.8 6.8 0 0 0 12 2.5 Z",
            "play": "M8 5 L19 12 L8 19 Z",
            "question": "M8.5 9 C8.5 4 15.5 4 15.5 9 C15.5 12 12 12 12 15 M12 19.5 H12.1",
            "retry": "M19.5 12 A7.5 7.5 0 1 1 17 6.4 M17.5 2.5 V7 H13",
            "star": "M12 3 L14.7 8.8 L21 9.5 L16.3 13.8 L17.6 20 L12 16.9 L6.4 20 L7.7 13.8 L3 9.5 L9.3 8.8 Z",
            "trash": "M4 7 H20 M9 7 V4.5 H15 V7 M6.5 7 L7.5 20 H16.5 L17.5 7"
        })
    readonly property bool known: root.paths[root.name] !== undefined
    // Back and Forward point the way the language reads.
    readonly property bool mirrored: LagoonTheme.rightToLeft && (root.name === "back" || root.name === "forward")

    implicitWidth: size
    implicitHeight: size

    Item {
        width: root.size
        height: root.size
        transform: Scale { origin.x: root.size / 2; xScale: root.mirrored ? -1 : 1 }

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
                fillColor: root.name === "play" ? root.color : "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: root.known ? root.paths[root.name] : "" }
            }
        }
    }
}
