// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// The playing screen of a goal game (DESIGN.md, section 3): Pip, the words to find, the board and
// Help me, Clear and Done. In portrait they stack, with the board over the actions; in landscape the
// board takes the height on the leading side and the rest stands beside it. A phone on its side has
// no height for Pip over the words, so Pip speaks from the bar and Help me, Clear and Done stand in
// one row.
//
// It answers what the game says of a path handed in - a goal word, a bonus word, one found before,
// no word - with the tiles, the jewel's flight, the slot and Pip (motion.md). The game has counted
// the word already; nothing here is waited for, and the next word can begin at once. A cleared board
// is celebrated and then the game is told (GoalModel.celebrated()).
Item {
    id: root

    required property var goal
    // The layer above the whole screen that owns what flies.
    required property var motion
    // A real board a grown-up set up: Pip says what it hides, and the bar offers the earlier
    // boards rather than the grown-ups' area, which is where the person came from.
    property bool realBoard: false

    signal backRequested
    signal parentRequested
    signal boardsRequested

    readonly property bool compact: root.width < LagoonTheme.compactWidth || root.height < 500
    readonly property bool portrait: root.height > root.width
    // A phone on its side. Not "not portrait": an item with no size yet is neither.
    readonly property bool low: root.width > root.height && root.height < 500
    // A short window beside the board with the largest text: Pip's sentence, the words, and the three
    // buttons stacked together are taller than it is, so the sentence keeps to Pip's height.
    readonly property bool squeezed: root.width > root.height && root.height >= 500 && root.height < 700
                                     && LagoonTheme.textScale > 1.5
    readonly property real edge: root.compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property real gap: root.compact ? LagoonTheme.space2 : 14
    // A real board that holds no goal word is laid out and played as an Open one.
    readonly property bool noGoals: root.goal.boardLevel !== "" && root.goal.boardLevel !== "open"
                                    && root.goal.targetCount === 0
    readonly property bool openLevel: root.goal.boardLevel === "open" || root.noGoals
    readonly property bool playing: root.goal.state === "playing"

    // Pip as the screen would like him; the least a tight column gives him is 48.
    readonly property real pipFull: {
        if (root.height < 500)
            return 48;
        if (root.compact)
            return root.height < 760 || LagoonTheme.textScale > 1.2 ? 56 : 72;
        if (!root.portrait)
            return 92;
        return root.height < 900 ? 80 : 104;
    }
    readonly property real pipSize: root.squeeze >= 2 ? Math.min(root.pipFull, 48) : root.pipFull

    // --- the column beside the board -----------------------------------------
    // In landscape Pip, the words and the actions stand one over another in the height the board has.
    // When they do not fit, the words and Done take the small sizes (1), and then Pip does too (2).
    // Each size is counted from what is known before it is chosen, so the choice cannot move itself.
    readonly property real columnRoom: root.height - bar.height - root.bottomGap
    // Pip's row: his own height, or what he says if that is more: three lines at the least, so that what
    // is said at first is not the whole of the count.
    function pipRowFor(size) {
        return Math.max(size, Math.max(3 * speechRuler.height + 2 * bubble.paddingY, bubble.implicitHeight) + 6);
    }
    // Help me over Clear and Done.
    function actionsFor(small) {
        return (small ? LagoonTheme.targetPrimaryCompact : LagoonTheme.targetPrimary)
               + (root.goal.helpAllowed ? LagoonTheme.targetChild + 14 : 0);
    }
    // What the column takes at a level of squeeze (0 to 2); the words and Done are small in a short window.
    function columnNeed(level) {
        const small = root.compact || root.height < 700 || level >= 1;
        const pip = root.pipRowFor(level >= 2 ? Math.min(root.pipFull, 48) : root.pipFull);
        return pip + root.gap + goals.heightFor(small, root.goalColumns) + goals.lip + 8 + root.actionsFor(small);
    }
    readonly property int squeeze: {
        // A phone on its side keeps Pip in the bar, so its column is the words and the buttons only.
        if (root.portrait || root.low)
            return 0;
        for (let level = 0; level < 2; ++level) {
            if (root.columnNeed(level) <= root.columnRoom)
                return level;
        }
        return 2;
    }

    // --- the sizes -----------------------------------------------------------
    // The board is the largest thing on the screen: what the rest does not need is its.
    readonly property real besideMinimum: Math.min(root.width * 0.36,
        (root.width < 1000 ? 280 : 340) * (1 + (LagoonTheme.textScale - 1) * 0.3))
    readonly property real boardSide: {
        if (root.portrait) {
            const room = root.height - bar.height - pipRow.height - goals.height - goals.lip - actions.height
                         - 3 * root.gap - root.bottomGap;
            return Math.max(120, Math.min(root.width - 2 * root.edge, root.compact ? 460 : 560, room));
        }
        return Math.max(120, Math.min(root.height - bar.height - root.bottomGap - LagoonTheme.space1,
                                      root.width - 3 * root.edge - root.besideMinimum));
    }
    readonly property real bottomGap: root.compact ? LagoonTheme.space3 : LagoonTheme.space5
    readonly property real besideWidth: root.portrait ? root.width - 2 * root.edge
                                        : Math.min(520, root.width - root.boardSide - 3 * root.edge)
    // Where the board and the column beside it begin, in landscape; the pair is centred.
    readonly property real spread: Math.max(0, (root.width - 3 * root.edge - root.boardSide - root.besideWidth) / 2)
    readonly property real boardLeft: root.portrait ? (root.width - root.boardSide) / 2
        : LagoonTheme.rightToLeft ? root.width - root.edge - root.spread - root.boardSide : root.edge + root.spread
    readonly property real besideLeft: root.portrait ? root.edge
        : LagoonTheme.rightToLeft ? root.edge + root.spread : root.width - root.edge - root.spread - root.besideWidth
    readonly property int goalColumns: {
        // Three across once two would take more rows than a low window has.
        if (root.low)
            return !root.openLevel && root.goal.targetCount > 3 ? 3 : 2;
        if (root.portrait)
            return root.compact ? 2 : 3;
        if (root.openLevel)
            return 2;
        // Up to five in one column beside the board, where there is the height for it.
        const count = root.goal.targetCount;
        const need = (count + 2) * (LagoonTheme.slotHeight + 8) * Math.max(1, LagoonTheme.textScale * 0.9);
        return !root.compact && count <= 5
               && root.boardSide - root.pipRowFor(root.pipFull)
                  - root.actionsFor(root.height < 700) >= need ? 1 : 2;
    }

    // Three lines of what Pip says, to count his row by: the words he says change, his row should not.
    LagoonLabel { id: speechRuler; visible: false; decorative: true; role: "speech"; compact: bubble.compact; text: "Ag" }

    // --- what Pip says -------------------------------------------------------
    // What just happened, until it has been said.
    property string news: ""
    property string newsPose: "idle"
    // The news is a bonus word, and a clue is waiting until it has been said.
    property bool bonusSaid: false
    property bool clueWaits: false
    property bool celebrating: false
    property int hintSeen: 0

    readonly property string tracedWord: {
        const letters = [];
        for (const index of root.goal.path)
            letters.push(String(root.goal.tiles[index] ?? "").toLowerCase());
        return letters.join("");
    }
    readonly property bool tracing: root.goal.path.length > 0
    readonly property string clue: root.goal.hintLevel > 0
        ? LagoonPlayWording.clue(root.goal.hintFamily, root.goal.hintLetters) : ""
    readonly property string says: {
        if (root.celebrating)
            return LagoonPlayWording.allFound(root.goal.targetCount > 0 ? root.goal.targetCount : root.goal.stars);
        if (root.tracing)
            return root.tracedWord.split("").join(" ");
        if (root.news !== "")
            return root.news;
        if (root.clue !== "")
            return root.clue;
        if (root.noGoals)
            return LagoonPlayWording.noHiddenWords;
        if (root.openLevel)
            return LagoonPlayWording.howMany;
        return root.realBoard ? LagoonPlayWording.boardHides(root.goal.targetCount)
                              : LagoonPlayWording.canYouFind(root.goal.targetCount);
    }
    readonly property string pose: root.celebrating ? "cheer"
        : root.tracing ? "look"
        : root.news !== "" ? root.newsPose
        : root.clue !== "" ? "thinking"
        : root.openLevel ? "happy" : "idle"

    function tell(line, pose, time) {
        root.news = line;
        root.newsPose = pose;
        root.bonusSaid = false;
        newsTimer.interval = time;
        newsTimer.restart();
    }

    function hush() {
        newsTimer.stop();
        root.news = "";
        root.clueWaits = false;
    }

    // The first rung of help: its chime, and Pip says the clue.
    function sayClue() {
        root.clueWaits = false;
        LagoonTheme.cue("hint");
        LagoonTheme.cue("speak", root.clue);
    }

    // --- what flies ----------------------------------------------------------
    function fly(family, from, to, options) {
        // The kit's layer has no plain jewel: it is flown as another and redrawn.
        root.motion.fly(family === "" ? "home" : family, from, to, options);
        if (family === "" && !LagoonTheme.reducedMotion && root.motion.flyers.length > 0) {
            const flyer = root.motion.flyers[root.motion.flyers.length - 1];
            flyer.children[0].visible = false;
            plainStone.createObject(flyer, {"size": flyer.size});
        }
    }

    Component {
        id: plainStone
        LagoonPlayJewel {
            anchors.centerIn: parent
        }
    }

    // --- a cleared board -----------------------------------------------------
    function celebrate() {
        if (root.celebrating || root.goal.state !== "cleared")
            return;
        clearedAfter.stop();
        clearedAnyway.stop();
        root.celebrating = true;
        root.hush();
        LagoonTheme.cue("cleared");
        if (!LagoonTheme.reducedMotion) {
            board.wave();
            const top = board.mapToItem(root.motion, board.width / 2, 0);
            root.motion.celebrate(top.x, top.y);
        }
        pip.cheer(2);
        summaryAfter.interval = LagoonTheme.reducedMotion ? 600 : LagoonTheme.cleared.sheetAt;
        summaryAfter.restart();
    }

    // The celebration is over, watched or not.
    function finishCelebration() {
        clearedAfter.stop();
        clearedAnyway.stop();
        summaryAfter.stop();
        if (root.goal.state === "cleared")
            root.goal.celebrated();
    }

    // Leaving the screen: what was on its way has arrived.
    function settle() {
        root.motion.finish();
        board.clearMarks();
        root.hush();
        if (root.goal.state === "cleared")
            root.finishCelebration();
    }

    function fresh() {
        clearedAfter.stop();
        clearedAnyway.stop();
        summaryAfter.stop();
        root.celebrating = false;
        root.hintSeen = 0;
        root.hush();
    }

    Timer {
        id: newsTimer
        onTriggered: {
            root.news = "";
            if (root.clueWaits)
                root.sayClue();
        }
    }
    Timer {
        id: clearedAfter
        interval: LagoonTheme.cleared.after
        onTriggered: root.celebrate()
    }
    // Should the last jewel never say that it landed.
    Timer {
        id: clearedAnyway
        interval: 2000
        onTriggered: root.celebrate()
    }
    Timer {
        id: summaryAfter
        onTriggered: root.finishCelebration()
    }

    Connections {
        target: root.goal

        function onBoardChanged() {
            root.fresh();
        }
        function onStateChanged() {
            if (root.goal.state === "cleared")
                clearedAnyway.restart();
        }
        function onPathChanged() {
            // So the next tile's note is the one for its place, also after a step back.
            LagoonTheme.cue("trace", String(root.goal.path.length));
            if (root.goal.path.length > 0) {
                root.hush();
                pip.touched();
            }
        }
        function onGoalFound(slot, word, family, path, cleared) {
            board.mark(path, "found");
            root.tell(LagoonPlayWording.youFoundIt, "cheer", 1800);
            pip.cheer();
            const target = goals.slotAt(slot);
            root.fly(family, board.tileAt(path[path.length - 1]), target ? target.jewelItem : null, {
                "delay": LagoonTheme.flight.delay,
                "size": root.compact ? 34 : 44,
                "arrived": () => {
                    goals.receive(slot);
                    if (cleared)
                        clearedAfter.restart();
                }
            });
        }
        // Pip finishes the board with the child: the last slot fills, from Pip.
        function onGoalRescued(slot, word, family) {
            root.tell(LagoonPlayWording.pipHelped, "cheer", 2600);
            pip.cheer();
            const target = goals.slotAt(slot);
            root.fly(family, pip, target ? target.jewelItem : null, {
                "delay": LagoonTheme.flight.delay * 3,
                "size": root.compact ? 34 : 44,
                "arrived": () => {
                    goals.receive(slot);
                    clearedAfter.restart();
                }
            });
        }
        function onBonusFound(word, path, cleared) {
            board.mark(path, "found");
            root.tell(LagoonPlayWording.bonusFound(word), "happy", 1800);
            root.bonusSaid = true;
            root.fly("bonus", board.tileAt(path[path.length - 1]), goals.bonusTarget(), {
                "duration": LagoonTheme.bonus.flight,
                "size": root.compact ? 30 : 40,
                "arrived": () => {
                    goals.addBonus(word);
                    if (cleared)
                        clearedAfter.restart();
                }
            });
        }
        function onAlreadyFound(word, slot, path) {
            goals.nudge(slot);
            root.tell(LagoonPlayWording.foundBefore, "happy", 1800);
            LagoonTheme.cue("already");
        }
        function onNotAWord(path) {
            board.mark(path, "wrong");
            root.tell(LagoonPlayWording.notThatOne, "thinking",
                      LagoonTheme.reducedMotion ? LagoonTheme.reduced.markHold
                                                : LagoonTheme.wrong.wiggle + LagoonTheme.wrong.hold);
        }
        function onHelpChanged() {
            const level = root.goal.hintLevel;
            if (level === 0) {
                root.clueWaits = false;
            } else if (level > root.hintSeen) {
                if (level === 1 && root.bonusSaid && newsTimer.running) {
                    // Help that came by itself with a bonus word: the word is said first, as
                    // the voice says one thing at a time and the last thing asked of it.
                    root.clueWaits = true;
                } else {
                    root.hush();
                    if (level === 1)
                        root.sayClue();
                    else
                        LagoonTheme.cue("hint");
                }
            }
            root.hintSeen = level;
        }
    }

    LagoonPlayBar {
        id: bar
        // Over the board, whose touch reaches a little beyond its tray and would take the
        // foot of the buttons.
        z: 1
        width: parent.width
        compact: root.compact
        level: root.goal.boardLevel
        boardSize: root.goal.rows
        showFinish: true
        showGrownUps: !root.realBoard
        showBoards: root.realBoard
        showLevel: !root.low
        onBoardsRequested: root.boardsRequested()
        onBackRequested: root.backRequested()
        onFinishRequested: root.goal.finish()
        onGrownUpsRequested: root.parentRequested()
    }

    // --- Pip -----------------------------------------------------------------
    Row {
        id: pipRow
        // In a low window, in the room the bar has between its buttons.
        readonly property real barFrom: LagoonTheme.rightToLeft ? bar.trailingRoom : bar.leadingRoom
        readonly property real barRoom: root.width - bar.leadingRoom - bar.trailingRoom
        x: root.low ? (LagoonTheme.rightToLeft ? barFrom + barRoom - width : barFrom)
           : LagoonTheme.rightToLeft ? root.besideLeft + root.besideWidth - width : root.besideLeft
        y: root.low ? Math.max(0, (bar.height - height) / 2) : bar.height
        height: Math.max(root.pipSize, bubble.implicitHeight + 6)
        spacing: root.compact ? 10 : LagoonTheme.space4
        LayoutMirroring.enabled: LagoonTheme.rightToLeft

        Pip {
            id: pip
            anchors.verticalCenter: parent.verticalCenter
            size: root.pipSize
            pose: root.pose
            looking: board.fingerDown
            lookAt: {
                const at = board.fingerDown ? board.mapToItem(pip, board.finger.x, board.finger.y) : Qt.point(0, 0);
                return Qt.point(at.x - pip.width / 2, at.y - pip.height / 2);
            }
        }
        SpeechBubble {
            id: bubble
            objectName: "playBubble"
            anchors.verticalCenter: parent.verticalCenter
            compact: root.compact || !root.portrait
            // In the bar it keeps to the bar's height, whatever the text size.
            maximumHeight: root.low ? bar.height - lip : root.squeezed ? root.pipFull : 0
            // From Pip's full size, so squeezing the column does not reflow what he says (the squeeze is
            // counted from how tall this is).
            maximumWidth: (root.low ? pipRow.barRoom : root.besideWidth) - root.pipFull - pipRow.spacing
            text: root.says
        }
    }

    LagoonPlayGoals {
        id: goals
        objectName: "playGoals"
        goal: root.goal
        x: root.besideLeft
        y: root.low ? Math.max(bar.height, pipRow.y + pipRow.height + LagoonTheme.space1)
                    : pipRow.y + pipRow.height + root.gap
        width: root.besideWidth
        compact: root.compact || (!root.portrait && (root.height < 700 || root.squeeze >= 1))
        columns: root.goalColumns
        open: root.openLevel
        openRows: root.portrait ? 2 : 3
        onSlotAsked: index => {
            root.hush();
            root.goal.askAbout(index);
        }
    }

    LagoonPlayBoard {
        id: board
        objectName: "playBoard"
        goal: root.goal
        interactive: root.playing
        tabStop: true
        focus: true
        x: root.boardLeft
        width: root.boardSide
        // In portrait, in the middle of what is left between the words and the buttons.
        y: {
            if (!root.portrait)
                return bar.height;
            const top = goals.y + goals.height + goals.lip;
            return top + Math.max(root.gap / 2, (actions.y - top - height) / 2);
        }
    }

    // --- Help me, Clear, Done ------------------------------------------------
    Item {
        id: actions

        readonly property real space: root.compact ? LagoonTheme.space2 : LagoonTheme.space4
        // The least width a button's words need on one line.
        function least(button) {
            return button.implicitWidth - 2 * button.sidePadding + 20;
        }
        readonly property real helpLeast: root.goal.helpAllowed ? least(help) + space : 0
        readonly property real spare: width - helpLeast - least(clearButton) - space - least(done)
        // Beside the board they stack, Help me over Clear and Done; under it too, when large
        // text leaves no room for the three in a row.
        // In a low window they are in one row, Help me by its picture alone.
        readonly property bool stacked: !root.low && (!root.portrait || spare < 0)
        readonly property real helpRoom: root.goal.helpAllowed ? help.width + space : 0

        // `from` is measured from the leading edge.
        function place(from, wide) {
            return LagoonTheme.rightToLeft ? width - from - wide : from;
        }

        x: root.besideLeft
        width: root.besideWidth
        height: stacked ? done.height + (root.goal.helpAllowed ? help.height + 14 : 0) : done.height
        y: root.portrait || root.low ? root.height - height - root.bottomGap
                         : bar.height + Math.max(root.boardSide - height,
                                                 goals.y + goals.height + goals.lip + 8 - bar.height)

        LagoonButton {
            id: help
            objectName: "helpButton"
            visible: root.goal.helpAllowed
            compact: root.compact
            iconName: "help"
            text: root.low ? "" : LagoonPlayWording.helpMe
            accessibleName: LagoonPlayWording.helpMe
            enabled: root.playing
            width: root.low ? LagoonTheme.targetChild
                 : actions.stacked ? actions.width
                 : Math.min(implicitWidth, actions.least(help) + actions.spare * 0.4)
            height: root.compact && !actions.stacked && !root.low ? LagoonTheme.targetPrimaryCompact
                                                                  : LagoonTheme.targetChild
            x: actions.place(0, width)
            y: actions.stacked ? 0 : (actions.height - height) / 2
            onClicked: {
                // Asked for, the clue is said at once.
                root.hush();
                root.goal.askHelp();
            }
        }
        LagoonButton {
            id: clearButton
            objectName: "clearButton"
            compact: root.compact
            text: LagoonPlayWording.clear
            enabled: root.tracing
            width: actions.stacked || root.low
                   ? Math.min(implicitWidth, actions.width * 0.4)
                   : Math.min(implicitWidth, actions.least(clearButton) + actions.spare * 0.3)
            height: root.compact && !actions.stacked && !root.low ? LagoonTheme.targetPrimaryCompact
                                                                  : LagoonTheme.targetChild
            x: actions.place(actions.stacked ? 0 : actions.helpRoom, width)
            y: actions.stacked ? done.y + (done.height - height) / 2 : (actions.height - height) / 2
            onClicked: root.goal.clearPath()
        }
        LagoonButton {
            id: done
            objectName: "doneButton"
            readonly property real from: (actions.stacked ? 0 : actions.helpRoom) + clearButton.width + actions.space
            kind: "primary"
            target: "main"
            // Beside the board a short window has room for the lower button only.
            compact: root.compact || (actions.stacked && (root.height < 700 || root.squeeze >= 1))
            iconName: "check"
            text: LagoonPlayWording.done
            enabled: root.tracing
            width: actions.width - from
            height: root.low ? LagoonTheme.targetChild : implicitHeight
            x: actions.place(from, width)
            y: actions.height - height
            onClicked: root.goal.done()
        }
    }

    // A press anywhere during the celebration brings the summary at once.
    MouseArea {
        anchors.fill: parent
        enabled: root.goal.state === "cleared"
        z: 10
        onClicked: {
            root.motion.finish();
            root.finishCelebration();
        }
    }
}
