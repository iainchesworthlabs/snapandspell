// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// The level a grown-up set: a dark pill with three pebbles, one, two or three lit, and the level's
// name. The child can read it and cannot change it.
Rectangle {
    id: root

    // "starter", "explorer" or "open".
    property string level: "starter"
    property bool compact: false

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

    Row {
        id: row
        anchors.centerIn: parent
        spacing: root.compact ? 6 : 10
        LayoutMirroring.enabled: LagoonTheme.rightToLeft

        // The pebbles run left to right in every language.
        Row {
            anchors.verticalCenter: parent.verticalCenter
            height: 17
            spacing: 3
            LayoutMirroring.enabled: false

            Repeater {
                model: 3

                Rectangle {
                    required property int index
                    readonly property bool on: index < root.lit

                    anchors.bottom: parent.bottom
                    width: 9
                    height: 9 + 4 * index
                    radius: width / 2
                    color: on ? LagoonTheme.primary : "transparent"
                    border.width: 2
                    border.color: on ? LagoonTheme.primary : LagoonTheme.groundInk
                }
            }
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
