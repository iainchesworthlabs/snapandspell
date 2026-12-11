// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// The picture of a camera that is not to be had: a board of letters, a camera struck through, and a
// small Pip thinking about it (DESIGN.md, section 9, "No camera"). Drawn on a 340 x 220 grid and
// scaled to fit the item.
Item {
    id: root

    readonly property real fit: Math.min(width / 340, height / 220)

    implicitWidth: 340
    implicitHeight: 220

    Accessible.ignored: true

    Item {
        width: 340
        height: 220
        anchors.centerIn: parent
        scale: root.fit
        LayoutMirroring.enabled: false
        LayoutMirroring.childrenInherit: true

        // The ground they stand on.
        Rectangle {
            x: 10
            y: 192
            width: 320
            height: 22
            radius: 11
            color: LagoonTheme.alpha(LagoonTheme.shadow, 0.22)
        }

        Rectangle {
            x: 34
            y: 56
            width: 148
            height: 148
            radius: 18
            rotation: -7
            antialiasing: true
            color: LagoonTheme.tray

            Grid {
                anchors.centerIn: parent
                columns: 3
                spacing: 6

                Repeater {
                    model: ["C", "A", "T", "B", "E", "D", "S", "U", "N"]

                    Rectangle {
                        id: die
                        required property string modelData
                        width: 38
                        height: 38
                        radius: 10
                        color: LagoonTheme.tileShade

                        Rectangle {
                            width: 38
                            height: 34
                            radius: 10
                            color: LagoonTheme.tile

                            LagoonLabel {
                                anchors.centerIn: parent
                                decorative: true
                                role: "word"
                                size: 22
                                lineRatio: 1.2
                                text: die.modelData
                                color: LagoonTheme.tileInk
                            }
                        }
                    }
                }
            }
        }

        // The camera, struck through.
        Shape {
            x: 150
            y: 4
            width: 150
            height: 130
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: LagoonTheme.pipInk
                strokeWidth: 5
                fillColor: LagoonTheme.tile
                joinStyle: ShapePath.RoundJoin
                PathSvg {
                    path: "M24 36 H46 L56 16 H96 L106 36 H124 Q136 36 136 48 V100 Q136 112 124 112 H24 Q12 112 12 100 V48 Q12 36 24 36 Z"
                }
            }
            ShapePath {
                strokeColor: LagoonTheme.pipInk
                strokeWidth: 5
                fillColor: LagoonTheme.edge
                PathAngleArc { centerX: 74; centerY: 74; radiusX: 27; radiusY: 27; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                strokeColor: LagoonTheme.tile
                strokeWidth: 20
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathSvg { path: "M14 118 L136 30" }
            }
            ShapePath {
                strokeColor: LagoonTheme.tileWrongRing
                strokeWidth: 10
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathSvg { path: "M14 118 L136 30" }
            }
        }

        Pip {
            x: 244
            y: 132
            size: 68
            pose: "thinking"
            alive: false
        }
    }
}
