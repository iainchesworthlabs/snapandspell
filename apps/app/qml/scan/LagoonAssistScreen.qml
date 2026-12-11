// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell.Lagoon

// assist.playing in Lagoon (docs/design/lagoon: assist, assist-tracing). It takes the place of
// AssistScreen.qml: the same model, the same two signals and the same back(), and the same
// behaviour. A real board is played as the design's Open level, any word counts: Pip, the words
// found, the board, and Help me, Clear and Done. Earlier boards and New board are in the top bar.
//
// Upright, Pip and the words are over the board and the actions under the thumbs. On its side, the
// board takes the height on the leading side and the rest stands beside it; right to left swaps
// the sides, and the board's letters stay where they are.
FocusScope {
    id: root

    required property AssistModel assist

    // Back: to the check screen the person came from (the board is recorded).
    signal closed
    // A new round: the scan screen, from the start.
    signal newBoardRequested

    property bool rightToLeft: LagoonTheme.rightToLeft
    // False where the window draws the water itself, behind the safe area too.
    property bool showBackground: true
    readonly property bool mirrored: LayoutMirroring.enabled

    readonly property bool wide: width > height
    readonly property bool shortWindow: wide && height < 500
    readonly property bool compact: LagoonTheme.isCompact(Math.min(width, height))
    readonly property bool small: compact || shortWindow
    // A small phone held upright with a big board: Pip shrinks, the list loses its heading and
    // Done its extra height, so that the board's tiles keep their 48.
    readonly property bool crowded: !wide && height < 700 && assist.columns >= 5
    readonly property real edge: small ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property real gap: crowded ? 4 : small ? LagoonTheme.space2 : LagoonTheme.space4

    readonly property real boardX: board.x
    readonly property real panelX: wordList.x

    // --- what Pip is saying ------------------------------------------------------
    // "found", "again", "miss" or "": what the last word handed in did, for a moment.
    property string moment: ""
    // How long the word being traced was, to say when that changes.
    property int traced: 0
    readonly property string spelled: root.assist.path.map(index => root.assist.tiles[index] || "")
                                                      .join("").toLowerCase()
    readonly property string pipLine: root.spelled !== "" ? root.spelled
        : root.moment === "found" ? LagoonScanWording.pipFound
        : root.moment === "again" ? LagoonScanWording.pipAgain
        : root.moment === "miss" ? LagoonScanWording.pipMiss
        : root.assist.litTile >= 0 ? LagoonScanWording.pipStart : LagoonScanWording.pipAsk
    readonly property string pipPose: root.spelled !== "" ? "look"
        : root.moment === "found" ? "cheer"
        : root.moment === "miss" || (root.moment === "" && root.assist.litTile >= 0) ? "thinking" : "happy"

    LayoutMirroring.enabled: root.rightToLeft
    LayoutMirroring.childrenInherit: true

    activeFocusOnTab: true

    Component.onDestruction: root.assist.leave()

    // The visible way back, Esc and the system back: the history closes first.
    function back() {
        if (history.open) {
            history.open = false;
            return;
        }
        motion.stop();
        root.assist.leave();
        root.closed();
    }

    function newBoard() {
        motion.stop();
        root.assist.leave();
        root.newBoardRequested();
    }

    function askForHelp() {
        root.moment = "";
        const before = root.assist.litTile;
        root.assist.askHelp();
        if (root.assist.litTile >= 0 && root.assist.litTile !== before) {
            LagoonTheme.cue("hint");
        }
    }

    Timer {
        id: momentTimer
        interval: LagoonTheme.pip.cheerHold
        onTriggered: root.moment = ""
    }

    Connections {
        target: root.assist

        function onTraced(kind, path, word, tier, stars, again) {
            if (kind === "word") {
                root.moment = again ? "again" : "found";
                if (again) {
                    wordList.wiggle(word);
                } else {
                    pip.cheer(1);
                    // The list has the new word after this turn; the star flies to it.
                    const from = board.tileItem(path[path.length - 1]);
                    Qt.callLater(() => {
                        const chip = wordList.chipFor(word);
                        if (chip && root.visible) {
                            motion.fly("bonus", from, chip.star, {duration: LagoonTheme.bonus.flight});
                        }
                    });
                }
            } else if (kind === "fade") {
                root.moment = "miss";
            } else {
                // A real word that does not count here: the model's soft tick and nothing else.
                return;
            }
            momentTimer.restart();
        }
        function onPathChanged() {
            // The sound of the next tile follows the word's length, after a step back too.
            if (root.assist.path.length !== root.traced) {
                root.traced = root.assist.path.length;
                LagoonTheme.cue("trace", String(root.traced));
            }
            if (root.assist.path.length > 0) {
                momentTimer.stop();
                root.moment = "";
            }
        }
    }

    LagoonBackground {
        anchors.fill: parent
        visible: root.showBackground
    }

    // --- the bar: Back, and the two ways out of the round -----------------------------
    ScanLagoonTopBar {
        id: bar
        // Over the board, whose touch reaches beyond its tray and would take the foot of Back.
        z: 1
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        compact: root.small
        edge: root.edge
        onBackRequested: root.back()

        Row {
            id: ways
            readonly property real room: root.width - 2 * root.edge - LagoonTheme.targetChild - LagoonTheme.space2
            readonly property bool icons: !root.compact
            readonly property real most: Math.floor((room - spacing) / 2)
            spacing: root.small ? LagoonTheme.space2 : LagoonTheme.space3

            // On a phone the two take the smaller button's lettering, so that each name stays on
            // one line; they keep a child's 64 to press.
            ScanLagoonButton {
                id: earlier
                kind: "quiet"
                target: root.compact ? "grownUp" : "child"
                compact: root.small
                glyph: ways.icons ? "boards" : ""
                text: ScanWording.earlierBoards
                width: Math.min(implicitWidth, ways.most)
                height: Math.max(implicitHeight, fresh.implicitHeight, LagoonTheme.targetChild)
                onClicked: history.open = true
            }
            ScanLagoonButton {
                id: fresh
                kind: "quiet"
                target: root.compact ? "grownUp" : "child"
                compact: root.small
                glyph: ways.icons ? "camera" : ""
                text: ScanWording.newBoard
                width: Math.min(implicitWidth, ways.most)
                height: Math.max(implicitHeight, earlier.implicitHeight, LagoonTheme.targetChild)
                onClicked: root.newBoard()
            }
        }
    }

    // --- the layout ----------------------------------------------------------------
    Item {
        id: stage
        y: bar.height
        width: root.width
        height: root.height - y

        readonly property real bottomGap: root.small ? LagoonTheme.space3 : LagoonTheme.space4
        readonly property real pipSize: root.shortWindow || root.crowded ? 48 : root.compact ? LagoonTheme.pipSizeCompact
                                                               : LagoonTheme.pipSize
        readonly property real pipRow: Math.max(pipSize, bubble.height + 6)
        // Beside the board, the column's width; under Pip, the screen's.
        readonly property real leastColumn: Math.max(260, Math.min(350, width * (root.shortWindow ? 0.48 : 0.31)))
        // The side of the board on its side: the height, if that leaves the column its width.
        readonly property real boardSide: Math.min(height - bottomGap - 8, width - leastColumn - 3 * root.edge)
        readonly property real columnWidth: root.wide ? width - 3 * root.edge - boardSide : width - 2 * root.edge
        readonly property real columnX: !root.wide ? root.edge
            : root.mirrored ? root.edge : width - root.edge - columnWidth

        // Pip and what Pip says.
        Item {
            id: guide
            x: stage.columnX
            y: root.wide ? LagoonTheme.space1 : 0
            width: stage.columnWidth
            height: stage.pipRow

            Pip {
                id: pip
                x: root.mirrored ? parent.width - width : 0
                y: (parent.height - height) / 2
                size: stage.pipSize
                pose: root.pipPose
                looking: board.touched
                lookAt: {
                    const finger = board.finger;
                    const at = board.mapToItem(guide, finger.x, finger.y);
                    return Qt.point(at.x - pip.x - pip.width / 2, at.y - pip.y - pip.height / 2);
                }
            }
            SpeechBubble {
                id: bubble
                x: root.mirrored ? parent.width - stage.pipSize - 14 - width : stage.pipSize + 14
                y: (parent.height - height) / 2
                compact: root.small || root.wide
                maximumWidth: guide.width - stage.pipSize - 14
                text: root.pipLine
            }
        }

        LagoonAssistBoard {
            id: board
            assist: root.assist
            maxWidth: root.wide ? stage.boardSide : Math.min(stage.width - (tooTight ? 4 : 2 * root.edge), 580)
            maxHeight: root.wide ? stage.boardSide : portraitRoom
            // A six-across board on a small phone takes the whole width, for its tiles' 48.
            readonly property bool tooTight: root.assist.columns >= 6 && stage.width < 430
            // What the column leaves the board, with the words keeping a row of their own.
            readonly property real portraitRoom: Math.max(150, actions.y - guide.height - wordList.leastHeight
                                                               - 3 * root.gap - 12)
            x: root.wide ? (root.mirrored ? stage.width - root.edge - stage.boardSide : root.edge)
                           + (stage.boardSide - width) / 2
                         : (stage.width - width) / 2
            y: root.wide ? Math.max(0, (stage.height - stage.bottomGap - 8 - height) / 2)
                         : actions.y - height - root.gap - 6
        }

        ScanLagoonWordList {
            id: wordList
            compact: root.small
            headless: root.crowded
            words: root.assist.found
            x: stage.columnX
            y: guide.y + guide.height + root.gap
            width: stage.columnWidth
            readonly property real most: root.wide ? actions.y - y - root.gap - 6 : board.y - y - root.gap - 6
            height: Math.max(0, Math.min(most, Math.max(wantedHeight, root.wide ? 0 : leastHeight)))
        }

        // Help me, Clear and Done. Upright and on a phone's side they share a line; beside the
        // board on a tall enough window, Help me has a line of its own.
        Item {
            id: actions
            readonly property bool stacked: root.wide && !root.shortWindow
            readonly property real between: root.small ? LagoonTheme.space2 : LagoonTheme.space4
            readonly property bool helping: root.assist.helpAllowed
            readonly property real mainHeight: done.height

            x: stage.columnX
            width: stage.columnWidth
            height: mainHeight + (stacked && helping ? help.height + between : 0)
            y: stage.height - height - stage.bottomGap - 6
            LayoutMirroring.enabled: false

            // Placed from the leading edge.
            function across(fromLeading, itemWidth) {
                return root.mirrored ? width - fromLeading - itemWidth : fromLeading;
            }

            ScanLagoonButton {
                id: help
                visible: actions.helping
                target: "child"
                compact: root.small
                glyph: actions.width >= 300 || actions.stacked ? "help" : ""
                text: LagoonScanWording.helpMe
                accessibleName: LagoonScanWording.helpMe
                width: actions.stacked ? actions.width : Math.min(implicitWidth, actions.width * 0.36)
                height: Math.max(implicitHeight, actions.stacked ? 0 : clear.height)
                x: actions.across(0, width)
                y: actions.stacked ? 0 : (done.height - height) / 2
                onClicked: root.askForHelp()
            }
            ScanLagoonButton {
                id: clear
                target: "child"
                compact: root.small
                text: ScanWording.clear
                enabled: root.assist.path.length > 0
                width: Math.min(implicitWidth, actions.width * 0.3)
                height: implicitHeight
                readonly property real from: actions.stacked || !actions.helping ? 0 : help.width + actions.between
                x: actions.across(from, width)
                y: actions.height - done.height + (done.height - height) / 2
                onClicked: root.assist.clearPath()
            }
            ScanLagoonButton {
                id: done
                kind: "primary"
                target: root.crowded ? "child" : "main"
                compact: root.small
                glyph: "check"
                text: ScanWording.done
                enabled: root.assist.path.length > 0
                readonly property real from: clear.from + clear.width + actions.between
                width: actions.width - from
                x: actions.across(from, width)
                y: actions.height - height
                onClicked: root.assist.done()
            }
        }
    }

    // The star's flight to the list.
    MotionLayer {
        z: 2
        id: motion
        anchors.fill: parent
    }

    LagoonAssistHistory {
        z: 3
        id: history
        anchors.fill: parent
        assist: root.assist
    }
}
