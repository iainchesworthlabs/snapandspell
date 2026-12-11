// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// The plain jewel a goal word in no family earns: an eight-sided stone with no family colour, drawn on
// LagoonJewel's 32 x 32 grid. The kit has the ten families and the bonus star and not this one.
Item {
    id: root

    property real size: 32

    implicitWidth: size
    implicitHeight: size
    Accessible.ignored: true

    Shape {
        width: 32
        height: 32
        scale: root.size / 32
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: LagoonTheme.edge
            strokeWidth: 2.2
            fillColor: LagoonTheme.disabledFill
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M11 3 H21 L29 11 V21 L21 29 H11 L3 21 V11 Z" }
        }
    }
    Rectangle {
        x: root.size * 0.30
        y: root.size * 0.26
        width: root.size * 0.14
        height: width
        radius: width / 2
        color: LagoonTheme.shine
    }
}
