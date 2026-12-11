// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// A setting: its name, what it does, and its control, beside the words where both fit and under them
// where they do not (a narrow window, a long language, a large text size). A line divides it from the row
// above.
Item {
    id: root

    property string title
    property string hint
    property bool divider: true
    property bool compact: false
    // The width the control would take on one line; 0 puts it under the words.
    property real controlWidth: 0
    default property alias control: slot.data

    readonly property real textWidth: Math.max(name.implicitWidth,
                                               root.hint.length > 0 ? 230 * LagoonTheme.textScale : 0)
    readonly property bool under: controlWidth <= 0 || textWidth + controlWidth + LagoonTheme.space5 > width

    implicitHeight: grid.implicitHeight + 2 * (compact ? 10 : LagoonTheme.space3)

    Rectangle {
        width: parent.width
        height: LagoonTheme.edgeControl
        color: LagoonTheme.alpha(LagoonTheme.edge, 0.30)
        visible: root.divider
    }

    GridLayout {
        id: grid
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        columns: root.under ? 1 : 2
        columnSpacing: LagoonTheme.space5
        rowSpacing: LagoonTheme.space2

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            LagoonLabel {
                id: name
                Layout.fillWidth: true
                role: "buttonS"
                size: LagoonTheme.textSize(root.compact ? "label" : "buttonS", false) + 1
                text: root.title
                wrapMode: Text.WordWrap
            }
            LagoonLabel {
                Layout.fillWidth: true
                visible: root.hint.length > 0
                role: "caption"
                text: root.hint
                color: LagoonTheme.textSoft
                wrapMode: Text.WordWrap
            }
        }

        ColumnLayout {
            id: slot
            Layout.fillWidth: root.under
            Layout.preferredWidth: root.under ? root.width : root.controlWidth
            spacing: LagoonTheme.space2
        }
    }
}
