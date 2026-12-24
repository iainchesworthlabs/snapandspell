// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// The parental gate: one large press-and-hold target with a ring that fills. The gate's own logic is
// ParentController's and unchanged: two touches, one in each hidden spot, for two seconds. The button
// presses both spots for the person, so the hand and the keyboard (Space or Enter) do the same thing.
FocusScope {
    id: root

    required property var controller

    // The two virtual touches the one button puts down. Ids outside the range a real touch would use,
    // so they cannot collide with a palm.
    readonly property int firstTouch: 9001
    readonly property int secondTouch: 9002
    readonly property bool holding: root.controller.gateHolding
    // The hold is done and the question after it is not: the second half of the gate.
    readonly property bool asking: root.controller.gateAsking
    readonly property bool compact: LagoonTheme.isCompact(width)
    readonly property real edge: short ? LagoonTheme.space2 : compact ? LagoonTheme.screenEdgeCompact
                                                                       : LagoonTheme.screenEdge
    // The words beside the ring, or above it.
    readonly property bool wide: width > height && width >= 640
    // A window too low for the whole card (a phone on its side): the sentences that explain go.
    readonly property bool short: height < 460

    focus: true

    function now() {
        return root.controller.now();
    }

    function beginHold() {
        if (root.controller.gateSpots.length !== 2 || root.holding) {
            return;
        }
        const first = root.controller.gateSpots[0];
        const second = root.controller.gateSpots[1];
        root.controller.gateTouchDown(root.firstTouch, first.x, first.y, root.now());
        root.controller.gateTouchDown(root.secondTouch, second.x, second.y, root.now());
    }

    function endHold() {
        root.controller.gateTouchUp(root.firstTouch, root.now());
        root.controller.gateTouchUp(root.secondTouch, root.now());
    }

    function layout() {
        if (field.width > 0 && field.height > 0) {
            root.controller.layoutGate(field.width, field.height, LagoonTheme.targetMin);
        }
    }

    onActiveFocusChanged: {
        if (!activeFocus) {
            root.endHold();
        }
    }

    Keys.onPressed: event => {
        if ((event.key === Qt.Key_Space || event.key === Qt.Key_Return
             || event.key === Qt.Key_Enter) && !event.isAutoRepeat) {
            root.beginHold();
            event.accepted = true;
        }
    }
    Keys.onReleased: event => {
        if ((event.key === Qt.Key_Space || event.key === Qt.Key_Return
             || event.key === Qt.Key_Enter) && !event.isAutoRepeat) {
            root.endHold();
            event.accepted = true;
        }
    }

    Flickable {
        id: view
        anchors.fill: parent
        visible: !root.asking
        contentWidth: width
        contentHeight: Math.max(height, card.height + 2 * root.edge)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height

        Item {
            id: card
            readonly property real pad: root.short ? LagoonTheme.space3 : root.compact ? 22 : 44
            width: Math.min(view.width - 2 * root.edge, root.wide ? 880 : 580)
            height: parts.implicitHeight + 2 * pad
            x: (view.width - width) / 2
            y: Math.max(root.edge, (view.contentHeight - height) / 2 - (root.wide && !root.short ? 20 : 0))

            LagoonPanel {
                anchors.fill: parent
                compact: root.compact
            }

            GridLayout {
                id: parts
                x: card.pad
                y: card.pad
                width: card.width - 2 * card.pad
                columns: root.wide ? 2 : 1
                columnSpacing: root.short ? LagoonTheme.space5 : 56
                rowSpacing: root.compact ? LagoonTheme.space4 : LagoonTheme.space6

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.short ? LagoonTheme.space2 : LagoonTheme.space3

                    LagoonLabel {
                        Layout.fillWidth: true
                        role: "title"
                        compact: root.compact || root.short
                        text: ParentWording.gateTitle
                        horizontalAlignment: root.wide ? Text.AlignLeft : Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                    LagoonLabel {
                        Layout.fillWidth: true
                        role: "speech"
                        size: LagoonTheme.textSize("heading", root.compact || root.short)
                        text: ParentWording.gateInstruction
                        horizontalAlignment: root.wide ? Text.AlignLeft : Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                    LagoonLabel {
                        Layout.fillWidth: true
                        visible: !root.short
                        text: ParentWording.gateWhy
                        color: LagoonTheme.textSoft
                        horizontalAlignment: root.wide ? Text.AlignLeft : Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: LagoonTheme.edgeControl
                        visible: !root.short
                        color: LagoonTheme.alpha(LagoonTheme.edge, 0.30)
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        visible: !root.short
                        spacing: LagoonTheme.space3

                        LagoonParentIcon {
                            name: "keyboard"
                            size: 28
                            color: LagoonTheme.textSoft
                        }
                        LagoonLabel {
                            Layout.fillWidth: true
                            role: "caption"
                            text: ParentWording.gateKeys
                            color: LagoonTheme.textSoft
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                    spacing: root.short ? LagoonTheme.space2 : LagoonTheme.space4

                    Item {
                        id: holdTarget
                        objectName: "gateHoldTarget"
                        readonly property real side: root.short
                            ? Math.max(160, Math.min(236, root.height - 120))
                            : root.compact ? 236 : 300
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: side
                        Layout.preferredHeight: side
                        activeFocusOnTab: true

                        property bool pointerFocus: false
                        readonly property bool showFocus: activeFocus && !pointerFocus

                        Accessible.role: Accessible.Button
                        Accessible.name: ParentWording.gateHoldButton
                        Accessible.focusable: true
                        Accessible.onPressAction: root.controller.unlockForAssistiveTechnology()

                        onActiveFocusChanged: {
                            if (!holdTarget.activeFocus) {
                                holdTarget.pointerFocus = false;
                            }
                        }

                        LagoonParentHoldRing {
                            id: ring
                            objectName: "gateRing"
                            size: holdTarget.side
                            share: root.controller.gateProgress
                            held: root.holding
                            label: ParentWording.gateHoldButton
                        }

                        MouseArea {
                            anchors.fill: parent
                            onPressed: {
                                holdTarget.pointerFocus = true;
                                holdTarget.forceActiveFocus();
                                root.beginHold();
                            }
                            onReleased: root.endHold()
                            onCanceled: root.endHold()
                            onContainsPressChanged: {
                                if (!containsPress) {
                                    root.endHold();
                                }
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -(LagoonTheme.focusWidth + LagoonTheme.focusGap)
                            radius: width / 2
                            color: "transparent"
                            border.width: LagoonTheme.focusWidth
                            border.color: LagoonTheme.focus
                            visible: holdTarget.showFocus
                        }
                    }

                    // Its room is kept while nothing is held, so that the button does not move under
                    // the finger when the note appears.
                    LagoonLabel {
                        objectName: "gateHoldingNote"
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: holdTarget.side
                        Layout.maximumWidth: holdTarget.side
                        role: "speech"
                        size: LagoonTheme.textSize("body", false)
                        text: LagoonParentWording.gateHoldingNote
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        opacity: root.holding ? 1 : 0
                        decorative: !root.holding
                    }
                }
            }
        }
    }

    // The question after the hold: a times table a child of five or six cannot answer (Apple asks the
    // gate to be an adult-level task). Four answers to press; a wrong one asks another question. It
    // scrolls where the window is too low for all of them.
    Flickable {
        id: question
        objectName: "gateQuestion"
        anchors.fill: parent
        visible: root.asking
        contentWidth: width
        contentHeight: Math.max(height, qcard.height + 2 * root.edge)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height
        // Each question is read from its start.
        onVisibleChanged: contentY = 0

        readonly property var asked: root.controller.gateQuestion
        readonly property string text: question.asked.left === undefined ? "" : LagoonParentWording.gateQuestion(question.asked.left, question.asked.right)

        Item {
            id: qcard
            readonly property real pad: root.short ? LagoonTheme.space3 : root.compact ? 22 : 44
            width: Math.min(question.width - 2 * root.edge, 580)
            height: qparts.implicitHeight + 2 * pad
            x: (question.width - width) / 2
            y: Math.max(root.edge, (question.contentHeight - height) / 2)

            LagoonPanel {
                anchors.fill: parent
                compact: root.compact
            }

            ColumnLayout {
                id: qparts
                x: qcard.pad
                y: qcard.pad
                width: qcard.width - 2 * qcard.pad
                spacing: LagoonTheme.space4

                LagoonLabel {
                    Layout.fillWidth: true
                    role: "title"
                    compact: root.compact
                    text: LagoonParentWording.gateQuestionTitle
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
                LagoonLabel {
                    objectName: "gateQuestionText"
                    Layout.fillWidth: true
                    role: "speech"
                    text: question.text
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    Accessible.role: Accessible.StaticText
                    Accessible.name: question.text
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: LagoonTheme.space3
                    rowSpacing: LagoonTheme.space3

                    Repeater {
                        model: question.asked.choices === undefined ? [] : question.asked.choices
                        delegate: LagoonButton {
                            id: choice
                            required property var modelData
                            required property int index
                            objectName: "gateChoice" + index
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            kind: "secondary"
                            target: "grownUp"
                            onLight: true
                            text: String(choice.modelData)
                            onClicked: root.controller.answerGateQuestion(choice.modelData)
                        }
                    }
                }
            }
        }
    }

    // The gate's two spots are still laid out, because the same Gate answers the virtual touches. The
    // button stands for both, so the spots are never the thing a parent has to aim at.
    Item {
        id: field
        anchors.fill: parent
        visible: false

        onWidthChanged: root.layout()
        onHeightChanged: root.layout()
        Component.onCompleted: root.layout()
    }

    FrameAnimation {
        running: root.controller.gateHolding
        onTriggered: root.controller.gateTick(root.now())
    }

    Component.onDestruction: root.endHold()
}
