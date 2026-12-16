// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T
import SnapAndSpell
import SnapAndSpell.Lagoon

// Which words, in the box: a card for each level with its pebbles and name, and under them what the
// chosen one asks for on the board picked. The chosen card has the selected fill, a heavy outline and
// a check, as LagoonSizeChoice's has; while the box is shaking they wait.
Column {
    id: root

    property var levels: ["starter", "explorer", "open"]
    property string chosen: "starter"
    // The size of the board picked, which sets how long the words are.
    property int boardSize: 3
    property bool busy: false
    property bool compact: false
    // False where the box has no height for the line under the cards; each card still says it to a
    // screen reader.
    property bool describes: true

    signal picked(string level)

    spacing: root.compact ? 4 : 8

    Accessible.role: Accessible.Grouping
    Accessible.name: LagoonPlayWording.levelGroup

    Row {
        id: cards

        width: parent.width
        spacing: root.compact ? 8 : 12
        LayoutMirroring.enabled: LagoonTheme.rightToLeft

        Repeater {
            model: root.levels

            T.AbstractButton {
                id: card

                required property int index
                required property string modelData
                readonly property bool on: card.modelData === root.chosen
                readonly property color ink: root.busy ? LagoonTheme.disabledInk
                                           : card.on ? LagoonTheme.selectedInk : LagoonTheme.text

                objectName: "level_" + card.modelData
                width: (cards.width - (root.levels.length - 1) * cards.spacing) / root.levels.length
                height: root.compact ? 52 : 64
                enabled: !root.busy
                focusPolicy: Qt.StrongFocus

                Accessible.role: Accessible.RadioButton
                Accessible.name: LagoonPlayWording.levelName(card.modelData) + ". "
                                 + LagoonPlayWording.levelWords(card.modelData, root.boardSize)
                Accessible.checked: card.on

                onClicked: {
                    LagoonTheme.cue("tap");
                    root.picked(card.modelData);
                }
                Keys.onReturnPressed: card.clicked()

                background: Item {
                    Rectangle {
                        y: 4
                        width: parent.width
                        height: parent.height
                        radius: face.radius
                        color: LagoonTheme.alpha(LagoonTheme.shadow, 0.42)
                        visible: !root.busy
                    }
                    Rectangle {
                        id: face
                        y: card.down ? LagoonTheme.pressDepth : 0
                        width: parent.width
                        height: parent.height
                        radius: root.compact ? LagoonTheme.radiusM : LagoonTheme.radiusL
                        color: root.busy ? LagoonTheme.disabledFill : card.on ? LagoonTheme.selected : LagoonTheme.paper
                        border.width: card.on ? LagoonTheme.edgeSelected : root.busy ? 0 : LagoonTheme.edgeControl
                        border.color: card.on ? (root.busy ? LagoonTheme.disabledInk : LagoonTheme.text) : LagoonTheme.edge
                    }
                    OutlineRing {
                        anchors.fill: parent
                        visible: root.busy && !card.on
                        radius: face.radius
                        color: LagoonTheme.disabledInk
                        dashed: true
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -(LagoonTheme.focusWidth + LagoonTheme.focusGap)
                        radius: face.radius + LagoonTheme.focusWidth + LagoonTheme.focusGap
                        color: "transparent"
                        border.width: LagoonTheme.focusWidth
                        border.color: LagoonTheme.focusOnGround
                        visible: card.visualFocus
                    }
                    // The check of the chosen one.
                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: -6
                        y: -8
                        width: 26
                        height: 26
                        radius: 13
                        color: LagoonTheme.badgeFill
                        border.width: 3
                        border.color: LagoonTheme.tileInk
                        visible: card.on

                        LagoonIcon {
                            anchors.centerIn: parent
                            name: "check"
                            size: 16
                            color: LagoonTheme.tileInk
                        }
                    }
                }

                contentItem: Item {
                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 8
                        spacing: root.compact ? 2 : 4

                        LagoonLevelPebbles {
                            anchors.horizontalCenter: parent.horizontalCenter
                            lit: card.index + 1
                            outline: card.ink
                        }
                        LagoonLabel {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            role: "buttonS"
                            compact: root.compact
                            size: LagoonTheme.textSize("buttonS", root.compact)
                            color: card.ink
                            text: LagoonPlayWording.levelName(card.modelData)
                            // A long name in a narrow card or at large text gets smaller, to the
                            // least size, and is never cut.
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: LagoonTheme.minTextSize
                            decorative: true
                        }
                    }
                }
            }
        }
    }

    LagoonLabel {
        width: parent.width
        role: "caption"
        compact: root.compact
        color: LagoonTheme.groundInk
        horizontalAlignment: LagoonTheme.rightToLeft ? Text.AlignRight : Text.AlignLeft
        wrapMode: Text.WordWrap
        text: LagoonPlayWording.levelWords(root.chosen, root.boardSize)
        visible: root.describes
        decorative: true
    }
}
