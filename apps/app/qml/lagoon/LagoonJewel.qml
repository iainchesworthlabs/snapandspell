// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// A word family's jewel, drawn on a 32 x 32 grid (docs/design/lagoon/source/art.py). The shape names the
// family and the colour repeats it. `empty` is the socket waiting for it: the same outline, dashed.
// A picture: whatever holds it says what it means.
Item {
    id: root

    property string family: "animals"
    property real size: 32
    property bool empty: false
    property color socketColor: LagoonTheme.edge

    readonly property var look: LagoonTheme.jewels[root.family] ?? LagoonTheme.jewels["animals"]
    readonly property string shape: root.look.shape

    readonly property var paths: ({
            "pentagon": "M16 2.5 L29.8 12.5 L24.5 28.7 L7.5 28.7 L2.2 12.5 Z",
            "heart": "M16 29 C6 22 2 17 2 11.5 C2 7 5.5 4 9.5 4 C12.5 4 15 5.8 16 8.5 C17 5.8 19.5 4 22.5 4 C26.5 4 30 7 30 11.5 C30 17 26 22 16 29 Z",
            "diamond": "M16 1.5 L29 16 L16 30.5 L3 16 Z",
            "drop": "M16 2 C20 9 27 14 27 20 C27 26 22 30 16 30 C10 30 5 26 5 20 C5 14 12 9 16 2 Z",
            "oval": "M16 5 C25 5 31 10 31 16 C31 22 25 27 16 27 C7 27 1 22 1 16 C1 10 7 5 16 5 Z",
            "round": "M16 2.5 A13.5 13.5 0 1 1 15.99 2.5 Z",
            "cushion": "M10 3.5 H22 Q28.5 3.5 28.5 10 V22 Q28.5 28.5 22 28.5 H10 Q3.5 28.5 3.5 22 V10 Q3.5 3.5 10 3.5 Z",
            "leaf": "M4 28 C2 13 12 3 29 3 C29 20 19 30 4 28 Z",
            "triangle": "M16 2.5 L30.5 28 L1.5 28 Z",
            "hexagon": "M31 16 L23.5 29 L8.5 29 L1 16 L8.5 3 L23.5 3 Z",
            "star": "M16 2 L20.1 11.3 L30.3 12.4 L22.7 19.2 L24.8 29.1 L16 24 L7.2 29.1 L9.3 19.2 L1.7 12.4 L11.9 11.3 Z"
        })

    implicitWidth: size
    implicitHeight: size

    Accessible.ignored: true

    Item {
        width: 32
        height: 32
        scale: root.size / 32
        transformOrigin: Item.TopLeft

        Shape {
            width: 32
            height: 32
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.empty ? root.socketColor : root.look.edge
                strokeWidth: root.empty ? 2 : 2.2
                // In stroke widths: 3.5 on and 3 off, in grid units.
                strokeStyle: root.empty ? ShapePath.DashLine : ShapePath.SolidLine
                dashPattern: [1.75, 1.5]
                fillColor: root.empty ? "transparent" : root.look.fill
                capStyle: ShapePath.FlatCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: root.paths[root.shape] }
            }
        }

        // The highlight: the same shape, smaller and flatter, toward the top.
        Shape {
            width: 32
            height: 32
            preferredRendererType: Shape.CurveRenderer
            visible: !root.empty
            opacity: 0.5
            transform: [
                Scale { origin.x: 16; origin.y: 16; xScale: 0.5; yScale: 0.34 },
                Translate { y: -4 }
            ]

            ShapePath {
                strokeColor: "transparent"
                strokeWidth: -1
                fillColor: LagoonTheme.shine
                PathSvg { path: root.paths[root.shape] }
            }
        }

        Rectangle {
            x: 10.2
            y: 9.2
            width: 3.6
            height: 3.6
            radius: 1.8
            color: LagoonTheme.shine
            visible: !root.empty
        }
    }
}
