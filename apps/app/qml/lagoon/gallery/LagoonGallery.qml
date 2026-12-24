// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// Every component of the Lagoon kit in every state, a page at a time. A developer's page: its words are
// not translated. The window (LagoonGalleryWindow.qml) and the screenshot run
// (apps/app/ui-tests/capture_screens.qml) show it.
Item {
    id: gallery

    readonly property var pages: ["buttons", "tiles", "board", "goals", "pip"]
    property string page: "board"
    readonly property bool compact: LagoonTheme.isCompact(width)
    readonly property real edge: compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property real column: width - 2 * edge
    // The height the page wants, for a picture of all of it.
    readonly property real wantedHeight: header.height + body.height + body.y + 3 * edge

    signal demoFinished()

    // One move of the board page by name: "trace", "hint", "miss", "shake", "celebrate" or "clear".
    function act(move) {
        gallery.page = "board";
        boardPage[move]();
    }
    function runDemo() {
        gallery.page = "board";
        boardPage.play();
    }
    // For the screenshot run: the board mid-celebration, held still.
    function freezeConfetti() {
        boardPage.freezeConfetti();
    }

    LagoonBackground {
        anchors.fill: parent
    }

    Flow {
        id: header
        x: gallery.edge
        y: gallery.edge
        width: gallery.column
        spacing: LagoonTheme.space2

        Repeater {
            model: gallery.pages
            LagoonButton {
                required property string modelData
                target: "grownUp"
                kind: gallery.page === modelData ? "secondary" : "quiet"
                text: modelData
                onClicked: gallery.page = modelData
            }
        }
        LagoonButton {
            target: "grownUp"
            kind: "quiet"
            text: LagoonTheme.dark ? "day" : "night"
            onClicked: LagoonTheme.colourScheme = LagoonTheme.dark ? "light" : "dark"
        }
        LagoonButton {
            target: "grownUp"
            kind: "quiet"
            text: LagoonTheme.reducedMotion ? "full motion" : "less motion"
            onClicked: LagoonTheme.reducedMotion = !LagoonTheme.reducedMotion
        }
    }

    Flickable {
        x: 0
        y: header.y + header.height + gallery.edge
        width: gallery.width
        height: gallery.height - y
        contentWidth: width
        contentHeight: body.y + body.height + gallery.edge
        clip: true

        Item {
            id: body
            x: gallery.edge
            // Room for what a tile or a ring draws above its own bounds.
            y: LagoonTheme.space3
            width: gallery.column
            height: gallery.page === "buttons" ? buttonsPage.height
                  : gallery.page === "tiles" ? tilesPage.height
                  : gallery.page === "board" ? boardPage.height
                  : gallery.page === "goals" ? goalsPage.height : pipPage.height

            // --- buttons and surfaces ---------------------------------------
            Column {
                id: buttonsPage
                visible: gallery.page === "buttons"
                width: parent.width
                spacing: LagoonTheme.space5

                LagoonLabel { role: "heading"; compact: gallery.compact; text: "On the water"; color: LagoonTheme.groundInk }
                Repeater {
                    model: ["grownUp", "child", "main"]
                    Flow {
                        id: waterRow
                        required property string modelData
                        width: buttonsPage.width
                        spacing: LagoonTheme.space4
                        LagoonButton { target: waterRow.modelData; compact: gallery.compact; kind: "primary"; text: "Primary"; iconName: "check" }
                        LagoonButton { target: waterRow.modelData; compact: gallery.compact; text: "Secondary" }
                        LagoonButton { target: waterRow.modelData; compact: gallery.compact; kind: "quiet"; text: "Quiet" }
                        LagoonButton { target: waterRow.modelData; compact: gallery.compact; text: "Disabled"; enabled: false }
                    }
                }
                Row {
                    spacing: LagoonTheme.space4
                    LagoonButton { iconName: "back"; accessibleName: "Back" }
                    LagoonButton { target: "grownUp"; iconName: "close"; accessibleName: "Close" }
                    LagoonButton { text: "Pressed"; down: true }
                }

                LagoonPanel {
                    width: parent.width
                    compact: gallery.compact

                    Column {
                        id: onPanel
                        width: gallery.column - 2 * (gallery.compact ? LagoonTheme.space4 : LagoonTheme.space5)
                        spacing: LagoonTheme.space4

                        LagoonLabel { role: "heading"; compact: gallery.compact; text: "On a panel" }
                        Repeater {
                            model: ["grownUp", "child", "main"]
                            Flow {
                                id: panelRow
                                required property string modelData
                                width: onPanel.width
                                spacing: LagoonTheme.space4
                                LagoonButton { onLight: true; target: panelRow.modelData; compact: gallery.compact; kind: "primary"; text: "Primary"; iconName: "check" }
                                LagoonButton { onLight: true; target: panelRow.modelData; compact: gallery.compact; text: "Secondary" }
                                LagoonButton { onLight: true; target: panelRow.modelData; compact: gallery.compact; kind: "danger"; text: "Clear all"; iconName: "trash" }
                                LagoonButton { onLight: true; target: panelRow.modelData; compact: gallery.compact; text: "Disabled"; enabled: false }
                            }
                        }
                        Flow {
                            width: onPanel.width
                            spacing: LagoonTheme.space4
                            LagoonButton { onLight: true; text: "Pressed"; down: true }
                            LagoonButton {
                                onLight: true
                                text: "Focused"
                                // Focus as a key press gives it.
                                Component.onCompleted: forceActiveFocus(Qt.TabFocusReason)
                                onVisibleChanged: if (visible) forceActiveFocus(Qt.TabFocusReason)
                            }
                        }
                        LagoonPanel {
                            kind: "card"
                            width: onPanel.width
                            compact: gallery.compact
                            LagoonLabel { text: "A card on the panel." }
                        }
                    }
                }
                LagoonPanel {
                    kind: "sheet"
                    width: parent.width
                    compact: gallery.compact
                    Column {
                        width: gallery.column - 64
                        spacing: LagoonTheme.space2
                        LagoonLabel { role: "title"; compact: gallery.compact; text: "A sheet" }
                        LagoonLabel { width: parent.width; wrapMode: Text.Wrap; text: "Radius 32, the deepest drop." }
                    }
                }
            }

            // --- tiles ------------------------------------------------------
            Column {
                id: tilesPage
                visible: gallery.page === "tiles"
                width: parent.width
                spacing: LagoonTheme.space6

                readonly property var states: [
                    {status: "idle", name: "idle"}, {status: "pressed", name: "pressed"},
                    {status: "selected", name: "in the path"}, {status: "found", name: "found"},
                    {status: "startHint", name: "start hint"}, {status: "secondHint", name: "second hint"},
                    {status: "wrong", name: "not a word"}, {status: "doubtful", name: "doubtful"},
                    {status: "disabled", name: "disabled"}
                ]

                Flow {
                    width: parent.width
                    spacing: LagoonTheme.space5
                    Repeater {
                        model: tilesPage.states
                        Column {
                            id: cell
                            required property var modelData
                            spacing: LagoonTheme.space3
                            LetterTile {
                                width: gallery.compact ? 88 : 112
                                height: width
                                letter: "M"
                                status: cell.modelData.status
                                order: 2
                            }
                            LagoonLabel {
                                anchors.horizontalCenter: parent.horizontalCenter
                                role: "caption"
                                text: cell.modelData.name
                                color: LagoonTheme.groundInk
                            }
                        }
                    }
                }
                LagoonLabel { role: "heading"; compact: gallery.compact; text: "At 48, the smallest"; color: LagoonTheme.groundInk }
                Flow {
                    width: parent.width
                    spacing: LagoonTheme.space4
                    Repeater {
                        model: tilesPage.states
                        LetterTile {
                            required property var modelData
                            width: 48
                            height: 48
                            letter: "Qu"
                            status: modelData.status
                            order: 2
                        }
                    }
                }
            }

            // --- the board in play ------------------------------------------
            Column {
                id: boardPage
                visible: gallery.page === "board"
                width: parent.width
                spacing: LagoonTheme.space4

                readonly property var letters: ["S", "A", "T", "P", "I", "N", "E", "O", "M"]
                readonly property var word: [8, 7, 3]
                property var statuses: ["idle", "idle", "idle", "selected", "idle", "idle", "idle", "selected", "selected"]
                property var path: [8, 7, 3]
                property bool good: false
                property int step: -1

                function tileAt(index) {
                    return dice.itemAt(index);
                }
                function set(index, status) {
                    const next = statuses.slice();
                    next[index] = status;
                    statuses = next;
                }
                function clear() {
                    script.stop();
                    motion.stop();
                    path = [];
                    good = false;
                    statuses = letters.map(() => "idle");
                    goalRow.goals = goalRow.start.slice();
                    pip.pose = "idle";
                    bubble.text = "Can you find my 5 words?";
                }
                function trace() {
                    clear();
                    step = 0;
                    script.start();
                }
                function found() {
                    good = true;
                    for (const i of word)
                        set(i, "found");
                    pip.cheer();
                    bubble.text = "You found it!";
                    motion.fly("home", tileAt(word[word.length - 1]), goalRow.slotAt(2).jewelItem, {
                        delay: LagoonTheme.flight.delay,
                        arrived: () => goalRow.fill(2, "mop")
                    });
                }
                function miss() {
                    clear();
                    // No ribbon on a miss: the tiles' own marks say which.
                    for (const i of [0, 1, 2])
                        set(i, "wrong");
                    pip.pose = "thinking";
                    bubble.text = "Hmm, not that one.";
                }
                function hint() {
                    clear();
                    set(8, "startHint");
                    set(7, "secondHint");
                    pip.pose = "thinking";
                    bubble.text = "It cleans the floor.";
                }
                function shake() {
                    clear();
                    for (let i = 0; i < 9; ++i)
                        tileAt(i).fallIn(i * LagoonTheme.drop.stagger, tray.height);
                }
                function celebrate() {
                    clear();
                    for (let i = 0; i < 9; ++i)
                        tileAt(i).hop((Math.floor(i / 3) + i % 3) * LagoonTheme.cleared.waveStagger);
                    const top = tray.mapToItem(motion, tray.width / 2, 0);
                    motion.celebrate(top.x, top.y);
                    pip.cheer(2);
                }
                function freezeConfetti() {
                    const top = tray.mapToItem(motion, tray.width / 2, 0);
                    still.showAt(top.x, top.y, 450);
                }
                // Everything in turn, for the frame timing and for a person watching.
                function play() {
                    shake();
                    demoScript.step = 0;
                    demoScript.start();
                }

                Timer {
                    id: script
                    interval: 350
                    repeat: true
                    onTriggered: {
                        if (boardPage.step < boardPage.word.length) {
                            const index = boardPage.word[boardPage.step];
                            boardPage.path = boardPage.word.slice(0, boardPage.step + 1);
                            boardPage.set(index, "selected");
                            pip.pose = "look";
                            bubble.text = boardPage.path.map(i => boardPage.letters[i]).join("");
                        } else {
                            stop();
                            pip.pose = "idle";
                            boardPage.found();
                        }
                        boardPage.step += 1;
                    }
                }
                Timer {
                    id: demoScript
                    property int step: 0
                    interval: 2200
                    repeat: true
                    onTriggered: {
                        const moves = [boardPage.trace, null, boardPage.hint, null, boardPage.miss, boardPage.celebrate, null];
                        if (step >= moves.length) {
                            stop();
                            gallery.demoFinished();
                            return;
                        }
                        if (moves[step] !== null)
                            moves[step]();
                        step += 1;
                    }
                }

                Row {
                    spacing: LagoonTheme.space3
                    Pip {
                        id: pip
                        size: gallery.compact ? LagoonTheme.pipSizeCompact : LagoonTheme.pipSize
                    }
                    SpeechBubble {
                        id: bubble
                        anchors.verticalCenter: parent.verticalCenter
                        compact: gallery.compact
                        maximumWidth: boardPage.width - pip.width - LagoonTheme.space3
                        text: "Can you find my 5 words?"
                    }
                }
                GoalSlotRow {
                    id: goalRow
                    readonly property var start: [
                        {word: "ant", letters: 3, family: "animals", found: true},
                        {word: "pie", letters: 3, family: "food", found: true},
                        {word: "", letters: 3, family: "home", found: false},
                        {word: "", letters: 3, family: "clothes", found: false},
                        {word: "", letters: 3, family: "nature", found: false}
                    ]
                    width: parent.width
                    columns: gallery.compact ? 2 : 3
                    compact: gallery.compact
                    heading: "Words to find"
                    countText: foundCount + " of " + goals.length
                    bonusLabel: "Bonus words"
                    bonusWords: ["tin"]
                    goals: start.slice()
                }
                LagoonTray {
                    id: tray
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(boardPage.width, 560)
                    columns: 3
                    path: boardPage.path
                    pathGood: boardPage.good

                    Repeater {
                        id: dice
                        model: 9
                        LetterTile {
                            id: die
                            required property int index
                            x: tray.cellX(index)
                            y: tray.cellY(index)
                            width: tray.tileSide
                            height: tray.tileSide
                            letter: boardPage.letters[index]
                            status: boardPage.statuses[index]
                            order: boardPage.path.indexOf(index) + 1
                            staggerIndex: Math.max(0, boardPage.word.indexOf(index))

                            TapHandler {
                                onPressedChanged: {
                                    if (pressed)
                                        boardPage.set(die.index, "pressed");
                                    else if (boardPage.statuses[die.index] === "pressed")
                                        boardPage.set(die.index, "idle");
                                    pip.touched();
                                }
                            }
                        }
                    }
                }
                Flow {
                    width: parent.width
                    spacing: LagoonTheme.space3
                    LagoonButton { kind: "primary"; text: "Find a word"; onClicked: boardPage.trace() }
                    LagoonButton { text: "Help me"; iconName: "help"; onClicked: boardPage.hint() }
                    LagoonButton { text: "Miss"; onClicked: boardPage.miss() }
                    LagoonButton { text: "Drop"; onClicked: boardPage.shake() }
                    LagoonButton { text: "Cleared"; iconName: "star"; onClicked: boardPage.celebrate() }
                }
            }

            // --- goal words and jewels ----------------------------------------
            Column {
                id: goalsPage
                visible: gallery.page === "goals"
                width: parent.width
                spacing: LagoonTheme.space5

                readonly property var some: [
                    {word: "ant", letters: 3, family: "animals", found: true},
                    {word: "pie", letters: 3, family: "food", found: true},
                    {word: "", letters: 4, family: "clothes", found: false},
                    {word: "", letters: 5, family: "transport", found: false}
                ]

                GoalSlotRow {
                    width: parent.width
                    compact: gallery.compact
                    columns: 2
                    heading: "Words to find"
                    countText: "2 of 4"
                    bonusLabel: "Bonus words"
                    bonusWords: ["tin", "sit", "pin"]
                    goals: goalsPage.some
                }
                LagoonLabel { role: "heading"; compact: gallery.compact; text: "A slot: empty, filled, just filled"; color: LagoonTheme.groundInk }
                Flow {
                    width: parent.width
                    spacing: LagoonTheme.space3
                    GoalSlot { width: gallery.compact ? 170 : 240; compact: gallery.compact; letters: 3; family: "home" }
                    GoalSlot { width: gallery.compact ? 170 : 240; compact: gallery.compact; letters: 3; family: "home"; word: "mop"; found: true }
                    GoalSlot { width: gallery.compact ? 170 : 240; compact: gallery.compact; letters: 3; family: "home"; word: "mop"; found: true; fresh: true }
                }
                LagoonLabel { role: "heading"; compact: gallery.compact; text: "Jewels: a shape for each family"; color: LagoonTheme.groundInk }
                LagoonPanel {
                    width: parent.width
                    compact: gallery.compact
                    Flow {
                        width: gallery.column - 2 * (gallery.compact ? LagoonTheme.space4 : LagoonTheme.space5)
                        spacing: LagoonTheme.space4
                        Repeater {
                            model: Object.keys(LagoonTheme.jewels)
                            Column {
                                id: gem
                                required property string modelData
                                spacing: LagoonTheme.space1
                                LagoonJewel { anchors.horizontalCenter: parent.horizontalCenter; family: gem.modelData; size: 48 }
                                LagoonLabel { anchors.horizontalCenter: parent.horizontalCenter; role: "caption"; text: gem.modelData }
                            }
                        }
                        Column {
                            spacing: LagoonTheme.space1
                            LagoonJewel { anchors.horizontalCenter: parent.horizontalCenter; family: "food"; size: 48; empty: true }
                            LagoonLabel { anchors.horizontalCenter: parent.horizontalCenter; role: "caption"; text: "not yet" }
                        }
                    }
                }
            }

            // --- Pip ----------------------------------------------------------
            Column {
                id: pipPage
                visible: gallery.page === "pip"
                width: parent.width
                spacing: LagoonTheme.space6

                readonly property var poses: ["idle", "look", "blink", "happy", "cheer", "thinking", "sleepy"]

                Flow {
                    width: parent.width
                    spacing: LagoonTheme.space5
                    Repeater {
                        model: pipPage.poses
                        Column {
                            id: pose
                            required property string modelData
                            spacing: LagoonTheme.space2
                            Pip {
                                size: gallery.compact ? 96 : 150
                                pose: pose.modelData
                                alive: false
                            }
                            LagoonLabel { anchors.horizontalCenter: parent.horizontalCenter; role: "caption"; text: pose.modelData; color: LagoonTheme.groundInk }
                        }
                    }
                }
                Flow {
                    width: parent.width
                    spacing: LagoonTheme.space3
                    Repeater {
                        model: pipPage.poses
                        Pip {
                            required property string modelData
                            size: 48
                            pose: modelData
                            alive: false
                        }
                    }
                }
                Row {
                    spacing: LagoonTheme.space3
                    Pip { id: lively; size: LagoonTheme.pipSize }
                    SpeechBubble {
                        anchors.verticalCenter: parent.verticalCenter
                        compact: gallery.compact
                        maximumWidth: pipPage.width - lively.width - LagoonTheme.space3
                        text: "It cleans the floor."
                    }
                }
                SpeechBubble {
                    tail: "down"
                    compact: gallery.compact
                    maximumWidth: pipPage.width
                    text: "Hello! Do you want to play?"
                }
                LagoonButton { kind: "primary"; text: "Cheer"; onClicked: lively.cheer() }
            }
        }
    }

    MotionLayer {
        id: motion
        anchors.fill: parent
    }
    ConfettiBurst {
        id: still
        anchors.fill: parent
        seed: 7
    }
}
