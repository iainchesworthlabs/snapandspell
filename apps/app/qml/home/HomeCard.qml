// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Templates as T
import SnapAndSpell.Lagoon

// A card that is one button (the kit has panels and buttons, not a panel that can be pressed). `onWater`
// is the grown-ups' form: a dashed outline on a dark wash, with no lip, so it does not read as a toy to
// press. The other is a panel that sinks onto its lip. Give it a contentItem.
T.AbstractButton {
    id: root

    property bool onWater: false
    property bool compact: false

    readonly property real radius: onWater && compact ? LagoonTheme.radiusM : LagoonTheme.radiusL
    readonly property real lip: onWater ? 0 : LagoonTheme.elevations[2].lip
    // How far the face has sunk, in px.
    property real sink: 0

    hoverEnabled: true
    focusPolicy: Qt.StrongFocus

    Accessible.role: Accessible.Button

    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()

    onClicked: LagoonTheme.cue("tap")

    onDownChanged: {
        sinkDown.stop();
        sinkBack.stop();
        if (LagoonTheme.reducedMotion) {
            root.sink = root.down ? LagoonTheme.pressDepth : 0;
        } else if (root.down) {
            sinkDown.start();
        } else {
            sinkBack.start();
        }
    }

    NumberAnimation {
        id: sinkDown
        target: root
        property: "sink"
        to: LagoonTheme.pressDepth
        duration: LagoonTheme.press.down
        easing.type: LagoonTheme.curve.rise.type
    }
    SpringAnimation {
        id: sinkBack
        target: root
        property: "sink"
        to: 0
        spring: LagoonTheme.spring.touch.spring
        damping: LagoonTheme.spring.touch.damping
        mass: LagoonTheme.spring.touch.mass
        epsilon: LagoonTheme.spring.touch.epsilon
    }

    background: Item {
        SoftShadow {
            anchors.fill: parent
            radius: root.radius
            dropY: LagoonTheme.elevations[2].dropY - root.sink
            blur: LagoonTheme.elevations[2].blur
            strength: root.onWater ? 0 : LagoonTheme.elevations[2].opacity
        }
        Rectangle {
            y: root.lip
            width: parent.width
            height: parent.height
            radius: root.radius
            color: LagoonTheme.alpha(LagoonTheme.shadow, LagoonTheme.panelLipOpacity)
            visible: root.lip > 0
        }
        Rectangle {
            y: root.sink
            width: parent.width
            height: parent.height
            radius: root.radius
            color: root.onWater ? LagoonTheme.alpha(LagoonTheme.shadow, root.down ? 0.50 : root.hovered ? 0.42 : 0.34)
                 : root.down ? LagoonTheme.wash(LagoonTheme.panel, LagoonTheme.pressWash)
                 : root.hovered ? LagoonTheme.wash(LagoonTheme.panel, LagoonTheme.hoverWash) : LagoonTheme.panel
        }
        OutlineRing {
            y: root.sink
            width: parent.width
            height: parent.height
            visible: root.onWater
            radius: root.radius
            color: LagoonTheme.quietEdge
            dashed: true
        }
        Rectangle {
            readonly property real out: LagoonTheme.focusWidth + LagoonTheme.focusGap
            x: -out
            y: root.sink - out
            width: parent.width + 2 * out
            height: parent.height + 2 * out
            radius: root.radius + out
            color: "transparent"
            border.width: LagoonTheme.focusWidth
            border.color: LagoonTheme.focusOnGround
            visible: root.visualFocus
        }
    }
}
