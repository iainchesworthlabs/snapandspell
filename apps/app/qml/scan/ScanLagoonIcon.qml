// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// The scanner's icons (a camera, a keyboard, settings, a quarter turn, a set of boards) on the kit's 24 x 24
// grid, drawn as LagoonIcon draws its own, which is what any other name falls through to.
Item {
    id: root

    property string name: ""
    property real size: 24
    property color color: LagoonTheme.text

    readonly property var paths: ({
            "camera": "M3 8.5 H7 L9 5.5 H15 L17 8.5 H21 V19 H3 Z M12 10 A3.5 3.5 0 1 1 11.99 10",
            "keyboard": "M5 6 H19 Q21.5 6 21.5 8.5 V15.5 Q21.5 18 19 18 H5 Q2.5 18 2.5 15.5 V8.5 Q2.5 6 5 6 Z M6 10 H6.1 M10 10 H10.1 M14 10 H14.1 M18 10 H18.1 M8 14 H16",
            "settings": "M4 7 H11 M17 7 H20 M14 4.2 A2.8 2.8 0 1 1 13.99 4.2 M4 17 H7 M13 17 H20 M10 14.2 A2.8 2.8 0 1 1 9.99 14.2",
            "turn": "M5 12 A7 7 0 1 0 8 6.3 M8.5 2.5 L7.8 6.8 L12 7.5",
            "boards": "M4 4 H10 V10 H4 Z M14 4 H20 V10 H14 Z M4 14 H10 V20 H4 Z M14 14 H20 V20 H14 Z"
        })
    readonly property bool own: root.paths[root.name] !== undefined

    implicitWidth: size
    implicitHeight: size

    LagoonIcon {
        visible: !root.own
        name: root.own ? "" : root.name
        size: root.size
        color: root.color
    }

    Shape {
        visible: root.own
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
            PathSvg { path: root.own ? root.paths[root.name] : "M0 0" }
        }
    }
}
