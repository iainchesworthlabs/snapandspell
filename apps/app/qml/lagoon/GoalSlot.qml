// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// One goal word (DESIGN.md, sections 3 and 7). Empty: a dashed edge, the jewel's dashed socket and one dot
// a letter. Filled: the jewel, the word and a check. Fresh: the same on mint, a little larger, for a moment
// after the jewel lands (motion.md, "Jewel flight").
Item {
    id: root

    property string word: ""
    property int letters: 3
    property string family: "home"
    property bool found: false
    property bool fresh: false
    property bool compact: false
    // What a screen reader says: the screen passes it in, translated.
    property string accessibleName: root.found ? root.word : ""

    readonly property string slotState: !root.found ? "empty" : root.fresh ? "fresh" : "filled"
    readonly property Item jewelItem: jewelHolder

    readonly property real corner: root.compact ? LagoonTheme.radiusS : LagoonTheme.radiusM
    readonly property real sidePadding: root.compact ? 9 : 14
    readonly property real gap: root.compact ? 7 : 10
    readonly property real jewelSize: root.compact ? 26 : 36
    readonly property real dotSize: root.compact ? 12 : 17
    readonly property real freshScale: 1.03

    // How far the filled look has come in. Less than 1 only during the reduced cross-fade.
    property real reveal: 1
    readonly property real filledness: root.found ? root.reveal : 0
    property real restScale: root.slotState === "fresh" && !LagoonTheme.reducedMotion ? root.freshScale : 1
    property real popExtra: 0

    // The jewel has arrived.
    function receive() {
        pop.stop();
        crossFade.stop();
        root.popExtra = 0;
        if (LagoonTheme.reducedMotion) {
            freshTimer.stop();
            root.reveal = 0;
            root.fresh = false;
            root.found = true;
            crossFade.start();
            return;
        }
        root.reveal = 1;
        root.found = true;
        root.fresh = true;
        pop.start();
        freshTimer.restart();
    }

    implicitWidth: 160
    implicitHeight: Math.max(root.compact ? LagoonTheme.slotHeightCompact : LagoonTheme.slotHeight,
                             wordLabel.lineHeight + (root.compact ? 6 : 12))
    scale: root.restScale + root.popExtra
    z: root.fresh ? 1 : 0

    LayoutMirroring.enabled: LagoonTheme.rightToLeft
    LayoutMirroring.childrenInherit: true

    Accessible.role: Accessible.StaticText
    Accessible.name: root.accessibleName

    Behavior on restScale {
        enabled: !LagoonTheme.reducedMotion
        NumberAnimation {
            duration: LagoonTheme.found.fade
            easing.type: LagoonTheme.curve.out.type
        }
    }

    SequentialAnimation {
        id: pop

        NumberAnimation {
            target: root
            property: "popExtra"
            to: LagoonTheme.flight.slotScale - root.freshScale
            duration: LagoonTheme.flight.slotPop * 0.4
            easing.type: LagoonTheme.curve.out.type
        }
        NumberAnimation {
            target: root
            property: "popExtra"
            to: 0
            duration: LagoonTheme.flight.slotPop * 0.6
            easing.type: LagoonTheme.curve.settle.type
            easing.overshoot: LagoonTheme.curve.settle.overshoot
        }
    }

    NumberAnimation {
        id: crossFade
        target: root
        property: "reveal"
        from: 0
        to: 1
        duration: LagoonTheme.reduced.fade
    }

    Timer {
        id: freshTimer
        interval: LagoonTheme.flight.freshHold
        onTriggered: root.fresh = false
    }

    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: LagoonTheme.paper
    }

    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: LagoonTheme.success
        opacity: root.slotState === "fresh" ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            enabled: !LagoonTheme.reducedMotion
            NumberAnimation { duration: LagoonTheme.found.fade }
        }
    }

    // The solid edge of a found word.
    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: "transparent"
        border.width: LagoonTheme.edgeControl
        border.color: LagoonTheme.successShade
        opacity: root.filledness
        visible: opacity > 0
    }

    // The dashed edge of a word still to find. A Rectangle cannot dash.
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        opacity: 1 - root.filledness
        visible: opacity > 0

        ShapePath {
            strokeColor: LagoonTheme.edge
            strokeWidth: LagoonTheme.edgeControl
            strokeStyle: ShapePath.DashLine
            dashPattern: [LagoonTheme.dashOn, LagoonTheme.dashOff]
            fillColor: "transparent"

            PathRectangle {
                x: LagoonTheme.edgeControl / 2
                y: LagoonTheme.edgeControl / 2
                width: Math.max(0, root.width - LagoonTheme.edgeControl)
                height: Math.max(0, root.height - LagoonTheme.edgeControl)
                radius: Math.max(0, root.corner - LagoonTheme.edgeControl / 2)
            }
        }
    }

    Item {
        id: jewelHolder

        anchors.left: parent.left
        anchors.leftMargin: root.sidePadding
        anchors.verticalCenter: parent.verticalCenter
        width: root.jewelSize
        height: root.jewelSize

        LagoonJewel {
            anchors.centerIn: parent
            family: root.family
            size: root.jewelSize
            empty: true
            socketColor: LagoonTheme.edge
            opacity: 1 - root.filledness
            visible: opacity > 0
        }

        LagoonJewel {
            anchors.centerIn: parent
            family: root.family
            size: root.jewelSize
            empty: false
            opacity: root.filledness
            visible: opacity > 0
        }
    }

    // One dot a letter. The row mirrors with the slot; the dots are all alike.
    Row {
        anchors.left: jewelHolder.right
        anchors.leftMargin: root.gap
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.compact ? 5 : 8
        opacity: 1 - root.filledness
        visible: opacity > 0

        Repeater {
            model: Math.max(0, root.letters)

            Rectangle {
                width: root.dotSize
                height: root.dotSize
                radius: root.dotSize / 2
                color: LagoonTheme.alpha(LagoonTheme.edge, 0.3)
                border.width: LagoonTheme.edgeControl
                border.color: LagoonTheme.edge
            }
        }
    }

    LagoonLabel {
        id: wordLabel

        anchors.left: jewelHolder.right
        anchors.leftMargin: root.gap
        anchors.right: check.left
        anchors.rightMargin: root.gap
        anchors.verticalCenter: parent.verticalCenter
        role: "word"
        compact: root.compact
        text: root.word
        color: root.slotState === "fresh" ? LagoonTheme.successInk : LagoonTheme.text
        // Mirrored with the row; the letters themselves still run left to right.
        horizontalAlignment: Text.AlignLeft
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: LagoonTheme.minTextSize
        decorative: true
        opacity: root.filledness
        visible: opacity > 0
    }

    LagoonIcon {
        id: check

        anchors.right: parent.right
        anchors.rightMargin: root.sidePadding
        anchors.verticalCenter: parent.verticalCenter
        name: "check"
        size: root.compact ? 16 : 20
        color: root.slotState === "fresh" ? LagoonTheme.successInk : LagoonTheme.text
        opacity: root.filledness
        visible: opacity > 0
    }
}
