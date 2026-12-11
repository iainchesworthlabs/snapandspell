// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// A jewel on a shelf: the family's shape (LagoonJewel), the bonus star, or the plain jewel of a word that
// is in no family. The kit has no plain jewel (any name it does not know draws the animals' pentagon), so
// it is drawn here: an eight-sided cut, which no family has, in the cream of the tiles.
Item {
    id: root

    // A family of LagoonTheme.jewels, "bonus", or "" for the plain jewel.
    property string family: ""
    property real size: 44
    property bool empty: false

    readonly property bool plain: LagoonTheme.jewels[root.family] === undefined
    readonly property string shape: root.plain ? "octagon" : LagoonTheme.jewels[root.family].shape
    readonly property string plainPath: "M10.5 2.5 H21.5 L29.5 10.5 V21.5 L21.5 29.5 H10.5 L2.5 21.5 V10.5 Z"

    implicitWidth: size
    implicitHeight: size

    Accessible.ignored: true

    Loader {
        active: !root.plain
        sourceComponent: LagoonJewel {
            family: root.family
            size: root.size
            empty: root.empty
        }
    }

    Loader {
        active: root.plain
        sourceComponent: Item {
            width: 32
            height: 32
            scale: root.size / 32
            transformOrigin: Item.TopLeft

            Shape {
                width: 32
                height: 32
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: LagoonTheme.edge
                    strokeWidth: root.empty ? 2 : 2.2
                    strokeStyle: root.empty ? ShapePath.DashLine : ShapePath.SolidLine
                    dashPattern: [1.75, 1.5]
                    fillColor: root.empty ? "transparent" : LagoonTheme.tileShade
                    capStyle: ShapePath.FlatCap
                    joinStyle: ShapePath.RoundJoin
                    PathSvg { path: root.plainPath }
                }
            }
            // The cut's table, and the glint every jewel has.
            Rectangle {
                x: 9
                y: 8
                width: 14
                height: 9
                radius: 3
                color: LagoonTheme.shine
                opacity: 0.7
                visible: !root.empty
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
}
