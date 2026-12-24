// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick
import SnapAndSpell

// The words of Lagoon's Home. What the earlier design already said is taken with the context the
// catalogues file it under (qsTranslate), so it is translated already; only what is new is a qsTr of
// this file's own.
QtObject {
    id: root

    // The name of the game, which every language leaves as it is.
    readonly property string gameName: qsTranslate("Home", "Snap and Spell")

    readonly property string greeting: qsTr("Hello! Do you want to play?")

    readonly property string playTitle: qsTranslate("HomeWording", "Play on my own")
    readonly property string playSubtitle: qsTranslate("Home", "Shake the box. Find words. Collect jewels.")
    readonly property string play: qsTranslate("Home", "Play")

    readonly property string myJewels: qsTranslate("AppBar", "My jewels")
    readonly property string earlierBoards: qsTranslate("SoloWording", "Earlier boards")

    readonly property string forGrownUps: qsTranslate("HomeWording", "For grown-ups")
    readonly property string realBoard: qsTranslate("HomeWording", "Play with a real board")
    readonly property string realBoardHint: qsTranslate("Home", "Use the camera, or type the board. A grown-up sets this up.")
    readonly property string carryOn: qsTranslate("Home", "Continue")

    readonly property string stays: qsTranslate("Home", "Everything stays on this device.")

    readonly property string boardSize: qsTranslate("ParentWording", "Board size")
    // On a choice, and what a screen reader says for it.
    function sizeLabel(size) {
        return qsTranslate("JewelsWording", "%1 × %2").arg(size).arg(size);
    }
    function sizeName(size) {
        return qsTranslate("SoloWording", "%1 by %1 board").arg(size);
    }

    readonly property string starter: qsTr("Starter")
    readonly property string explorer: qsTr("Explorer")
    readonly property string open: qsTr("Open", "the level with no goal words")
    function levelName(level) {
        return level === "explorer" ? root.explorer : level === "open" ? root.open : root.starter;
    }
    function levelDescription(level) {
        return qsTr("Level: %1").arg(root.levelName(level));
    }
}
