// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import SnapAndSpell
import SnapAndSpell.Lagoon

// What Solo Play and the real board show when the children's word lists could not be read. The lists are
// part of the program, so this is a broken install and not something a child can mend: Pip says so
// kindly, and the way out is Home. There is no other game to fall back to (the free-play game of the
// earlier design was removed on 2026-12-12).
Item {
    id: root

    objectName: "noListsScreen"

    // False where the window draws the water (the shell).
    property bool showBackground: true
    // Whether the screen is on show, for the shell's focus.
    signal homeRequested

    readonly property bool compact: LagoonTheme.isCompact(width)

    // Esc and the system's back key lead home, as every screen's do.
    function back() {
        root.homeRequested();
    }

    activeFocusOnTab: true
    Keys.onEscapePressed: event => {
        root.back();
        event.accepted = true;
    }

    LagoonBackground {
        anchors.fill: parent
        visible: root.showBackground
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - 2 * LagoonTheme.space5, 520)
        spacing: LagoonTheme.space4

        Pip {
            speaks: true
            onPressed: message.again()
            Layout.alignment: Qt.AlignHCenter
            pose: "thinking"
            size: root.compact ? 96 : LagoonTheme.pipSize
        }

        SpeechBubble {
            id: message
            voiced: true
            objectName: "noListsMessage"
            Layout.alignment: Qt.AlignHCenter
            compact: root.compact
            maximumWidth: parent.width
            text: LagoonPlayWording.noListsMessage
            Accessible.name: text
        }

        LagoonLabel {
            objectName: "noListsHint"
            Layout.fillWidth: true
            role: "body"
            compact: root.compact
            color: LagoonTheme.groundInk
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: LagoonPlayWording.noListsHint
        }

        LagoonButton {
            objectName: "homeButton"
            Layout.alignment: Qt.AlignHCenter
            kind: "primary"
            target: "main"
            iconName: "home"
            text: LagoonPlayWording.home
            accessibleName: LagoonPlayWording.home
            onClicked: root.homeRequested()
        }
    }

    Component.onCompleted: root.forceActiveFocus()
}
