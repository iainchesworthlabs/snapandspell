// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// The question asked when "Start playing" is pressed with ringed tiles left, in Lagoon
// (RingedQuestion.qml's behaviour). Escape and the scrim mean "look again", the safe answer.
ScanLagoonSheet {
    id: root

    signal checkThem
    signal playAnyway

    title: ScanWording.ringedTitle
    onClose: root.checkThem()

    RowLayout {
        Layout.fillWidth: true
        spacing: LagoonTheme.space3

        // The same mark the ringed tiles wear.
        Rectangle {
            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            radius: 18
            color: LagoonTheme.selected

            LagoonIcon {
                anchors.centerIn: parent
                name: "question"
                size: 24
                color: LagoonTheme.selectedInk
            }
        }
        LagoonLabel {
            Layout.fillWidth: true
            role: "body"
            text: ScanWording.ringedBody
            wrapMode: Text.WordWrap
        }
    }

    ScanLagoonButton {
        Layout.fillWidth: true
        Layout.topMargin: LagoonTheme.space2
        kind: "primary"
        target: "child"
        onLight: true
        compact: root.compact
        glyph: "check"
        text: ScanWording.checkThem
        onClicked: root.checkThem()
    }
    ScanLagoonButton {
        Layout.fillWidth: true
        Layout.bottomMargin: 4
        target: "child"
        onLight: true
        compact: root.compact
        text: ScanWording.playAnyway
        onClicked: root.playAnyway()
    }
}
