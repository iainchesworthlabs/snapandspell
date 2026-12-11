// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// assist.playing with goal words: the real board a grown-up confirmed, played as Solo Play plays a
// board it made. The playing screen, the summary and the earlier boards are Solo Play's own
// (LagoonPlayView, LagoonSummaryView, LagoonHistorySheet); the words to find are the ones the board
// holds (GoalModel.playBoard), and what is found is kept as it is for any goal board.
//
// `assist` has the confirmed board and the boards the store kept from before; its own round is
// discarded, so nothing is counted twice. `goal` is a GoalModel of the real board's own, so that a
// board waiting in Solo Play stays where it is. Back keeps this board for the next "Yes, play".
FocusScope {
    id: root

    required property AssistModel assist
    required property var goal

    // Back: to the check screen the person came from.
    signal closed
    // A new round: the scan screen, from the start.
    signal newBoardRequested
    signal homeRequested

    property bool rightToLeft: LagoonTheme.rightToLeft
    // False where the window draws the water itself, behind the safe area too.
    property bool showBackground: true

    readonly property string page: root.goal.state === "resting" ? "summary" : "play"
    // Every word of the board on the summary was found.
    property bool wasCleared: false

    LayoutMirroring.enabled: root.rightToLeft
    LayoutMirroring.childrenInherit: true

    // The visible way back, Esc and the system back: the earlier boards close first.
    function back() {
        if (history.open) {
            history.open = false;
            return;
        }
        playView.settle();
        root.goal.again();
        root.closed();
    }

    function newBoard() {
        playView.settle();
        root.goal.back();
        root.goal.again();
        root.newBoardRequested();
    }

    function takeKeys() {
        if (root.page === "play")
            playView.forceActiveFocus();
        else
            root.forceActiveFocus();
    }
    onPageChanged: root.takeKeys()

    Component.onCompleted: {
        if (!root.goal.playBoard(root.assist.rows, root.assist.columns, root.assist.tiles)) {
            Qt.callLater(root.closed);
            return;
        }
        root.assist.discard();
    }

    Connections {
        target: root.goal
        function onStateChanged() {
            if (root.goal.state === "cleared")
                root.wasCleared = true;
            else if (root.goal.state === "playing")
                root.wasCleared = false;
        }
    }

    LagoonBackground {
        anchors.fill: parent
        visible: root.showBackground
    }

    LagoonPage {
        objectName: "playPage"
        anchors.fill: parent
        shown: root.page === "play"

        LagoonPlayView {
            id: playView
            objectName: "playView"
            anchors.fill: parent
            goal: root.goal
            motion: flights
            realBoard: true
            focus: true
            onBackRequested: root.back()
            onBoardsRequested: history.open = true
        }
    }

    LagoonPage {
        objectName: "summaryPage"
        anchors.fill: parent
        shown: root.page === "summary"
        arrives: "sheet"

        LagoonSummaryView {
            objectName: "summaryView"
            anchors.fill: parent
            goal: root.goal
            cleared: root.wasCleared
            againText: ScanWording.newBoard
            onClosed: root.back()
            onPlayAgain: root.newBoard()
            onHomeRequested: {
                root.goal.again();
                root.homeRequested();
            }
        }
    }

    MotionLayer {
        id: flights
        objectName: "motionLayer"
        anchors.fill: parent
    }

    LagoonHistorySheet {
        id: history
        objectName: "realHistory"
        anchors.fill: parent
        goal: root.goal
        older: root.assist.history
        onOpenChanged: {
            if (!open)
                root.takeKeys();
        }
    }
}
