// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Templates as T
import SnapAndSpell.Lagoon

// One tab of the parent area: a 48 pill on the water. The chosen one is filled and underlined, so the
// choice is told without colour.
T.AbstractButton {
    id: root

    property string label
    property bool chosen: false
    property bool compact: false

    implicitWidth: Math.max(LagoonTheme.targetMin, Math.ceil(words.implicitWidth) + (compact ? 16 : 36))
    implicitHeight: Math.max(LagoonTheme.targetMin, words.implicitHeight + LagoonTheme.space4)
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true

    Accessible.role: Accessible.PageTab
    Accessible.name: root.label
    Accessible.selectable: true
    Accessible.selected: root.chosen
    // A tab is a button to a screen reader that presses (TalkBack's double tap): without this action
    // Qt offers it only a selection.
    Accessible.onPressAction: root.clicked()

    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    onClicked: LagoonTheme.cue("tap")

    background: Rectangle {
        radius: height / 2
        color: root.chosen ? LagoonTheme.paper
             : LagoonTheme.alpha(LagoonTheme.shadow, root.down ? 0.46 : root.hovered ? 0.30 : 0)
        border.width: LagoonTheme.edgeControl
        border.color: root.chosen ? LagoonTheme.paper : LagoonTheme.quietEdge

        Rectangle {
            anchors.fill: parent
            anchors.margins: -(LagoonTheme.focusWidth + LagoonTheme.focusGap)
            radius: height / 2
            color: "transparent"
            border.width: LagoonTheme.focusWidth
            border.color: LagoonTheme.focusOnGround
            visible: root.visualFocus
        }
    }

    contentItem: Item {
        LagoonLabel {
            id: words
            anchors.centerIn: parent
            width: parent.width > 0 ? Math.min(implicitWidth, parent.width) : implicitWidth
            role: "buttonS"
            size: LagoonTheme.textSize(root.compact ? "caption" : "buttonS", false)
            elide: Text.ElideRight
            text: root.label
            color: root.chosen ? LagoonTheme.text : LagoonTheme.groundInk
            decorative: true
        }
        Rectangle {
            visible: root.chosen
            anchors.top: words.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: words.width
            height: LagoonTheme.edgeSelected
            radius: height / 2
            color: LagoonTheme.text
        }
    }
}
