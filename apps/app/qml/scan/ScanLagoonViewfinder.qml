// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// The scanner's viewfinder (DESIGN.md, section 7): a rounded frame round the camera's picture with
// four white corner guides. What goes in it (the live view, a placeholder) is the owner's: the
// default content fills the picture, and the guides are drawn over it.
Item {
    id: root

    property bool compact: false
    default property alias content: picture.data

    readonly property real corner: compact ? LagoonTheme.radiusL : LagoonTheme.radiusXl
    // Wide enough that a square-cornered picture inside stays within the frame's round corner.
    readonly property real frame: Math.ceil(corner * 0.3)
    readonly property real innerRadius: corner - frame
    readonly property real guideLength: Math.min(picture.width, picture.height) * 0.13
    readonly property real guideInset: Math.min(picture.width, picture.height) * 0.12
    readonly property real guideWidth: Math.max(5, Math.min(picture.width, picture.height) * 0.022)

    SoftShadow {
        anchors.fill: parent
        radius: root.corner
        dropY: 14
        blur: 24
        strength: 0.30
    }
    Rectangle {
        y: 7
        width: parent.width
        height: parent.height
        radius: root.corner
        color: LagoonTheme.alpha(LagoonTheme.shadow, 0.45)
    }
    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: LagoonTheme.tray
    }

    Item {
        id: picture
        anchors.fill: parent
        anchors.margins: root.frame
        clip: true
    }

    // Rounds the picture's corners: the frame's colour over them.
    Rectangle {
        readonly property real over: root.frame - 2
        anchors.fill: picture
        anchors.margins: -over
        radius: root.innerRadius + over
        color: "transparent"
        border.width: over
        border.color: LagoonTheme.tray
    }

    Repeater {
        model: 4

        Item {
            id: guide
            objectName: "frameCorner"
            required property int index
            readonly property bool onRight: index % 2 === 1
            readonly property bool onBottom: index >= 2
            // The two strokes meet at the outer corner and run inward from it.
            readonly property real cornerX: guide.onRight ? width : 0
            readonly property real cornerY: guide.onBottom ? height : 0
            readonly property point endAcross: Qt.point(width - cornerX, cornerY)
            readonly property point endDown: Qt.point(cornerX, height - cornerY)

            width: root.guideLength
            height: width
            x: picture.x + (onRight ? picture.width - root.guideInset - width : root.guideInset)
            y: picture.y + (onBottom ? picture.height - root.guideInset - height : root.guideInset)
            LayoutMirroring.enabled: false

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: LagoonTheme.alpha(LagoonTheme.shadow, 0.55)
                    strokeWidth: root.guideWidth * 1.7
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathPolyline {
                        path: [guide.endAcross, Qt.point(guide.cornerX, guide.cornerY), guide.endDown]
                    }
                }
                ShapePath {
                    strokeColor: LagoonTheme.shine
                    strokeWidth: root.guideWidth
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathPolyline {
                        path: [guide.endAcross, Qt.point(guide.cornerX, guide.cornerY), guide.endDown]
                    }
                }
            }
        }
    }
}
