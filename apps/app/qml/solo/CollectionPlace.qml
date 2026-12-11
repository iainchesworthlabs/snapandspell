// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Templates as T
import SnapAndSpell.Lagoon

// One place on a shelf with a word in it: its jewel and the word under it. A touch bounces the jewel and
// asks for the word to be read aloud (`clicked`). A place whose jewel was earned since the last visit
// plays its arrival once (`arrive`).
T.AbstractButton {
    id: root

    property string word: ""
    // The shelf's family, as CollectionJewel takes it.
    property string family: ""
    property real gem: 44
    property real wordSize: 18
    property string accessibleName: root.word

    // The arrival: how far it has fallen (0 to 1), its size and turn, and the mint behind it.
    property real landed: 1
    property real jewelScale: 1
    property real jewelTurn: 0
    property real freshness: 0
    readonly property bool arriving: arrival.running || arrivalStill.running

    focusPolicy: Qt.StrongFocus
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: root.accessibleName
    Accessible.onPressAction: root.clicked()

    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()

    onClicked: {
        if (!LagoonTheme.reducedMotion && !arrival.running)
            bounce.restart();
    }

    function arrive(delay) {
        arrival.stop();
        arrivalStill.stop();
        if (LagoonTheme.reducedMotion) {
            root.landed = 0;
            root.freshness = 1;
            arrivalStill.start();
            return;
        }
        wait.duration = delay;
        root.landed = 0;
        arrival.start();
    }

    SequentialAnimation {
        id: arrival
        PauseAnimation { id: wait }
        PropertyAction { target: root; property: "jewelScale"; value: LagoonTheme.flight.startScale }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "landed"
                from: 0
                to: 1
                duration: LagoonTheme.flight.duration
                easing.type: LagoonTheme.curve.glide.type
            }
            NumberAnimation {
                target: root
                property: "jewelTurn"
                from: -LagoonTheme.flight.spinDegrees
                to: 0
                duration: LagoonTheme.flight.duration
                easing.type: LagoonTheme.curve.glide.type
            }
            SequentialAnimation {
                NumberAnimation {
                    target: root
                    property: "jewelScale"
                    to: LagoonTheme.flight.peakScale
                    duration: LagoonTheme.flight.duration * LagoonTheme.flight.peakAt
                    easing.type: LagoonTheme.curve.rise.type
                }
                NumberAnimation {
                    target: root
                    property: "jewelScale"
                    to: 1
                    duration: LagoonTheme.flight.duration * (1 - LagoonTheme.flight.peakAt)
                    easing.type: LagoonTheme.curve.fall.type
                }
            }
        }
        ScriptAction {
            script: {
                root.freshness = 1;
                LagoonTheme.cue("jewel");
                bounce.restart();
            }
        }
        PauseAnimation { duration: LagoonTheme.flight.freshHold }
        NumberAnimation { target: root; property: "freshness"; to: 0; duration: LagoonTheme.found.fade }
    }

    // With motion turned down: the jewel fades in on its mint and the cue still plays (motion.md).
    SequentialAnimation {
        id: arrivalStill
        ScriptAction { script: LagoonTheme.cue("jewel") }
        NumberAnimation { target: root; property: "landed"; from: 0; to: 1; duration: LagoonTheme.reduced.fade }
        PauseAnimation { duration: LagoonTheme.flight.freshHold }
        PropertyAction { target: root; property: "freshness"; value: 0 }
    }

    // The landing, and the answer to a touch: the same pop as a goal slot's.
    SequentialAnimation {
        id: bounce
        NumberAnimation {
            target: root
            property: "jewelScale"
            to: LagoonTheme.flight.slotScale
            duration: LagoonTheme.press.down
            easing.type: LagoonTheme.curve.rise.type
        }
        NumberAnimation {
            target: root
            property: "jewelScale"
            to: 1
            duration: LagoonTheme.flight.slotPop
            easing.type: LagoonTheme.curve.settle.type
            easing.overshoot: LagoonTheme.curve.settle.overshoot
        }
    }

    background: Item {
        Rectangle {
            anchors.fill: parent
            radius: LagoonTheme.radiusS
            color: LagoonTheme.success
            opacity: root.freshness
            visible: opacity > 0
        }
        Rectangle {
            anchors.fill: parent
            radius: LagoonTheme.radiusS
            color: LagoonTheme.alpha(LagoonTheme.shadow, root.down ? LagoonTheme.pressWash : LagoonTheme.hoverWash)
            visible: root.down || root.hovered
        }
        Rectangle {
            anchors.fill: parent
            radius: LagoonTheme.radiusS
            color: "transparent"
            border.width: LagoonTheme.focusWidth
            border.color: LagoonTheme.focus
            visible: root.visualFocus
        }
    }

    contentItem: Item {
        scale: root.down && !LagoonTheme.reducedMotion ? LagoonTheme.press.scale : 1

        Column {
            anchors.centerIn: parent
            width: parent.width
            spacing: 1

            CollectionJewel {
                anchors.horizontalCenter: parent.horizontalCenter
                family: root.family
                size: root.gem
                opacity: LagoonTheme.reducedMotion ? root.landed : (root.landed > 0 ? 1 : 0)
                transform: Translate { y: LagoonTheme.reducedMotion ? 0 : -(1 - root.landed) * root.gem * 1.6 }
                scale: root.jewelScale
                rotation: root.jewelTurn
            }
            // A word of the board: English, and read left to right in every interface language.
            LagoonLabel {
                width: parent.width
                role: "word"
                size: root.wordSize
                // On the mint of a fresh jewel the ink is the one that reads on mint, by day and night.
                color: root.freshness > 0.5 ? LagoonTheme.successInk : LagoonTheme.text
                text: root.word
                decorative: true
                horizontalAlignment: Text.AlignHCenter
                LayoutMirroring.enabled: false
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: LagoonTheme.minTextSize
                elide: Text.ElideRight
            }
        }
    }
}
