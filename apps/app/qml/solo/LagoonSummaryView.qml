// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// After a board: Pip's headline, the words found with their jewels, the bonus words, and Play again
// (after a real board, New board) over Home. Cleared and finished early are the same screen, and Pip is as glad of either. There are
// no points, and nothing says what was missed.
Item {
    id: root

    required property var goal
    // Every word was found.
    property bool cleared: false
    // What the main button says.
    property string againText: LagoonPlayWording.playAgain

    signal closed
    signal playAgain
    // Back to the box, to choose another size of board.
    signal sizeRequested
    signal homeRequested

    readonly property bool compact: root.width < LagoonTheme.compactWidth || root.height < 500
    readonly property bool portrait: root.height > root.width
    readonly property bool shortLandscape: !root.portrait && root.height < 500
    readonly property real edge: root.compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property real side: root.portrait ? (root.compact ? root.edge : Math.min(97, root.width * 0.12)) : 56
    readonly property real halfWidth: root.portrait ? root.width - 2 * root.side : (root.width - 2 * root.side - 40) / 2
    readonly property real panelWidth: Math.min(640, root.halfWidth)
    // What was found did not reach the disk.
    readonly property bool unsaved: root.goal.saveFailed === true
    // No goal words to list: an Open board, or a real board that holds none.
    readonly property bool openLevel: root.goal.boardLevel === "open" || root.goal.targetCount === 0

    // [{word, family}], gathered when the screen is shown: the child's finds, and not the word that
    // Pip filled in to finish the board.
    property var words: []
    property bool pipHelped: false
    property var bonus: []
    readonly property int columns: root.portrait ? 2 : 1
    // The words in rows, so that an odd last one sits in the middle.
    readonly property var rows: {
        const out = [];
        for (let i = 0; i < root.words.length; i += root.columns)
            out.push(root.words.slice(i, i + root.columns));
        return out;
    }

    function gather() {
        const found = [];
        let helped = false;
        for (let i = 0; i < slots.count; ++i) {
            const slot = slots.objectAt(i) as SlotRecord;
            if (slot && slot.model.rescued)
                helped = true;
            else if (slot && slot.model.found)
                found.push({"word": slot.model.word, "family": slot.model.family});
        }
        root.pipHelped = helped;
        if (root.openLevel) {
            // An Open board has no goal words: its words are the finds, newest first.
            root.words = root.goal.bonusWords.slice().reverse().map(word => ({"word": word, "family": "bonus"}));
            root.bonus = [];
        } else {
            root.words = found;
            root.bonus = root.goal.bonusWords.slice();
        }
        list.contentY = 0;
    }

    // One row of the game's slot model, held so that it can be read.
    component SlotRecord: QtObject {
        required property var model
    }

    Instantiator {
        id: slots
        model: root.goal.goalSlots
        delegate: SlotRecord {}
    }

    Connections {
        target: root.goal
        function onStateChanged() {
            if (root.goal.state === "resting") {
                root.gather();
                if (root.cleared)
                    pip.cheer(2);
            }
        }
    }
    Component.onCompleted: {
        if (root.goal.state === "resting")
            root.gather();
    }

    LagoonPlayBar {
        id: bar
        width: parent.width
        compact: root.compact
        closes: true
        showGrownUps: false
        onBackRequested: root.closed()
    }

    // --- Pip and what Pip says ------------------------------------------------
    Item {
        id: headline

        readonly property real bubbleRoom: bubble.height + (root.compact ? 12 : 18)
        readonly property real pipSize: {
            const wanted = root.compact ? 150 : root.portrait ? 270 : 260;
            const room = root.portrait ? (root.height - bar.height - buttons.height) * 0.42 - bubbleRoom
                                       : root.height - bar.height - buttons.height - bubbleRoom - 48;
            return Math.max(56, Math.min(wanted, room));
        }

        x: root.portrait ? root.side
                         : LagoonTheme.rightToLeft ? root.width - root.side - width : root.side
        // On a phone it comes up as far as the foot of the bar's buttons, no further.
        y: root.portrait ? bar.height - (root.compact ? 2 : 0)
                         : bar.height + Math.max(0, (buttons.y - bar.height - height) / 2)
        width: root.halfWidth
        height: bubbleRoom + pipSize

        SpeechBubble {
            id: bubble
            objectName: "summaryBubble"
            anchors.horizontalCenter: parent.horizontalCenter
            tail: "down"
            compact: root.compact || !root.portrait
            maximumWidth: root.halfWidth
            voiced: true
            text: root.cleared && !root.pipHelped ? LagoonPlayWording.allFound(root.words.length)
                                                  : LagoonPlayWording.someFound(root.words.length)
        }
        Pip {
            id: pip
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            size: headline.pipSize
            speaks: true
            onPressed: bubble.again()
            pose: root.cleared ? "cheer" : "happy"
        }
    }

    // --- the words -----------------------------------------------------------
    Item {
        id: panelRoom

        x: root.portrait ? (root.width - width) / 2
                         : LagoonTheme.rightToLeft ? root.side + (root.halfWidth - width) / 2
                                                   : root.width - root.side - root.halfWidth + (root.halfWidth - width) / 2
        y: root.portrait ? headline.y + headline.height + LagoonTheme.space3 : bar.height
        width: root.panelWidth
        height: root.portrait ? Math.max(0, buttons.y - y - LagoonTheme.space4)
                              : root.height - bar.height - LagoonTheme.space5

        LagoonPanel {
            id: panel

            compact: root.compact
            padding: root.compact ? LagoonTheme.space3 : 20
            width: parent.width
            height: Math.min(parent.height, wordsColumn.height + 2 * padding)
            anchors.verticalCenter: parent.verticalCenter
            visible: root.words.length > 0 || root.bonus.length > 0

            Flickable {
                id: list
                width: panel.width - 2 * panel.padding
                height: panel.height - 2 * panel.padding
                contentHeight: wordsColumn.height
                // Only a list too long for the panel is cut off at its edge.
                clip: interactive
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height

                Column {
                    id: wordsColumn

                    width: list.width
                    spacing: root.compact ? LagoonTheme.space2 : LagoonTheme.space3

                    LayoutMirroring.enabled: LagoonTheme.rightToLeft
                    LayoutMirroring.childrenInherit: true

                    LagoonLabel {
                        width: parent.width
                        role: "heading"
                        compact: root.compact
                        text: LagoonPlayWording.myWords
                        horizontalAlignment: Text.AlignLeft
                    }
                    Column {
                        width: parent.width
                        spacing: LagoonTheme.space2

                        Repeater {
                            model: root.rows

                            Row {
                                id: wordRow

                                required property var modelData
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: LagoonTheme.space2

                                Repeater {
                                    model: wordRow.modelData

                                    LagoonPlaySlot {
                                        required property var modelData

                                        width: (wordsColumn.width - (root.columns - 1) * LagoonTheme.space2) / root.columns
                                        height: Math.max(implicitHeight, root.compact ? 44 : 60)
                                        compact: root.compact
                                        word: modelData.word
                                        family: modelData.family
                                        letters: modelData.word.length
                                        shown: true
                                    }
                                }
                            }
                        }
                    }
                    Flow {
                        width: parent.width
                        spacing: LagoonTheme.space2
                        visible: root.bonus.length > 0

                        LagoonJewel {
                            family: "bonus"
                            size: 28
                        }
                        LagoonLabel {
                            height: 28
                            verticalAlignment: Text.AlignVCenter
                            role: "label"
                            text: LagoonPlayWording.bonusWords
                        }
                        Repeater {
                            model: root.bonus

                            Rectangle {
                                id: chip

                                required property string modelData

                                width: chipText.implicitWidth + 24
                                height: Math.max(28, chipText.lineHeight + 4)
                                radius: height / 2
                                color: LagoonTheme.paper
                                border.width: LagoonTheme.edgeControl
                                border.color: LagoonTheme.edge

                                LagoonLabel {
                                    id: chipText
                                    anchors.centerIn: parent
                                    size: LagoonTheme.textSize("body", false)
                                    lineRatio: 1.2
                                    font.family: LagoonTheme.readingFont
                                    font.weight: Font.Bold
                                    text: chip.modelData
                                }
                            }
                        }
                    }
                    LagoonLabel {
                        width: parent.width
                        objectName: "summarySafe"
                        visible: !root.cleared || root.unsaved
                        role: "body"
                        color: LagoonTheme.textSoft
                        text: root.unsaved ? LagoonPlayWording.notSaved : LagoonPlayWording.wordsSafe
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }
    }

    // --- the ways on ---------------------------------------------------------
    Column {
        id: buttons

        x: root.portrait ? (root.width - width) / 2
                         : LagoonTheme.rightToLeft ? root.width - root.side - root.halfWidth + (root.halfWidth - width) / 2
                                                   : root.side + (root.halfWidth - width) / 2
        y: root.height - height - (root.compact ? LagoonTheme.space3 : LagoonTheme.space5)
        width: Math.min(root.panelWidth, root.portrait ? root.panelWidth : 480)
        spacing: root.compact ? 14 : 18

        LagoonButton {
            objectName: "playAgainButton"
            width: parent.width
            kind: "primary"
            target: "main"
            compact: root.compact
            iconName: "retry"
            text: root.againText
            onClicked: root.playAgain()
        }
        // On a phone on its side there is not the height for three buttons in a column: the two that are not
        // the way on share a row.
        Grid {
            width: parent.width
            columns: root.shortLandscape ? 2 : 1
            columnSpacing: root.compact ? 10 : 14
            rowSpacing: buttons.spacing

            LagoonPlayButton {
                objectName: "changeSizeButton"
                width: root.shortLandscape ? (parent.width - parent.columnSpacing) * 0.58 : parent.width
                compact: root.compact
                text: LagoonPlayWording.changeSize
                onClicked: root.sizeRequested()
            }
            LagoonPlayButton {
                objectName: "homeButton"
                width: root.shortLandscape ? (parent.width - parent.columnSpacing) * 0.42 : parent.width
                compact: root.compact
                glyph: "home"
                text: LagoonPlayWording.home
                onClicked: root.homeRequested()
            }
        }
    }
}
