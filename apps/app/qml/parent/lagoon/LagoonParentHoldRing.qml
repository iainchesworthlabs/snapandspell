// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// The parent gate's one target (DESIGN.md, section 7, "Parent gate"): a large round button to press and
// hold, with a ring round it that fills as the hold lasts. It draws; the gate screen owns the touch.
// The ring is the progress itself, so it fills with reduced motion too; only the button's sinking is
// motion, and with reduced motion it sinks at once.
Item {
    id: root

    property real size: 300
    // How much of the hold has passed, 0 to 1.
    property real share: 0
    property bool held: false
    property string label

    readonly property real stroke: size > 220 ? 16 : 14
    readonly property real ringRadius: (size - stroke - 6) / 2
    readonly property real discSize: size - (size > 260 ? 74 : 62)
    // How far down the button's face has gone, 0 to 1.
    property real sunk: held ? 1 : 0

    implicitWidth: size
    implicitHeight: size

    Behavior on sunk {
        enabled: !LagoonTheme.reducedMotion
        NumberAnimation {
            duration: LagoonTheme.press.down
            easing.type: LagoonTheme.curve.rise.type
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: LagoonTheme.edge
            strokeWidth: root.stroke + 4
            fillColor: LagoonTheme.paper
            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.ringRadius
                radiusY: root.ringRadius
                startAngle: 0
                sweepAngle: 360
            }
        }
        ShapePath {
            strokeColor: LagoonTheme.disabledFill
            strokeWidth: root.stroke
            fillColor: "transparent"
            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.ringRadius
                radiusY: root.ringRadius
                startAngle: 0
                sweepAngle: 360
            }
        }
        ShapePath {
            strokeColor: root.share > 0 ? LagoonTheme.selected : "transparent"
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.ringRadius
                radiusY: root.ringRadius
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, root.share))
            }
        }
    }

    Item {
        anchors.centerIn: parent
        width: root.discSize
        height: root.discSize
        scale: 1 - 0.03 * root.sunk
        transform: Translate { y: 6 * root.sunk }

        Rectangle {
            y: 8 - 6 * root.sunk
            width: parent.width
            height: parent.height
            radius: width / 2
            color: LagoonTheme.primaryShade
        }
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: LagoonTheme.primary
        }
        Column {
            anchors.centerIn: parent
            width: parent.width - 20
            spacing: LagoonTheme.space2

            LagoonParentIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: "lock"
                size: Math.round(root.discSize * 0.23)
                color: LagoonTheme.primaryInk
            }
            LagoonLabel {
                width: parent.width
                role: "buttonL"
                size: Math.min(LagoonTheme.textSize("buttonL", root.size < 260), root.discSize * 0.135)
                text: root.label
                color: LagoonTheme.primaryInk
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                decorative: true
            }
        }
    }
}
