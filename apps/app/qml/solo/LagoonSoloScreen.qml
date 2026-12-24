// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// Solo Play in Lagoon: goal-word boards, from the box to the summary (docs/design/lagoon/
// DESIGN.md). The game is a GoalModel; its state says which page shows: the box (and the shake and
// the drop), the playing screen (and the cleared board's celebration), or the summary. What flies
// is on one layer above all three, so a celebration survives the change of page.
//
// Leaving the screen (to Home or the grown-ups' area) keeps the board in play for the next visit; anything
// still moving is finished. Back, by contrast, steps back through the pages: board, box, Home.
FocusScope {
    id: root

    required property var goal
    property bool shakeEnabled: true
    property var motionSource: null
    // False where the window draws the water itself, behind the safe area too.
    property bool showBackground: true
    // Whether a child who has found nothing yet is shown how to make a first word.
    property bool guidesFirstGame: false

    signal homeRequested
    signal parentRequested

    readonly property string goalState: root.goal.state
    readonly property string page: root.goalState === "playing" || root.goalState === "cleared" ? "play"
                                   : root.goalState === "resting" ? "summary" : "box"
    readonly property bool motionNeeded: root.motionSource !== null && root.enabled && root.visible
                                         && root.shakeEnabled && root.page === "box"
    // Every word of the board on the summary was found.
    property bool wasCleared: false

    LayoutMirroring.enabled: LagoonTheme.rightToLeft
    LayoutMirroring.childrenInherit: true

    // One step back is one screen back: a board goes back to the box (where the size is chosen, and
    // a board in play is put away with what was found on it), the summary goes to the box, and only
    // the box goes home. Nothing is left waiting behind Home's Play button.
    function back() {
        switch (root.goalState) {
        case "making":
        case "shaking":
        case "playing":
            root.goal.back();
            break;
        case "cleared":
            playView.settle();
            root.goal.again();
            break;
        case "resting":
            root.goal.again();
            break;
        default:
            root.homeRequested();
        }
    }

    function syncMotion() {
        if (root.motionSource === null)
            return;
        root.motionSource.shakeEnabled = root.shakeEnabled;
        root.motionSource.active = root.motionNeeded;
    }
    onMotionSourceChanged: root.syncMotion()
    onMotionNeededChanged: root.syncMotion()
    onShakeEnabledChanged: root.syncMotion()
    Component.onCompleted: root.syncMotion()

    // The keyboard goes where the page needs it.
    function takeKeys() {
        if (root.page === "play")
            playView.forceActiveFocus();
        else
            root.forceActiveFocus();
    }
    onPageChanged: root.takeKeys()

    onVisibleChanged: {
        if (!root.visible) {
            boxView.skip();
            playView.settle();
            flights.stop();
        }
    }

    Connections {
        target: root.goal
        function onStateChanged() {
            if (root.goalState === "cleared")
                root.wasCleared = true;
            else if (root.goalState === "playing")
                root.wasCleared = false;
            else if (root.goalState === "making" || root.goalState === "box")
                flights.stop();
        }
    }
    Connections {
        target: root.motionSource
        ignoreUnknownSignals: true
        function onShakeDetected() {
            if (root.enabled && root.visible && root.shakeEnabled && root.goalState === "box")
                boxView.shake();
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space && root.goalState === "box") {
            boxView.shake();
            event.accepted = true;
        }
    }

    LagoonBackground {
        anchors.fill: parent
        visible: root.showBackground
    }

    LagoonPage {
        id: boxPage
        objectName: "boxPage"
        anchors.fill: parent
        shown: root.page === "box"
        arrives: "back"

        LagoonBoxView {
            id: boxView
            objectName: "boxView"
            anchors.fill: parent
            goal: root.goal
            dragShakes: root.shakeEnabled && !(root.motionSource !== null && root.motionSource.available)
            onBackRequested: root.back()
            onParentRequested: root.parentRequested()
        }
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
            guidesFirstGame: root.guidesFirstGame
            focus: true
            onBackRequested: root.back()
            onParentRequested: root.parentRequested()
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
            onClosed: root.goal.again()
            onPlayAgain: root.goal.start()
            onSizeRequested: root.goal.again()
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
}
