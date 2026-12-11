// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// The jewel a word earns: its family's (the kit's LagoonJewel), or, for a goal word that is in no
// family, a plain one: an eight-sided cream stone, which is none of the families' shapes.
// `family` is "" for the plain one and "bonus" for the star. `empty` is the socket waiting for it.
Item {
    id: root

    property string family: ""
    property real size: 32
    property bool empty: false

    readonly property bool plain: root.family === ""
    readonly property string outline: "M11 3 H21 L29 11 V21 L21 29 H11 L3 21 V11 Z"

    implicitWidth: root.size
    implicitHeight: root.size

    Accessible.ignored: true

    Loader {
        anchors.fill: parent
        active: !root.plain
        sourceComponent: LagoonJewel {
            family: root.family
            size: root.size
            empty: root.empty
        }
    }

    Item {
        visible: root.plain
        width: 32
        height: 32
        scale: root.size / 32
        transformOrigin: Item.TopLeft

        Shape {
            width: 32
            height: 32
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root.empty ? LagoonTheme.edge : LagoonTheme.badgeNumberFill
                strokeWidth: root.empty ? 2 : 2.2
                strokeStyle: root.empty ? ShapePath.DashLine : ShapePath.SolidLine
                dashPattern: [1.75, 1.5]
                fillColor: root.empty ? "transparent" : LagoonTheme.tileShade
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: root.outline }
            }
        }
        // The highlight.
        Rectangle {
            x: 9.5
            y: 8
            width: 13
            height: 6
            radius: 3
            color: LagoonTheme.shine
            opacity: 0.75
            visible: !root.empty
        }
    }
}
