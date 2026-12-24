// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell
import SnapAndSpell.Lagoon

// The picture in Home's Play card: a pool of water with Pip, who says hello, and the treasure box
// (docs/design/lagoon/screens/home--tp.html). It is as tall as it is given. Where there is little room the
// box goes first: on a phone at a large text size Pip stands alone under the bubble, and in a short window
// (a phone on its side) Pip is small with the bubble beside.
Item {
    id: root

    property bool compact: false
    property bool low: false
    // Pip's size where there is room for it.
    property real pipWanted: 190
    property bool greeting: true

    readonly property bool alone: compact && !low && LagoonTheme.textScale > 1
    readonly property real pad: low ? LagoonTheme.space2 : compact ? 10 : 18
    readonly property real gap: LagoonTheme.space2
    // The tail hangs under the bubble, outside its size.
    readonly property real tailRoom: 10
    readonly property real minimumHeight: low ? Math.max(48, speech.implicitHeight) + 2 * pad
                                              : speech.implicitHeight + tailRoom + 64 + 2 * pad
    readonly property real castTop: pad + speech.height + tailRoom
    readonly property real castHeight: Math.max(0, height - castTop - pad)
    readonly property real pipSize: low ? 48 : Math.max(48, Math.min(pipWanted, castHeight, (width - 2 * pad) * 0.45))
    readonly property bool chestShown: !alone && width - 2 * pad - pipSize - gap >= 72 && (low || castHeight >= 64)
    readonly property alias pip: buddy
    readonly property alias bubble: speech

    // A place measured from the leading edge, as the x it is on the screen.
    function leading(at, itemWidth) {
        return LagoonTheme.rightToLeft ? root.width - at - itemWidth : at;
    }

    implicitHeight: minimumHeight

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: "transparent"
            strokeWidth: -1
            fillColor: LagoonTheme.groundBottom

            PathRectangle {
                width: root.width
                height: root.height
                radius: root.compact ? LagoonTheme.radiusM : LagoonTheme.radiusL
            }
        }
        // Light from above.
        ShapePath {
            strokeColor: "transparent"
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: root.width / 2
                centerY: 0
                focalX: root.width / 2
                focalY: 0
                centerRadius: Math.max(1, Math.max(root.width * 0.7, root.height * 0.65))

                GradientStop { position: 0; color: LagoonTheme.groundGlow }
                GradientStop { position: 1; color: LagoonTheme.alpha(LagoonTheme.groundGlow, 0) }
            }

            PathRectangle {
                width: root.width
                height: root.height
                radius: root.compact ? LagoonTheme.radiusM : LagoonTheme.radiusL
            }
        }
    }

    SpeechBubble {
        id: speech
        objectName: "homeGreeting"
        compact: root.compact || root.low
        tail: root.low ? "start" : "down"
        text: LagoonHomeWording.greeting
        voiced: true
        maximumWidth: Math.max(80, root.width - 2 * root.pad - (root.low ? root.pipSize + LagoonTheme.space4 : 0))
        width: implicitWidth
        height: implicitHeight
        x: root.alone ? (root.width - width) / 2
         : root.leading(root.pad + (root.low ? root.pipSize + LagoonTheme.space4 : 0), width)
        y: root.low ? Math.max(root.pad, (root.height - height) / 2)
         : root.alone ? Math.max(root.pad, (root.height - height - root.tailRoom - root.pipSize) / 2)
         : root.pad
    }

    Pip {
        id: buddy
        objectName: "homePip"
        size: root.pipSize
        speaks: true
        onPressed: speech.again()
        // Happy while saying hello, then idle: breathing, blinking and in the end asleep. With reduced
        // motion there is no idle movement, and Pip keeps the happy face.
        pose: root.greeting || LagoonTheme.reducedMotion ? "happy" : "idle"
        x: root.alone ? (root.width - width) / 2 : root.leading(root.pad + (root.compact || root.low ? 8 : 18), width)
        y: root.alone ? speech.y + speech.height + root.tailRoom
         : root.low ? (root.height - height) / 2
         : root.height - root.pad - height
    }

    // The box is a picture of dice: it is never mirrored.
    Image {
        id: chest
        objectName: "homeChest"

        // What is left beside Pip (and, in a short window, beside the bubble too).
        readonly property real from: root.pad + (root.compact || root.low ? 8 : 18) + root.pipSize + root.gap
                                     + (root.low ? speech.width + LagoonTheme.space4 : 0)
        readonly property real room: Math.max(0, root.width - from - root.pad)

        visible: root.chestShown && room >= 72
        source: Qt.resolvedUrl("home-chest.png")
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        width: Math.min(room, 420)
        height: Math.min(root.low ? root.height - 2 * root.pad : root.castHeight, width * 345 / 440)
        x: root.leading(from + (room - width) / 2, width)
        // Standing on the same floor as Pip, or in the middle of a tall pool.
        y: root.low ? (root.height - height) / 2
                    : root.castTop + Math.max(0, (root.castHeight - height) * 0.7)
    }
}
