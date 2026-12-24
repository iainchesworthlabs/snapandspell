// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

// The sentences the Lagoon scanner and real-board screens add to ScanWording, which they use for
// everything that has not changed. What Pip says is one sentence of eight words or fewer
// (docs/design/lagoon/DESIGN.md, section 9).
QtObject {
    id: root

    readonly property string setUpTitle: qsTr("Set up a board")

    // The headline over the camera's problem. ScanWording has the sentence under it, and the headline
    // for a camera that is not there.
    readonly property string cameraRefusedTitle: qsTr("Camera not allowed")
    readonly property string cameraBrokenTitle: qsTr("Camera did not start")

    //: A button for a grown-up: opens this app's page in the device's settings, to allow the camera.
    readonly property string openSettings: qsTr("Open settings")

    function cameraHeadline(code) {
        switch (code) {
        case "permission":
        case "permission_denied":
            return root.cameraRefusedTitle;
        case "already_running":
        case "failed":
            return root.cameraBrokenTitle;
        default:
            return ScanWording.noCamera;
        }
    }

    //: The button that lights the tile a word starts on.
    readonly property string helpMe: qsTr("Help me")

    // --- Pip, on a real board --------------------------------------------------
    readonly property string pipAsk: qsTr("How many can you find?")
    readonly property string pipFound: qsTr("You found it!")
    //: A word that is already on the list was traced again.
    readonly property string pipAgain: qsTr("You have that one!")
    readonly property string pipMiss: qsTr("Hmm, not that one.")
    //: The help lit the tile a word starts on.
    readonly property string pipStart: qsTr("Start at the tile that glows.")

    //: How many words are on the list, for a screen reader.
    function wordCount(count) {
        return qsTr("%n word(s) found", "", count);
    }
}
