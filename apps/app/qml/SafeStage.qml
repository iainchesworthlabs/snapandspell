// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// The window's two layers: Lagoon's water over the whole of it, and everything else inside the
// device's safe area (the notch or the Dynamic Island, the rounded corners, the home indicator, the
// status bar). The one background there is, so no seam can show where the safe area ends: a screen
// shown in here is told not to draw its own (`showBackground: false`).
//
// Whoever shows this must give it the whole window. ApplicationWindow pads its content by the safe
// area unless its paddings are set to 0.
FocusScope {
    id: root

    default property alias content: inside.data
    readonly property alias inside: inside

    LagoonBackground {
        objectName: "stageBackground"
        anchors.fill: parent
    }

    FocusScope {
        id: inside
        anchors.fill: parent
        anchors.leftMargin: root.SafeArea.margins.left
        anchors.rightMargin: root.SafeArea.margins.right
        anchors.topMargin: root.SafeArea.margins.top
        anchors.bottomMargin: root.SafeArea.margins.bottom
        focus: true
    }
}
