// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// The panel of the playing screen that says what to look for (DESIGN.md, section 3): a slot for each
// goal word with the bonus words in the grid's last cell, or, on an Open board, the words found so
// far, newest first. It is bound to a GoalModel's `goalSlots`; what a find earns is shown when its
// jewel lands (receive() and addBonus()), not when the game counts it.
Item {
    id: root

    required property var goal
    property int columns: 2
    property bool compact: false
    property bool open: false
    // How many rows of words an Open board's list may take.
    property int openRows: 2

    // The slots drawn as found.
    property int shownCount: 0
    // The bonus words whose star has landed, in the order they were found.
    property var shownBonus: []
    readonly property int slotCount: slots.count

    readonly property real sidePadding: root.compact ? 10 : 16
    readonly property real endPadding: root.compact ? 8 : 14
    // A compact slot is drawn 38 high and takes a 48 high touch (LagoonPlaySlot's `hit`), which reaches 5
    // into the gap each side; at 6 the touches of two rows meet in 4, which the audit allows, and
    // the finger that lands there has the lower row.
    readonly property real gap: root.compact ? 6 : 8
    readonly property real corner: root.compact ? LagoonTheme.radiusM : LagoonTheme.radiusL
    readonly property real lip: LagoonTheme.elevations[2].lip
    readonly property int columnCount: Math.max(1, root.columns)
    readonly property real cellWidth: Math.max(0, (root.width - 2 * root.sidePadding
                                                   - (root.columnCount - 1) * root.gap) / root.columnCount)
    readonly property real slotHeight: Math.max(root.compact ? LagoonTheme.slotHeightCompact : LagoonTheme.slotHeight,
        LagoonTheme.textSize("word", root.compact) * 1.1 + (root.compact ? 6 : 12))
    readonly property int compactChips: 2
    readonly property var openShown: root.shownBonus.slice().reverse().slice(0, root.columnCount * root.openRows)

    signal slotAsked(int index)

    // The heading's line in each size, measured the way the heading itself is set.
    LagoonLabel { id: headingRuler; visible: false; decorative: true; role: "heading"; text: "Ag" }
    LagoonLabel { id: headingRulerSmall; visible: false; decorative: true; role: "buttonS"; text: "Ag" }

    // How tall the panel is in the given size and number of columns, before it is made: the screen
    // chooses the size from it, so it cannot be read from the panel's own height. The bonus words
    // are a cell of the grid, or a row under a single column.
    function heightFor(small, columns) {
        const gap = small ? 5 : 8;
        const end = small ? 8 : 14;
        const cell = Math.max(small ? LagoonTheme.slotHeightCompact : LagoonTheme.slotHeight,
                              LagoonTheme.textSize("word", small) * 1.1 + (small ? 6 : 12));
        const heading = small ? headingRulerSmall.height : headingRuler.height;
        let body;
        if (root.open) {
            body = root.openRows * cell + (root.openRows - 1) * gap;
        } else if (columns > 1) {
            const rows = Math.ceil((root.goal.targetCount + 1) / columns);
            body = rows * cell + (rows - 1) * gap;
        } else {
            body = root.goal.targetCount * (cell + gap) + (small ? 24 : 32);
        }
        return 2 * end + heading + gap + body;
    }

    function slotAt(index) {
        return slots.itemAt(index);
    }

    function receive(index) {
        const slot = slots.itemAt(index);
        if (!slot || slot.shown)
            return;
        slot.receive();
        root.recount();
    }

    // Where a bonus star flies to.
    function bonusTarget() {
        return root.open ? countLabel : star;
    }

    function addBonus(word) {
        if (root.shownBonus.indexOf(word) >= 0)
            return;
        root.shownBonus = root.shownBonus.concat([word]);
        chips.append({"word": word, "arriving": true});
    }

    // "You have that one already": the slot wiggles; a bonus word's place does for a bonus word.
    function nudge(index) {
        const slot = index >= 0 ? slots.itemAt(index) : null;
        if (slot)
            slot.nudge();
        else
            bonusWiggle.restart();
    }

    function recount() {
        let count = 0;
        for (let i = 0; i < slots.count; ++i) {
            if (slots.itemAt(i)?.shown)
                ++count;
        }
        root.shownCount = count;
    }

    // As the board stands now, with nothing on its way.
    function reset() {
        root.shownBonus = root.goal.bonusWords.slice();
        chips.clear();
        for (const word of root.shownBonus)
            chips.append({"word": word, "arriving": false});
        for (let i = 0; i < slots.count; ++i)
            (slots.itemAt(i) as LagoonPlaySlot)?.sync();
        root.recount();
    }

    implicitWidth: 320
    implicitHeight: column.height + 2 * root.endPadding

    LayoutMirroring.enabled: LagoonTheme.rightToLeft
    LayoutMirroring.childrenInherit: true

    Component.onCompleted: root.reset()

    Connections {
        target: root.goal
        function onBoardChanged() {
            root.reset();
        }
    }

    ListModel {
        id: chips
    }

    component Chip: Rectangle {
        id: chip

        property string label: ""
        property bool compact: false

        width: chipText.implicitWidth + (chip.compact ? 18 : 24)
        height: Math.max(chip.compact ? 24 : 32, chipText.lineHeight + 4)
        radius: height / 2
        color: LagoonTheme.paper
        border.width: LagoonTheme.edgeControl
        border.color: LagoonTheme.edge

        LagoonLabel {
            id: chipText
            anchors.centerIn: parent
            size: LagoonTheme.textSize(chip.compact ? "caption" : "body", chip.compact)
            lineRatio: 1.2
            font.family: LagoonTheme.readingFont
            font.weight: Font.Bold
            text: chip.label
        }
    }

    // The panel's lip, then the panel.
    Rectangle {
        y: root.lip
        width: root.width
        height: root.height
        radius: root.corner
        color: LagoonTheme.alpha(LagoonTheme.shadow, LagoonTheme.panelLipOpacity)
    }
    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: LagoonTheme.panel
    }

    Column {
        id: column

        x: root.sidePadding
        y: root.endPadding
        width: Math.max(0, root.width - 2 * root.sidePadding)
        spacing: root.gap

        Item {
            width: column.width
            height: headingLabel.height

            LagoonLabel {
                id: headingLabel
                anchors.left: parent.left
                anchors.right: countLabel.left
                anchors.rightMargin: LagoonTheme.space3
                role: root.compact ? "buttonS" : "heading"
                text: root.open ? LagoonPlayWording.wordsFound : LagoonPlayWording.wordsToFind
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                Accessible.role: Accessible.Heading
            }
            LagoonLabel {
                id: countLabel
                anchors.right: parent.right
                anchors.baseline: headingLabel.baseline
                size: LagoonTheme.textSize(root.compact ? "caption" : "body", root.compact)
                lineRatio: 1.2
                font.family: LagoonTheme.readingFont
                font.weight: Font.Bold
                color: LagoonTheme.textSoft
                text: root.open ? String(root.shownBonus.length)
                                : LagoonPlayWording.countOf(root.shownCount, root.slotCount)
            }
        }

        // The goal words.
        Grid {
            id: grid
            columns: root.columnCount
            spacing: root.gap
            visible: !root.open

            Repeater {
                id: slots
                model: root.goal.goalSlots

                onItemAdded: root.recount()

                LagoonPlaySlot {
                    id: slot

                    required property int index
                    // The model's roles, taken under names of their own: `found` is not drawn
                    // until the jewel lands.
                    required property var model

                    width: root.cellWidth
                    compact: root.compact
                    letters: slot.model.letters
                    found: slot.model.found
                    family: slot.model.family
                    word: slot.model.word
                    hinted: slot.model.hinted
                    askable: root.goal.helpAllowed
                    onAsked: root.slotAsked(slot.index)
                    Component.onCompleted: slot.sync()
                }
            }

            // The bonus words: a cell of the grid, or in one column a row under the slots.
            Item {
                id: bonusCell

                readonly property bool boxed: root.columnCount > 1
                readonly property real inset: boxed ? (root.compact ? 9 : 14) : 0
                property real shift: 0

                width: root.cellWidth
                height: Math.max(boxed ? root.slotHeight : (root.compact ? 24 : 32), bonusFlow.height + 4)
                transform: Translate { x: bonusCell.shift }

                Accessible.role: Accessible.Grouping
                Accessible.name: LagoonPlayWording.bonusWords + ": " + root.shownBonus.join(", ")

                SequentialAnimation {
                    id: bonusWiggle
                    NumberAnimation { target: bonusCell; property: "shift"; to: LagoonTheme.reducedMotion ? 0 : -6; duration: 80 }
                    NumberAnimation { target: bonusCell; property: "shift"; to: LagoonTheme.reducedMotion ? 0 : 5; duration: 100 }
                    NumberAnimation { target: bonusCell; property: "shift"; to: 0; duration: 100 }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: root.compact ? LagoonTheme.radiusS : LagoonTheme.radiusM
                    color: LagoonTheme.paper
                    visible: bonusCell.boxed
                }
                LagoonJewel {
                    id: star
                    anchors.left: parent.left
                    anchors.leftMargin: bonusCell.inset
                    anchors.verticalCenter: parent.verticalCenter
                    family: "bonus"
                    size: root.compact ? 24 : 32
                }
                Flow {
                    id: bonusFlow
                    anchors.left: star.right
                    anchors.leftMargin: root.compact ? 6 : 8
                    anchors.right: parent.right
                    anchors.rightMargin: bonusCell.inset / 2
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: root.compact ? 5 : 8

                    // In a grid cell the star says it alone once there are words beside it.
                    LagoonLabel {
                        width: Math.min(implicitWidth, bonusFlow.width)
                        height: root.compact ? 24 : 32
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignLeft
                        elide: Text.ElideRight
                        role: "label"
                        size: LagoonTheme.textSize("label", false) * (root.compact ? 0.875 : 1)
                        color: LagoonTheme.textSoft
                        text: LagoonPlayWording.bonusWords
                        // In a cell too narrow for the words the star says it alone.
                        visible: !bonusCell.boxed || (chips.count === 0 && implicitWidth <= bonusFlow.width)
                    }
                    Repeater {
                        model: chips

                        Chip {
                            id: wordChip

                            required property int index
                            required property string word
                            required property bool arriving

                            label: wordChip.word
                            compact: root.compact
                            // The newest two, in a grid's cell: more would grow the row.
                            visible: !bonusCell.boxed || wordChip.index >= chips.count - root.compactChips

                            NumberAnimation {
                                id: scaleIn
                                target: wordChip; property: "scale"; from: 0; to: 1
                                duration: LagoonTheme.bonus.chip
                                easing.type: LagoonTheme.curve.pop.type
                                easing.overshoot: LagoonTheme.curve.pop.overshoot
                            }
                            NumberAnimation {
                                id: fadeIn
                                target: wordChip; property: "opacity"; from: 0; to: 1
                                duration: LagoonTheme.reduced.fade
                            }
                            Component.onCompleted: {
                                if (!wordChip.arriving)
                                    return;
                                if (LagoonTheme.reducedMotion)
                                    fadeIn.start();
                                else
                                    scaleIn.start();
                            }
                        }
                    }
                    Chip {
                        label: "+" + (chips.count - root.compactChips)
                        compact: root.compact
                        visible: bonusCell.boxed && chips.count > root.compactChips
                    }
                }
            }
        }

        // An Open board's words.
        Grid {
            columns: root.columnCount
            spacing: root.gap
            visible: root.open

            Repeater {
                model: root.open ? root.openShown : []

                LagoonPlaySlot {
                    required property string modelData

                    width: root.cellWidth
                    // A narrow cell takes the phone's sizes, so a long word is not squeezed.
                    compact: root.compact || root.cellWidth < 180
                    family: "bonus"
                    word: modelData
                    letters: modelData.length
                    shown: true
                    ticked: false
                }
            }
            // The room the first word will take.
            Item {
                width: root.cellWidth
                height: root.slotHeight
                visible: root.open && root.shownBonus.length === 0
            }
        }
    }
}
