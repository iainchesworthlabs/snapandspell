// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Window
import SnapAndSpell
import SnapAndSpell.Lagoon
import SnapAndSpell.Parent
import SnapAndSpell.Scan
import SnapAndSpell.Scene

// The window: a thin shell that shows the screen Navigation names. Add a screen as
// one `case` and one `Component` line, and flip its availability on Navigation in
// the same change. Back goes where the person came from (Navigation), Esc and the
// system back do what the visible back control does, and on home they do nothing.
//
// The parent area (gate, dashboard, settings, about) is one screen of it, reached
// from home and from the box by the small button in the corner. It is the parent
// area's own gate that stands in front of it; nothing here opens it.
ApplicationWindow {
    id: window

    // The parent area's controller, made by main.cpp over the program's one store,
    // which the game also works on (so a change made in the settings is what the
    // next game is made from).
    required property var parentController
    // The interface's language, made by main.cpp and applied before this window
    // is parsed: its catalogue, its layout direction and its retranslations all
    // go through it (apps/app/src/language_manager.hpp).
    required property var languageManager
    // The feedback engines, made by main.cpp: the sound, the platform's voice
    // and the haptics, behind one cue() (feedback/feedback_engine.hpp), and the
    // device's motion, which only Solo Play reads (feedback/motion_source.hpp).
    required property var feedback
    required property var motion

    // A desktop window has a size to open at and a floor under it. A phone, a
    // tablet and a browser page have neither: the window is the screen (the page)
    // and the screens are laid out for whatever size that is, in either
    // orientation (docs/design/application.md, "Window sizes").
    // main.cpp says which, from the platform the program is built for.
    property bool desktopWindow: true

    width: 1160
    height: 740
    minimumWidth: desktopWindow ? LagoonTheme.desktopMinWidth : 0
    minimumHeight: desktopWindow ? LagoonTheme.desktopMinHeight : 0
    visible: true
    title: qsTr("Snap and Spell")
    color: LagoonTheme.groundBottom
    // ApplicationWindow would inset its content by the safe area. SafeStage does that
    // instead, so that the water reaches the edges of the screen.
    topPadding: 0
    leftPadding: 0
    rightPadding: 0
    bottomPadding: 0

    // Solo Play is goal-word boards, in Lagoon. The game lives for the whole run,
    // so a board in play survives a trip to home and back, and it is kept for the
    // next run too (GoalModel.resume).
    GoalModel {
        id: goalGame
        Component.onCompleted: resume()
        // The cleared board's cue is the screen's to give, when the celebration
        // begins: after the last jewel has landed, not as the word is handed in.
        onCue: (kind, detail) => {
            if (kind !== "cleared") {
                Feedback.cue(kind, detail);
            }
        }
    }
    // The real board a grown-up set up, played the same way and kept in the same
    // progress. A game of its own, so that a board waiting in Solo Play stays.
    GoalModel {
        id: realGame
        onCue: (kind, detail) => {
            if (kind !== "cleared") {
                Feedback.cue(kind, detail);
            }
        }
        // Home shows the totals through the other game.
        onCollectionChanged: goalGame.storeEdited()
    }
    // What the Lagoon screens and components ask to be heard.
    Connections {
        target: LagoonTheme
        function onCued(kind, detail) {
            Feedback.cue(kind, detail);
        }
    }

    // Mode A, the Family Companion. The check screen's draft and the camera's
    // little lifecycle are ScanModel's; the confirmed board is the assistant's,
    // which only holds it until realGame is handed it. Both live for the run, so
    // the draft survives a trip to the parent area or home.
    //
    // The camera is made here and handed to the model, which starts it only while
    // scan.ready is shown and stops it as soon as a frame is in hand. A kit
    // without Qt Multimedia has the same object with a backend that answers
    // "no_camera", so the screen is unchanged and the typed board is the way on.
    CameraSource {
        id: scanCamera
    }
    ScanModel {
        id: scanGame
        cameraSource: scanCamera
    }
    AssistModel {
        id: assistGame
    }
    // The scanner was entered from the grown-ups' area, through its gate, and has not been left
    // since. "New board" and Back from a real board reach the same screen in a child's hands.
    property bool scanBehindGate: false

    // ---- The smoke run (--smoke): the workload a capture attaches to ------------
    // main.cpp sets this before the window is completed; the frames are counted
    // by FrameProfiler in C++, which prints the report and quits. This gives the
    // counter work: Solo Play is shown, a board is made whenever the box is
    // ready, and a board that has been played a while is put away again, so a
    // capture sees the whole cycle. The seed is fixed for a smoke run (main.cpp),
    // so the boards are the same on every run.
    property bool smoke: false

    function startSmoke() {
        Navigation.go("solo");
        smokeTimer.running = true;
    }

    // Quarter-seconds a board has been in play in a smoke run.
    property int smokePlayed: 0

    Component.onCompleted: {
        // main.cpp applied this before the engine loaded; doing it again is the
        // same language and changes nothing. Kept here so the window is right
        // even when its owner did not.
        languageManager.apply(parentController.language);
        // The one seam every cue goes through (Feedback.qml), and the
        // parent's settings that decide what a cue plays and says.
        Feedback.engine = feedback;
        feedback.settings = parentController.settings;
        if (smoke) {
            startSmoke();
        }
        if (!desktopWindow) {
            return;
        }
        // Centre the first window on the screen it opens on. Use the window's
        // own screen, not Screen.desktopAvailableWidth: that is the union of
        // every monitor, so on a multi-monitor desk it can place the window in
        // the gap between two screens (or off every one of them). The parent's
        // window geometry is not persisted yet; the default is a comfortable
        // desktop size rather than a phone-sized minimum. (Not on a phone: the
        // window there is the screen, and a floor of 900 would push the right
        // and the bottom of every screen off it.)
        const screenX = typeof Screen.virtualX === "number" ? Screen.virtualX : 0;
        const screenY = typeof Screen.virtualY === "number" ? Screen.virtualY : 0;
        const screenWidth = Screen.width > 0 ? Screen.width : width;
        const screenHeight = Screen.height > 0 ? Screen.height : height;
        if (width > screenWidth - 32) {
            width = Math.max(minimumWidth, screenWidth - 32);
        }
        if (height > screenHeight - 32) {
            height = Math.max(minimumHeight, screenHeight - 32);
        }
        x = screenX + Math.max(0, Math.round((screenWidth - width) / 2));
        y = screenY + Math.max(0, Math.round((screenHeight - height) / 2));
    }

    Timer {
        id: smokeTimer
        interval: 250
        repeat: true
        running: false
        onTriggered: {
            if (!goalGame.available) {
                return;
            }
            if (goalGame.state === "box") {
                window.smokePlayed = 0;
                goalGame.start();
            } else if (goalGame.state === "playing") {
                // A few seconds of the board, and then the box again.
                if (++window.smokePlayed >= 12) {
                    goalGame.back();
                }
            }
        }
    }

    // What the parent chooses for the whole program: the Motion setting (Reduced
    // forces reduced motion on; System follows what the operating system asks
    // for, SystemMotion), the Text size, the Colour scheme (System follows the
    // operating system), the interface's direction (the screens' positioners,
    // icons and the split read it; the window's anchors follow the same choice
    // through LayoutMirroring on the shell) and the language, for which bundled
    // face a glyph the house faces lack is drawn in.
    Binding {
        target: LagoonTheme
        property: "reducedMotion"
        value: LagoonTheme.reducedFor(window.parentController.motion, SystemMotion.reduced)
    }
    Binding {
        target: LagoonTheme
        property: "textScale"
        value: window.parentController.textScale
    }
    Binding {
        target: LagoonTheme
        property: "colourScheme"
        value: window.parentController.colourScheme
    }
    Binding {
        target: LagoonTheme
        property: "rightToLeft"
        value: window.languageManager.rightToLeft
    }
    Binding {
        target: LagoonTheme
        property: "language"
        value: window.languageManager.code
    }
    Binding {
        target: goalGame
        property: "helpLevel"
        value: window.parentController.helpLevel
    }
    Binding {
        target: realGame
        property: "helpLevel"
        value: window.parentController.helpLevel
    }

    // A setting the parent changed, or a reset, is read by the next game.
    Connections {
        target: window.parentController
        function onStoreEdited() {
            goalGame.storeEdited();
            realGame.storeEdited();
        }
        // The Language setting is applied at once: the catalogue is installed and
        // this window's direction and every qsTr binding follow. The board and its
        // letters do not move: they are the same English board in every language.
        // The sound, speech and feedback settings are read by the next cue.
        function onSettingsChanged() {
            window.feedback.settings = window.parentController.settings;
            window.languageManager.apply(window.parentController.language);
        }
    }

    // Pip's sentences are said in the language they are written in.
    Binding {
        target: window.feedback
        property: "language"
        value: window.languageManager.code
    }

    // The music bed plays on Home, the box and My jewels, and not on a board or in
    // the grown-ups' screens (docs/design/lagoon/sound.md). Whether it plays at all
    // is the parent's Music setting, which the engine reads with the others.
    Binding {
        target: window.feedback
        property: "musicWanted"
        value: Navigation.screen === "home" || Navigation.screen === "jewels"
               || (Navigation.screen === "solo" && goalGame.state === "box")
    }
    // One screen giving way to another is heard.
    Connections {
        target: Navigation
        function onScreenChanged() {
            Feedback.cue("screen", "");
            // The gate is open only while the parent area is on show, however it
            // was left: Back from anywhere else must find it shut.
            if (Navigation.screen !== "parent") {
                window.parentController.lock();
            }
            if (Navigation.screen !== "scan") {
                window.scanBehindGate = false;
            }
        }
    }

    // The water over the whole window, and the screens inside the device's safe area.
    // The water stays still while one screen gives way to the next.
    SafeStage {
        anchors.fill: parent
        focus: true

        // Esc, and the system's back key, go back. A screen that has a deeper state
        // (a path being made, a sheet) takes the key first and lets it through when it
        // has nothing to undo.
        FocusScope {
            id: shell
            anchors.fill: parent
            focus: true

            // Hebrew and Yiddish read right to left: the window's layout follows, and
            // its children inherit the mirroring (anchors flip, RTL layouts order their
            // children from the right). The board containers switch it off again where
            // a mirrored anchor would move a tile (qml/solo/FlatBoard.qml).
            LayoutMirroring.enabled: window.languageManager.rightToLeft
            LayoutMirroring.childrenInherit: true

            // Solo Play's screen is made once, at start-up, and kept for the run, so a
            // board in play is there on the next visit. Hidden, it is not drawn.
            Loader {
                id: soloScreen

                anchors.fill: parent
                opacity: 0
                visible: opacity > 0
                enabled: Navigation.screen === "solo"
                // Without the children's lists there is no game to play: a kind message.
                sourceComponent: goalGame.available ? goalSoloComponent : noListsComponent
            }

            // The screen on show, untyped: a screen with a deeper state has a back().
            readonly property var current: Navigation.screen === "solo" ? soloScreen.item : screens.item

            function goBack() {
                if (current && typeof current.back === "function") {
                    current.back();
                } else {
                    Navigation.back();
                }
            }

            Keys.onEscapePressed: event => {
                if (Navigation.screen !== "home") {
                    goBack();
                    event.accepted = true;
                }
            }
            Keys.onBackPressed: event => {
                if (Navigation.screen !== "home") {
                    goBack();
                    event.accepted = true;
                }
            }

            Loader {
                id: screens
                anchors.fill: parent
                focus: true
                // Not asynchronous: that leaves the water bare for twice as long as making
                // the screen takes (seconds, in a Debug build). The screen being left stays
                // until the next is whole (screens.arrive_whole holds this).
                asynchronous: false
                visible: Navigation.screen !== "solo"
                // Each screen arrives as Lagoon's screens do (LagoonEntrance) rather than
                // replacing the last in one frame, and takes the keyboard.
                onLoaded: {
                    Profiler.begin("ui.screen");
                    if (Navigation.screen !== "solo") {
                        // Later: on the way back the screen changes before the history does,
                        // which is what says the direction.
                        Qt.callLater(shell.showScreen);
                        (item as Item).forceActiveFocus();
                    }
                    Profiler.end();
                }
                sourceComponent: {
                    switch (Navigation.screen) {
                    case "solo":
                        return null;
                    case "scan":
                        return scanScreen;
                    case "assist":
                        // The check screen only confirms a square board, which is all the goal
                        // screens draw; without the lists there is no game to play it in.
                        return goalGame.available ? realBoardScreen : noListsComponent;
                    case "parent":
                        return parentScreen;
                    case "jewels":
                        return jewelsScreen;
                    default:
                        return homeScreen;
                    }
                }
            }

            // The boards played, over whichever screen asked (Home's "My boards"). It
            // fills the window, so its scrim covers the app bar too.
            LagoonHistorySheet {
                id: boardsSheet
                anchors.fill: parent
                // The last boards, made and real, the last one left first. Both models read the one
                // goal progress file, so either has them all; both are read so that this is worked out
                // again when either says it has a new one.
                function earlierBoards() {
                    const lists = [goalGame.earlierBoards, realGame.earlierBoards];
                    return Array.from(lists[0].length >= lists[1].length ? lists[0] : lists[1]);
                }
                goal: goalGame.available ? ({"earlierBoards": earlierBoards()}) : null
                onOpenChanged: {
                    if (!open && screens.item) {
                        (screens.item as Item).forceActiveFocus();
                    }
                }
            }

            // Which way the last move went, for the transition: back, or on.
            property string direction: "forward"
            property int depth: 0

            LagoonEntrance {
                id: screensEntrance
                target: screens
            }
            LagoonEntrance {
                id: soloEntrance
                target: soloScreen
            }

            // Solo Play arrives and leaves, and takes the keyboard when it is shown.
            function showScreen() {
                if (Navigation.screen !== "solo") {
                    screensEntrance.enter(shell.direction);
                }
            }

            function showSolo() {
                if (Navigation.screen === "solo") {
                    soloEntrance.enter(shell.direction);
                    (soloScreen.item as Item).forceActiveFocus();
                } else if (soloScreen.opacity > 0) {
                    soloEntrance.leave();
                }
            }

            Connections {
                target: Navigation

                function onHistoryChanged() {
                    shell.direction = Navigation.history.length < shell.depth ? "back" : "forward";
                    shell.depth = Navigation.history.length;
                }
                // After the history has been set too, which goes second on the way back.
                function onScreenChanged() {
                    Qt.callLater(shell.showSolo);
                }
            }
        }
    }

    Component {
        id: goalSoloComponent
        LagoonSoloScreen {
            goal: goalGame
            // The device's motion (Qt Sensors on a tablet; unavailable on these
            // desktops, where the drag stands in), and the parent's switch for it.
            motionSource: window.motion
            shakeEnabled: window.parentController.settings.shake === true
            guidesFirstGame: !window.smoke
            // The window draws the water, behind the safe area too.
            showBackground: false
            onHomeRequested: Navigation.home()
            onParentRequested: Navigation.go("parent")
        }
    }
    Component {
        id: noListsComponent
        LagoonNoListsScreen {
            showBackground: false
            onHomeRequested: Navigation.home()
        }
    }

    Component {
        id: homeScreen
        LagoonHome {
            controller: window.parentController
            goal: goalGame.available ? goalGame : null
            showBackground: false
            // The box has the choice of board size.
            showSizeChoice: false
            // It arrives as every screen here does, by the shell's transition.
            entersItself: false
            onSoloRequested: Navigation.go("solo")
            onParentRequested: Navigation.go("parent")
            onCollectionRequested: Navigation.go("jewels")
            // The boards played: a sheet over Home itself, so the child is not
            // taken into the box to look at a list. Back, Escape and Close
            // return to Home.
            onBoardsRequested: boardsSheet.open = true
            // Pip arrives.
            Component.onCompleted: Feedback.cue("pip", "")
        }
    }
    Component {
        id: jewelsScreen
        LagoonJewelsScreen {
            controller: window.parentController
            showBackground: false
            onClosed: Navigation.back()
            onPlayRequested: Navigation.go("solo")
        }
    }
    Component {
        id: scanScreen
        // Mode A: the camera's ready screen and the check screen are one screen
        // (LagoonScanScreen); the check screen's "Yes, play" hands the confirmed
        // board to the assistant and shows it.
        LagoonScanScreen {
            scan: scanGame
            assist: assistGame
            behindGate: window.scanBehindGate
            rightToLeft: window.languageManager.rightToLeft
            showBackground: false
            // Back from scan.ready goes home; from the check screen it is "Read
            // again", which the screen handles itself.
            onClosed: Navigation.back()
            onPlayRequested: Navigation.go("assist")
        }
    }
    Component {
        id: realBoardScreen
        LagoonRealBoardScreen {
            assist: assistGame
            goal: realGame
            rightToLeft: window.languageManager.rightToLeft
            showBackground: false
            onClosed: Navigation.back()
            onHomeRequested: Navigation.home()
            onNewBoardRequested: {
                scanGame.readAgain();
                Navigation.go("scan");
            }
        }
    }
    Component {
        id: parentScreen
        // Back goes where the person came from, home or the box.
        LagoonParentArea {
            controller: window.parentController
            feedback: window.feedback
            rightToLeft: window.languageManager.rightToLeft
            showBackground: false
            onClosed: Navigation.back()
            // The scanner is an adult workflow behind the gate, which shuts
            // again on the way there: Back from it lands on the gate.
            onScanRequested: {
                window.scanBehindGate = true;
                Navigation.go("scan");
            }
        }
    }
}
