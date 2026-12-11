// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// The level chip (docs/design/lagoon/DESIGN.md, section 7): a dark pill with three pebbles, one, two or
// three of them lit, and the level's name. A grown-up picks the level; the child sees it and cannot
// change it, so this is a picture with words and takes no press.
Rectangle {
    id: root

    // "starter", "explorer" or "open".
    property string level: "starter"
    property bool compact: false

    readonly property int pebbles: level === "explorer" ? 2 : level === "open" ? 3 : 1
    readonly property string title: LagoonHomeWording.levelName(root.level)

    implicitWidth: row.implicitWidth + 2 * LagoonTheme.space3
    implicitHeight: Math.max(36, label.implicitHeight + 2 * LagoonTheme.space2)
    radius: height / 2
    // Dark enough on a panel and on the water for the pale name.
    color: LagoonTheme.alpha(LagoonTheme.shadow, 0.86)

    Accessible.role: Accessible.StaticText
    Accessible.name: LagoonHomeWording.levelDescription(root.level)

    Row {
        id: row
        anchors.centerIn: parent
        spacing: LagoonTheme.space2

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: LagoonTheme.space1

            Repeater {
                model: 3

                Rectangle {
                    id: pebble
                    required property int index
                    readonly property bool lit: pebble.index < root.pebbles

                    objectName: "pebble"
                    width: 12
                    height: 12
                    radius: 6
                    color: pebble.lit ? LagoonTheme.primary : "transparent"
                    border.width: pebble.lit ? 0 : LagoonTheme.edgeControl
                    border.color: LagoonTheme.quietEdge
                }
            }
        }
        LagoonLabel {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            role: "label"
            compact: root.compact
            text: root.title
            color: LagoonTheme.shine
            decorative: true
        }
    }
}
