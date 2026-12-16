// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T
import SnapAndSpell
import SnapAndSpell.Lagoon

// Which board: one card a size, each with a little picture of it. The chosen one has the selected
// fill, a heavy outline and a check; while the box is shaking they wait, flat and dashed.
Grid {
    id: root

    property var sizes: [3, 4]
    property int chosen: 3
    property bool busy: false
    property bool compact: false

    signal picked(int size)

    // With more than two in a row, a narrow card puts the picture over the numbers.
    readonly property real cardWidth: (root.width - (root.columns - 1) * root.spacing) / Math.max(1, root.columns)
    readonly property int lines: Math.ceil(root.sizes.length / Math.max(1, root.columns))
    readonly property bool stacked: root.cardWidth < (root.compact ? 130 : 170)
    // Stacked, a card holds the picture and the numbers one over the other; the numbers' line is about
    // 1.2 times their size, so the card grows with large text by that and not by more.
    readonly property real cardHeight: Math.max(root.compact ? (root.stacked ? 80 : 72) : (root.stacked ? 104 : 96),
        root.stacked ? LagoonTheme.textSize("word", root.compact) * 1.2 + (root.compact ? 30 : 44) + 22
                     : LagoonTheme.textSize("word", root.compact) * 1.6)

    columns: root.sizes.length
    spacing: root.sizes.length > 2 ? 12 : 14
    height: root.lines * root.cardHeight + (root.lines - 1) * root.spacing

    LayoutMirroring.enabled: LagoonTheme.rightToLeft

    Repeater {
        model: root.sizes

        T.AbstractButton {
            id: card

            required property var modelData
            readonly property int size: modelData
            objectName: "size" + size
            readonly property bool on: card.size === root.chosen
            readonly property color ink: root.busy ? LagoonTheme.disabledInk
                                       : card.on ? LagoonTheme.selectedInk : LagoonTheme.text

            width: root.cardWidth
            height: root.cardHeight
            enabled: !root.busy
            focusPolicy: Qt.StrongFocus

            Accessible.role: Accessible.RadioButton
            Accessible.name: LagoonPlayWording.sizeName(card.size)
            Accessible.checked: card.on

            onClicked: {
                LagoonTheme.cue("tap");
                root.picked(card.size);
            }
            Keys.onReturnPressed: card.clicked()

            background: Item {
                Rectangle {
                    y: 5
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
                    width: 30
                    height: 30
                    radius: 15
                    color: LagoonTheme.badgeFill
                    border.width: 3
                    border.color: LagoonTheme.tileInk
                    visible: card.on

                    LagoonIcon {
                        anchors.centerIn: parent
                        name: "check"
                        size: 18
                        color: LagoonTheme.tileInk
                    }
                }
            }

            contentItem: Item {
                Grid {
                    id: picture

                    readonly property real side: root.compact ? (root.stacked ? 30 : 42) : (root.stacked ? 44 : 60)
                    readonly property real cell: (side - (card.size - 1) * 3) / card.size

                    x: root.stacked ? (parent.width - width) / 2 : (parent.width - width - 14 - label.width) / 2
                    y: root.stacked ? (parent.height - height - label.height - 4) / 2 : (parent.height - height) / 2
                    columns: card.size
                    spacing: 3

                    Repeater {
                        model: card.size * card.size

                        Rectangle {
                            width: picture.cell
                            height: picture.cell
                            radius: picture.cell * 0.25
                            color: LagoonTheme.tile
                            border.width: picture.cell > 7 ? 1.5 : 1
                            border.color: LagoonTheme.tileInk
                        }
                    }
                }
                LagoonLabel {
                    id: label
                    x: root.stacked ? (parent.width - width) / 2 : picture.x + picture.width + 14
                    y: root.stacked ? picture.y + picture.height + 4 : (parent.height - height) / 2
                    height: lineHeight
                    verticalAlignment: Text.AlignVCenter
                    role: "word"
                    compact: root.compact
                    size: LagoonTheme.textSize("word", root.compact) * (root.stacked ? 0.85 : 1.06)
                    color: card.ink
                    // The same in every language, left to right.
                    text: "‎" + card.size + " × " + card.size
                    decorative: true
                }
            }
        }
    }
}
