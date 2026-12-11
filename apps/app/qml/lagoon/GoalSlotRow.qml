// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// The goal words of a board in a grid, on a panel with an optional heading. The bonus words are the grid's
// last cell (DESIGN.md, section 3); in one column that cell is a plain row under the slots, with its label.
// The width is the parent's to give; the height follows from the content.
Item {
    id: root

    // [{word: string, letters: int, family: string, found: bool}]: the board as it begins. Assigning it
    // makes the slots anew, so do not bind it to something that changes as words are found: hand each
    // found word to fill() when its jewel arrives. Before assigning the next board, finish() the
    // MotionLayer, so that no jewel is left in flight toward a slot that is going.
    property var goals: []
    property int columns: 2
    property bool compact: false
    // The header is shown when there is a heading. Both strings come translated from the screen.
    property string heading: ""
    property string countText: ""
    property var bonusWords: []
    property string bonusLabel: ""
    property bool showBonus: true

    readonly property int foundCount: {
        const list = root.goals || [];
        let count = 0;
        for (let i = 0; i < list.length; ++i) {
            if (list[i].found === true || root.filled[i] !== undefined)
                ++count;
        }
        return count;
    }

    // The words that have arrived since `goals` was set, by index.
    property var filled: ({})

    readonly property real sidePadding: root.compact ? 10 : 16
    readonly property real endPadding: root.compact ? 8 : 14
    readonly property real gap: root.compact ? 5 : 8
    readonly property real corner: root.compact ? LagoonTheme.radiusM : LagoonTheme.radiusL
    readonly property real lip: LagoonTheme.elevations[2].lip
    readonly property int columnCount: Math.max(1, root.columns)
    readonly property real cellWidth: Math.max(0, (root.width - 2 * root.sidePadding
                                                   - (root.columnCount - 1) * root.gap) / root.columnCount)
    readonly property real slotHeight: root.compact ? LagoonTheme.slotHeightCompact : LagoonTheme.slotHeight
    readonly property int compactChips: 2
    readonly property int hiddenChips: root.compact
                                       ? Math.max(0, (root.bonusWords || []).length - root.compactChips) : 0

    // The bonus words that were already there, and the ones that are arriving now.
    property var knownWords: []
    property var arrivingWords: []
    property bool ready: false

    function slotAt(index) {
        return slots.itemAt(index);
    }

    // A word that is not this slot's goal (where the goal says its word) does nothing: it is a late
    // arrival from another board.
    function fill(index, word) {
        const slot = slots.itemAt(index);
        if (!slot)
            return;
        const wanted = root.goals[index].word || "";
        if (word && wanted !== "" && word !== wanted)
            return;
        if (word)
            slot.word = word;
        const next = Object.assign({}, root.filled);
        next[index] = slot.word;
        root.filled = next;
        slot.receive();
    }

    // Where the bonus star flies to.
    function bonusTarget() {
        return star;
    }

    // Changes the chips one at a time, so that only a new word's chip is made, and moves.
    function syncChips(animate) {
        const words = root.bonusWords || [];
        // On a phone the newest two show, then how many more there are.
        const shown = root.compact ? words.slice(-root.compactChips) : words.slice();
        root.arrivingWords = animate ? words.filter(w => root.knownWords.indexOf(w) < 0) : [];
        root.knownWords = words.slice();
        for (let i = chips.count - 1; i >= 0; --i) {
            if (shown.indexOf(chips.get(i).word) < 0)
                chips.remove(i);
        }
        for (let i = 0; i < shown.length; ++i) {
            if (i >= chips.count || chips.get(i).word !== shown[i])
                chips.insert(i, {"word": shown[i]});
        }
        if (chips.count > shown.length)
            chips.remove(shown.length, chips.count - shown.length);
        root.arrivingWords = [];
    }

    implicitWidth: 320
    implicitHeight: column.height + 2 * root.endPadding

    LayoutMirroring.enabled: LagoonTheme.rightToLeft
    LayoutMirroring.childrenInherit: true

    onGoalsChanged: root.filled = ({})
    onBonusWordsChanged: {
        if (root.ready)
            root.syncChips(true);
    }
    onCompactChanged: {
        if (root.ready)
            root.syncChips(false);
    }
    Component.onCompleted: {
        root.syncChips(false);
        root.ready = true;
    }

    ListModel {
        id: chips
    }

    component Chip: Rectangle {
        id: chip

        property string label: ""
        // An inline component cannot see the file's ids, so it is told.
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
            visible: root.heading !== ""

            LagoonLabel {
                id: headingLabel
                anchors.left: parent.left
                anchors.right: countLabel.left
                anchors.rightMargin: LagoonTheme.space3
                role: root.compact ? "buttonS" : "heading"
                text: root.heading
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
                text: root.countText
            }
        }

        Grid {
            id: grid

            columns: root.columnCount
            spacing: root.gap

            Repeater {
                id: slots
                model: root.goals

                GoalSlot {
                    required property var modelData

                    width: root.cellWidth
                    compact: root.compact
                    word: modelData.word || ""
                    letters: modelData.letters || (modelData.word || "").length || 3
                    family: modelData.family || "home"
                    found: modelData.found === true
                }
            }

            Item {
                id: bonusCell

                readonly property bool boxed: root.columnCount > 1
                readonly property real inset: boxed ? (root.compact ? 9 : 14) : 0

                width: root.cellWidth
                height: Math.max(boxed ? root.slotHeight : (root.compact ? 24 : 32), bonusFlow.height + 6)
                visible: root.showBonus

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
                    empty: false
                }

                Flow {
                    id: bonusFlow

                    anchors.left: star.right
                    anchors.leftMargin: root.compact ? 6 : 8
                    anchors.right: parent.right
                    anchors.rightMargin: bonusCell.inset
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: root.compact ? 6 : 8

                    // In a grid cell the star says it alone once there are words beside it.
                    LagoonLabel {
                        width: Math.min(implicitWidth, bonusFlow.width)
                        height: root.compact ? 24 : 32
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignLeft
                        elide: Text.ElideRight
                        role: "label"
                        size: LagoonTheme.textSize("label", false) * (root.compact ? 0.875 : 1)
                        text: root.bonusLabel
                        visible: root.bonusLabel !== "" && (!bonusCell.boxed || chips.count === 0)
                    }

                    Repeater {
                        model: chips

                        Chip {
                            id: wordChip

                            required property string word

                            label: word
                            compact: root.compact

                            NumberAnimation {
                                id: scaleIn
                                target: wordChip
                                property: "scale"
                                from: 0
                                to: 1
                                duration: LagoonTheme.bonus.chip
                                easing.type: LagoonTheme.curve.pop.type
                                easing.overshoot: LagoonTheme.curve.pop.overshoot
                            }
                            NumberAnimation {
                                id: fadeIn
                                target: wordChip
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: LagoonTheme.reduced.fade
                            }
                            Component.onCompleted: {
                                if (root.arrivingWords.indexOf(wordChip.word) < 0)
                                    return;
                                if (LagoonTheme.reducedMotion)
                                    fadeIn.start();
                                else
                                    scaleIn.start();
                            }
                        }
                    }

                    Chip {
                        label: "+" + root.hiddenChips
                        compact: root.compact
                        visible: root.hiddenChips > 0
                    }
                }
            }
        }
    }
}
