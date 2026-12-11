// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell.Lagoon

// The words found on a real board (docs/design/lagoon, play-open): a panel with a heading, how many,
// and a star and a word for each, in as many columns as fit. A press, or Space on a word the
// keyboard is on, asks for it to be said. Before the first word it says what it is for.
//
// The owner gives it a width and a height; `wantedHeight` is what shows every word, `leastHeight`
// the heading and one row. It scrolls between the two and keeps the newest word in view.
LagoonPanel {
    id: root

    // [{word: string}], in the order found.
    property var words: []
    // Without its heading and count, where there is no room for them.
    property bool headless: false

    readonly property int count: root.words.length
    readonly property real rowHeight: Math.max(LagoonTheme.targetMin,
                                               LagoonTheme.textSize("word", compact) * 1.35)
    readonly property real gap: compact ? 6 : LagoonTheme.space2
    readonly property real leastWord: Math.max(130, LagoonTheme.textSize("word", compact) * 4.6)
    readonly property int columns: Math.max(1, Math.floor((width - 2 * padding + gap) / (leastWord + gap)))
    readonly property int rowsNeeded: Math.max(1, Math.ceil(root.count / root.columns))
    readonly property real headerHeight: headless ? 0 : heading.height + gap
    readonly property real emptyHeight: emptyColumn.implicitHeight
    readonly property real wantedHeight: 2 * padding + headerHeight
        + (root.count === 0 ? emptyHeight : rowsNeeded * (rowHeight + gap) - gap + 4)
    readonly property real leastHeight: 2 * padding + headerHeight + rowHeight + 4

    padding: headless ? LagoonTheme.space2 : compact ? LagoonTheme.space3 : LagoonTheme.space4

    Accessible.role: Accessible.Grouping
    Accessible.name: ScanWording.wordsFound

    // The chip of a word, or null.
    function chipFor(word) {
        const at = root.words.findIndex(entry => entry.word === word);
        return at >= 0 ? chips.itemAt(at) : null;
    }

    // A word that was found already was traced again: its place wiggles.
    function wiggle(word) {
        const chip = root.chipFor(word);
        if (chip) {
            list.reveal(chip);
            chip.wiggle();
        }
    }

    function showNewest() {
        list.contentY = Math.max(0, list.contentHeight - list.height);
    }

    onCountChanged: Qt.callLater(root.showNewest)
    onHeightChanged: Qt.callLater(root.showNewest)

    Item {
        id: header
        width: parent.width
        height: heading.height
        visible: !root.headless

        LagoonLabel {
            id: heading
            anchors.left: parent.left
            anchors.right: total.left
            anchors.rightMargin: LagoonTheme.space3
            role: root.compact ? "buttonS" : "heading"
            text: ScanWording.wordsFound
            horizontalAlignment: Text.AlignLeft
            elide: Text.ElideRight
            Accessible.role: Accessible.Heading
        }
        LagoonLabel {
            id: total
            anchors.right: parent.right
            anchors.baseline: heading.baseline
            visible: root.count > 0
            role: "caption"
            font.family: LagoonTheme.readingFont
            font.weight: Font.Bold
            color: LagoonTheme.textSoft
            text: root.count
            Accessible.name: LagoonScanWording.wordCount(root.count)
        }
    }

    Flickable {
        id: list
        y: root.headerHeight
        width: parent.width
        height: Math.max(0, parent.height - y)
        contentWidth: width
        contentHeight: root.count === 0 ? emptyColumn.implicitHeight : grid.implicitHeight + 4
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height + 0.5

        Accessible.role: Accessible.List
        Accessible.name: ScanWording.wordsFound

        function reveal(item) {
            if (item.y < contentY) {
                contentY = item.y;
            } else if (item.y + item.height > contentY + height) {
                contentY = item.y + item.height - height;
            }
        }

        Column {
            id: emptyColumn
            visible: root.count === 0
            width: list.width
            spacing: LagoonTheme.space1

            Row {
                spacing: LagoonTheme.space2
                LagoonJewel {
                    anchors.verticalCenter: parent.verticalCenter
                    family: "bonus"
                    empty: true
                    size: root.compact ? 24 : 30
                }
                LagoonLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, emptyColumn.width - 40)
                    role: "label"
                    wrapMode: Text.WordWrap
                    text: ScanWording.noWordsYet
                }
            }
            LagoonLabel {
                width: parent.width
                role: "caption"
                color: LagoonTheme.textSoft
                wrapMode: Text.WordWrap
                text: ScanWording.noWordsHint
            }
        }

        Grid {
            id: grid
            width: list.width
            columns: root.columns
            spacing: root.gap

            Repeater {
                id: chips
                model: root.words

                Item {
                    id: chip
                    objectName: "foundWord"
                    required property int index
                    required property var modelData
                    readonly property string word: chip.modelData.word
                    readonly property Item star: jewel
                    readonly property bool wiggling: shake.running

                    function say() {
                        LagoonTheme.cue("speak", chip.word);
                    }
                    function wiggle() {
                        still.restart();
                        if (!LagoonTheme.reducedMotion) {
                            shake.restart();
                        }
                    }

                    width: Math.floor((grid.width - (root.columns - 1) * root.gap) / root.columns)
                    height: root.rowHeight

                    activeFocusOnTab: true
                    Accessible.role: Accessible.ListItem
                    Accessible.name: ScanWording.foundName(chip.word)
                    Accessible.focusable: true
                    Accessible.onPressAction: chip.say()
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            chip.say();
                            event.accepted = true;
                        }
                    }
                    onActiveFocusChanged: {
                        if (activeFocus) {
                            list.reveal(chip);
                        }
                    }

                    SequentialAnimation {
                        id: shake
                        NumberAnimation { target: face; property: "rotation"; to: -4; duration: LagoonTheme.wrong.wiggle / 4 }
                        NumberAnimation { target: face; property: "rotation"; to: 3; duration: LagoonTheme.wrong.wiggle / 4 }
                        NumberAnimation { target: face; property: "rotation"; to: -2; duration: LagoonTheme.wrong.wiggle / 4 }
                        NumberAnimation { target: face; property: "rotation"; to: 0; duration: LagoonTheme.wrong.wiggle / 4 }
                    }
                    // With reduced motion the place is marked instead, for the same moment.
                    Timer {
                        id: still
                        interval: LagoonTheme.reduced.markHold
                    }

                    Rectangle {
                        id: face
                        anchors.fill: parent
                        radius: root.compact ? LagoonTheme.radiusS : LagoonTheme.radiusM
                        color: mouse.pressed ? LagoonTheme.wash(LagoonTheme.paper, LagoonTheme.pressWash)
                               : still.running ? LagoonTheme.success : LagoonTheme.paper
                        border.width: chip.activeFocus ? LagoonTheme.focusWidth : LagoonTheme.edgeControl
                        border.color: chip.activeFocus ? LagoonTheme.focus : LagoonTheme.successShade
                        antialiasing: true

                        LagoonJewel {
                            id: jewel
                            anchors.left: parent.left
                            anchors.leftMargin: root.compact ? 9 : 14
                            anchors.verticalCenter: parent.verticalCenter
                            family: "bonus"
                            size: root.compact ? 24 : 30
                        }
                        LagoonLabel {
                            anchors.left: jewel.right
                            anchors.leftMargin: root.compact ? 7 : 10
                            anchors.right: parent.right
                            anchors.rightMargin: LagoonTheme.space2
                            anchors.verticalCenter: parent.verticalCenter
                            decorative: true
                            role: "word"
                            compact: root.compact
                            text: chip.word
                            color: still.running ? LagoonTheme.successInk : LagoonTheme.text
                            horizontalAlignment: Text.AlignLeft
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: LagoonTheme.minTextSize
                        }
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        onClicked: chip.say()
                    }
                }
            }
        }
    }
}
