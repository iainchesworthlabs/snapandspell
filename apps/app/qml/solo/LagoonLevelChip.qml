// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// The level of the board: a dark pill with three pebbles, one, two or three lit, and the level's
// name. It only says; the child picks the level in the box, before the next board.
Rectangle {
    id: root

    // "starter", "explorer" or "open".
    property string level: "starter"
    property bool compact: false
    // The size of the board the level is for, which sets how long its words are.
    property int boardSize: 3

    // False where the bar has no room for the name; the pebbles and the spoken name stay.
    property bool nameShown: true

    // How wide the chip is with its name.
    readonly property real fullWidth: 33 + (root.compact ? 6 : 10) + name.implicitWidth + (root.compact ? 20 : 32)
    readonly property int lit: root.level === "open" ? 3 : root.level === "explorer" ? 2 : 1

    implicitWidth: row.implicitWidth + (root.compact ? 20 : 32)
    implicitHeight: Math.max(root.compact ? 32 : 40, name.lineHeight + 8)
    radius: height / 2
    color: LagoonTheme.alpha(LagoonTheme.shadow, 0.38)

    Accessible.role: Accessible.StaticText
    Accessible.name: LagoonPlayWording.levelDescription(root.level)
    Accessible.description: LagoonPlayWording.levelWords(root.level, root.boardSize)

    Row {
        id: row
        anchors.centerIn: parent
        spacing: root.compact ? 6 : 10
        LayoutMirroring.enabled: LagoonTheme.rightToLeft

        LagoonLevelPebbles {
            anchors.verticalCenter: parent.verticalCenter
            lit: root.lit
        }
        LagoonLabel {
            id: name
            anchors.verticalCenter: parent.verticalCenter
            role: "buttonS"
            size: LagoonTheme.textSize("buttonS", false) * (root.compact ? 0.84 : 1)
            color: LagoonTheme.groundInk
            text: LagoonPlayWording.levelName(root.level)
            decorative: true
            visible: root.nameShown
        }
    }
}
