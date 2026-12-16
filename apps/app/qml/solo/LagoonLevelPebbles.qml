// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell.Lagoon

// A level as three pebbles, each taller than the last, one, two or three of them lit. They run left
// to right in every language: it is a scale, not text.
Row {
    id: root

    property int lit: 1
    // The outline of a pebble that is not lit.
    property color outline: LagoonTheme.groundInk

    height: 17
    spacing: 3
    LayoutMirroring.enabled: false
    Accessible.ignored: true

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
            border.color: on ? LagoonTheme.primary : root.outline
        }
    }
}
