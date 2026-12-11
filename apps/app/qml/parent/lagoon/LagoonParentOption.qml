// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Templates as T
import SnapAndSpell.Lagoon

// One option of a choice (DESIGN.md, section 7, "Choice"): 48 high; the chosen one is filled, has a
// heavy outline and a check mark. `chosen` is the screen's to say: a press only asks.
T.AbstractButton {
    id: root

    property string label
    property bool chosen: false
    property bool compact: false
    // A radio button of a group, or (false) a box that is ticked on its own.
    property bool radio: true
    property string accessibleName: ""

    readonly property color ink: !enabled ? LagoonTheme.disabledInk
                               : chosen ? LagoonTheme.selectedInk : LagoonTheme.text
    readonly property real side: compact ? LagoonTheme.space3 : LagoonTheme.space4
    readonly property real markRoom: chosen ? 24 : 0

    implicitWidth: Math.max(56, Math.ceil(words.implicitWidth + markRoom) + 2 * side)
    implicitHeight: Math.max(LagoonTheme.targetMin, words.height + LagoonTheme.space3)
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true

    Accessible.role: root.radio ? Accessible.RadioButton : Accessible.CheckBox
    Accessible.name: root.accessibleName !== "" ? root.accessibleName : root.label
    Accessible.checkable: true
    Accessible.checked: root.chosen

    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    onClicked: LagoonTheme.cue("tap")

    background: Item {
        Rectangle {
            anchors.fill: parent
            radius: LagoonTheme.radiusM
            color: {
                if (!root.enabled)
                    return LagoonTheme.disabledFill;
                const base = root.chosen ? LagoonTheme.selected : LagoonTheme.paper;
                return root.down ? LagoonTheme.wash(base, LagoonTheme.pressWash)
                                 : root.hovered ? LagoonTheme.wash(base, LagoonTheme.hoverWash) : base;
            }
            border.width: !root.enabled ? 0 : root.chosen ? LagoonTheme.edgeSelected : LagoonTheme.edgeControl
            border.color: root.chosen ? LagoonTheme.text : LagoonTheme.edge
        }
        OutlineRing {
            anchors.fill: parent
            visible: !root.enabled
            radius: LagoonTheme.radiusM
            color: LagoonTheme.disabledInk
            dashed: true
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: -(LagoonTheme.focusWidth + LagoonTheme.focusGap)
            radius: LagoonTheme.radiusM + LagoonTheme.focusWidth + LagoonTheme.focusGap
            color: "transparent"
            border.width: LagoonTheme.focusWidth
            border.color: LagoonTheme.focus
            visible: root.visualFocus
        }
    }

    contentItem: Item {
        Row {
            anchors.centerIn: parent
            spacing: 6
            LayoutMirroring.enabled: LagoonTheme.rightToLeft

            LagoonIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.chosen
                name: "check"
                size: 18
                color: root.ink
            }
            LagoonLabel {
                id: words
                anchors.verticalCenter: parent.verticalCenter
                role: "buttonS"
                size: LagoonTheme.textSize(root.compact ? "label" : "buttonS", false)
                text: root.label
                color: root.ink
                decorative: true
                // A label too wide for the room wraps rather than spills.
                readonly property real room: root.width - 2 * LagoonTheme.space2 - root.markRoom
                width: root.width > 0 && room > 0 ? Math.min(implicitWidth, Math.ceil(room)) : implicitWidth
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
