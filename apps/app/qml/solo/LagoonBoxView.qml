// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// The box, before a board: Pip, the treasure box, which board, and Shake. From Shake it runs the
// show - the box rocks, the lid lifts, the dice drop into the tray (motion.md) - and tells the game
// that the dice are still (GoalModel.sceneSettled()). The game makes the board meanwhile; the lid
// does not lift before it is there.
Item {
    id: root

    required property var goal
    // Whether a drag across the box shakes it, in place of a device's own shake.
    property bool dragShakes: true

    signal backRequested
    signal parentRequested

    // "closed", "shaking", "lid" or "drop".
    property string stage: "closed"
    property bool rocked: false
    property bool failed: false

    readonly property bool busy: root.stage !== "closed"
    readonly property bool compact: root.width < LagoonTheme.compactWidth || root.height < 500
    readonly property bool portrait: root.height > root.width
    // A phone on its side: Pip speaks from the bar, as on the playing screen.
    readonly property bool low: root.width > root.height && root.height < 500
    readonly property real edge: root.compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property real columnWidth: root.portrait ? root.width - 2 * root.edge
                                        : Math.min(420, Math.max(280, root.width * 0.38))
    readonly property real pipSize: root.compact ? (root.height < 500 ? 48 : 72)
                                    : root.height < 700 ? 88 : 120
    // A short window, the shorter for large text: the heading goes and Shake is lower.
    readonly property bool tight: root.height < (root.portrait ? 620 : 640) * (0.4 + 0.6 * LagoonTheme.textScale)

    // The tallest Pip's sentence may be, 0 for no limit. Not while the screen has no size yet: the limit
    // would come and go as it is laid out, and the sentence's height would chase its own tail.
    readonly property real sentenceLimit: root.width > 0 && root.height > 0 && root.tight && !root.portrait
                                          ? root.pipSize : 0

    function shake() {
        if (!root.busy && root.goal.available)
            root.goal.start();
    }

    // The show from its beginning.
    function begin() {
        root.reset();
        root.stage = "shaking";
        chest.shake();
    }

    function reset() {
        lidTimer.stop();
        settledTimer.stop();
        chest.still();
        dice.settle();
        root.rocked = false;
        root.failed = false;
        root.stage = "closed";
    }

    function lift() {
        if (root.stage !== "shaking" || !root.rocked || root.goal.state !== "shaking")
            return;
        root.stage = "lid";
        lidTimer.restart();
    }

    // Ends the show now: leaving the screen leaves the game as if it had been watched.
    function skip() {
        if (root.goal.state !== "shaking")
            return;
        lidTimer.stop();
        settledTimer.stop();
        chest.still();
        dice.settle();
        root.goal.sceneSettled();
    }

    Connections {
        target: root.goal
        function onStateChanged() {
            if (root.goal.state === "making")
                root.begin();
            else if (root.goal.state === "box")
                root.reset();
        }
        function onBoardReady() {
            root.lift();
        }
        function onBoardFailed() {
            root.reset();
            root.failed = true;
        }
    }
    Component.onCompleted: {
        if (root.goal.state === "making" || root.goal.state === "shaking") {
            root.begin();
            root.lift();
        }
    }

    Timer {
        id: lidTimer
        interval: LagoonTheme.ms(520, LagoonTheme.reduced.fade)
        onTriggered: {
            root.stage = "drop";
            dice.drop();
        }
    }
    // A moment to look at the board before it is played.
    Timer {
        id: settledTimer
        interval: LagoonTheme.ms(250, 0)
        onTriggered: root.goal.sceneSettled()
    }

    LagoonPlayBar {
        id: bar
        width: parent.width
        compact: root.compact
        onBackRequested: root.backRequested()
        onGrownUpsRequested: root.parentRequested()
    }

    // --- Pip -----------------------------------------------------------------
    Row {
        id: pipRow

        spacing: root.compact ? LagoonTheme.space2 : LagoonTheme.space4
        x: root.low ? (LagoonTheme.rightToLeft ? root.width - bar.leadingRoom - width : bar.leadingRoom)
           : root.portrait ? (root.width - width) / 2 : column.x + (column.width - width) / 2
        y: root.low ? Math.max(0, (bar.height - height) / 2)
           : root.portrait ? bar.height + (root.compact ? 0 : LagoonTheme.space2)
                           : Math.max(bar.height, column.y - height - (root.tight ? 8 : 40))
        LayoutMirroring.enabled: LagoonTheme.rightToLeft

        Pip {
            id: pip
            anchors.verticalCenter: parent.verticalCenter
            size: root.pipSize
            speaks: true
            onPressed: bubble.again()
            pose: root.stage === "shaking" ? "cheer" : root.stage === "lid" ? "look"
                  : root.stage === "drop" ? "happy" : "idle"
        }
        SpeechBubble {
            id: bubble
            objectName: "boxBubble"
            voiced: true
            anchors.verticalCenter: parent.verticalCenter
            compact: root.compact
            // Beside the box in a short window the sentence may not be taller than Pip, or it pushes the
            // choices off the screen at large text: it is drawn smaller until it fits.
            maximumHeight: root.low ? bar.height - lip : root.sentenceLimit
            maximumWidth: root.low ? root.width - bar.leadingRoom - bar.trailingRoom - root.pipSize - pipRow.spacing
                : (root.portrait ? root.width : root.columnWidth) - root.pipSize - 3 * root.edge
            text: root.stage === "shaking" ? LagoonPlayWording.shakeShake
                  : root.stage === "lid" ? LagoonPlayWording.lookInside
                  : root.stage === "drop" ? LagoonPlayWording.hereCome
                  : root.failed ? LagoonPlayWording.boardFailed : LagoonPlayWording.pickOne
        }
    }

    // --- the box, and then the dice ------------------------------------------
    Item {
        id: art

        x: root.portrait ? root.edge
                         : LagoonTheme.rightToLeft ? root.width - root.edge - width : root.edge
        y: root.portrait ? pipRow.y + pipRow.height + LagoonTheme.space3 : bar.height
        width: root.portrait ? root.width - 2 * root.edge : root.width - root.columnWidth - 3 * root.edge
        height: root.portrait ? Math.max(0, column.y - y - LagoonTheme.space3)
                              : root.height - bar.height - LagoonTheme.space4

        LagoonChest {
            id: chest
            anchors.centerIn: parent
            width: Math.min(parent.width, 660)
            height: Math.min(parent.height, width * 345 / 440)
            dice: root.goal.boardSize
            open: root.stage === "lid" || root.stage === "drop"
            opacity: root.stage === "drop" ? 0 : 1
            visible: opacity > 0
            onShaken: {
                root.rocked = true;
                root.lift();
            }

            Behavior on opacity {
                NumberAnimation { duration: LagoonTheme.ms(160, LagoonTheme.reduced.fade) }
            }

            DragHandler {
                target: null
                enabled: root.dragShakes && !root.busy
                property real from: 0
                onActiveChanged: {
                    if (active)
                        from = centroid.position.x;
                }
                onCentroidChanged: {
                    if (active && Math.abs(centroid.position.x - from) > 42)
                        root.shake();
                }
            }
        }

        LagoonPlayBoard {
            id: dice
            goal: root.goal
            width: Math.max(0, Math.min(parent.width, parent.height / 1.15, 460))
            x: (parent.width - width) / 2
            y: Math.max(0, parent.height - width - (parent.height - width) * 0.25)
            visible: root.stage === "drop"
            onDropped: settledTimer.restart()
        }
    }

    // --- which board, and Shake ----------------------------------------------
    Column {
        id: column

        x: root.portrait ? root.edge
                         : LagoonTheme.rightToLeft ? root.edge : root.width - root.edge - width
        y: root.portrait ? root.height - height - (root.compact ? LagoonTheme.space3 : LagoonTheme.space5)
           : root.low ? bar.height + Math.max(0, (root.height - bar.height - height) / 2)
                      : Math.max(bar.height + pipRow.height + LagoonTheme.space2,
                                    (root.height - height + pipRow.height) / 2)
        width: root.columnWidth
        spacing: root.tight ? LagoonTheme.space2 : root.compact ? LagoonTheme.space3 : LagoonTheme.space4

        LagoonLabel {
            width: parent.width
            role: "heading"
            compact: root.compact
            color: LagoonTheme.groundInk
            text: LagoonPlayWording.chooseBoard
            horizontalAlignment: LagoonTheme.rightToLeft ? Text.AlignRight : Text.AlignLeft
            visible: !root.tight
        }
        LagoonSizeChoice {
            width: parent.width
            compact: root.compact
            sizes: root.goal.sizes
            // Beside the box a tall window has the height for two rows of two.
            columns: !root.portrait && root.height >= 700 && !root.tight ? 2 : root.goal.sizes.length
            chosen: root.goal.boardSize
            busy: root.busy
            onPicked: size => root.goal.chooseSize(size)
        }
        LagoonLabel {
            width: parent.width
            role: "heading"
            compact: root.compact
            color: LagoonTheme.groundInk
            text: LagoonPlayWording.chooseWords
            horizontalAlignment: LagoonTheme.rightToLeft ? Text.AlignRight : Text.AlignLeft
            visible: !root.tight
        }
        LagoonLevelChoice {
            objectName: "levelChoice"
            width: parent.width
            compact: root.compact || root.tight
            // Large text or a short window leaves no height for the line under the cards.
            describes: !root.tight && LagoonTheme.textScale <= 1.2
            levels: root.goal.levels
            chosen: root.goal.level
            boardSize: root.goal.boardSize
            busy: root.busy
            onPicked: level => root.goal.level = level
        }
        Item {
            width: parent.width
            height: shakeButton.height + (root.tight ? 0 : LagoonTheme.space2)

            LagoonPlayButton {
                id: shakeButton
                objectName: "shakeButton"
                anchors.bottom: parent.bottom
                width: parent.width
                kind: "primary"
                target: "main"
                compact: root.compact || root.tight
                glyph: "shake"
                text: root.busy ? LagoonPlayWording.shakingBox : LagoonPlayWording.shake
                enabled: !root.busy && root.goal.available
                onClicked: root.shake()
            }
        }
    }
}
