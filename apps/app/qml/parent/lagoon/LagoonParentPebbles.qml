// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell.Lagoon

// A level as three pebbles, each taller than the last: one, two or three of them lit. The level's name
// beside it says it in words. It does not mirror: it is a scale.
Item {
    id: root

    property int lit: 1
    property color outline: LagoonTheme.text

    implicitWidth: 33
    implicitHeight: 17
    Accessible.ignored: true

    Repeater {
        model: 3
        Rectangle {
            required property int index
            // Placed from the left whatever the language reads.
            x: index * 12
            y: root.height - height
            width: 9
            height: 9 + 4 * index
            radius: width / 2
            color: index < root.lit ? LagoonTheme.primary : "transparent"
            border.width: 2
            border.color: root.outline
        }
    }
}
