// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// A rounded outline, solid or dashed (a Rectangle's border cannot be dashed). The line is drawn inside
// the item's bounds, as a Rectangle's border is.
Item {
    id: root

    property color color: LagoonTheme.edge
    property real thickness: LagoonTheme.edgeControl
    property real radius: 0
    property bool dashed: false

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.thickness
            strokeStyle: root.dashed ? ShapePath.DashLine : ShapePath.SolidLine
            dashPattern: [LagoonTheme.dashOn, LagoonTheme.dashOff]
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin

            PathRectangle {
                x: root.thickness / 2
                y: root.thickness / 2
                width: Math.max(0, root.width - root.thickness)
                height: Math.max(0, root.height - root.thickness)
                radius: Math.max(0, Math.min(root.radius - root.thickness / 2, height / 2, width / 2))
            }
        }
    }
}
