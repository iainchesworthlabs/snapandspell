// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// The soft drop under an object: a few faint rounded rectangles, each a little larger than the last.
// No blur effect and no image, so it costs a few quads, stays sharp at any size and draws the same in the
// software renderer. Fill the object it falls from and put it behind (the first child).
Item {
    id: root

    property real radius: 0
    property real dropY: 8
    property real blur: 14
    property real strength: 0.30
    readonly property int layers: 6

    Repeater {
        model: root.strength > 0 ? root.layers : 0

        Rectangle {
            required property int index
            // From a quarter of the blur inside the outline to half of it outside.
            readonly property real spread: root.blur * (-0.25 + 0.75 * index / (root.layers - 1))

            x: -spread
            y: root.dropY - spread
            width: root.width + 2 * spread
            height: root.height + 2 * spread
            radius: Math.max(0, Math.min(root.radius + spread, height / 2))
            color: LagoonTheme.shadow
            opacity: root.strength / root.layers
        }
    }
}
