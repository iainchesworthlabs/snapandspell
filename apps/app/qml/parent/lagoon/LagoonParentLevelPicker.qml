// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import SnapAndSpell.Lagoon

// The level a grown-up chooses (DESIGN.md, section 7, "Level picker"): three radio cards, side by side
// where there is room and one under another where there is not.
GridLayout {
    id: root

    property string current
    property bool compact: false

    signal chosen(string level)

    columns: width >= 520 * LagoonTheme.textScale ? 3 : 1
    uniformCellWidths: true
    columnSpacing: 10
    rowSpacing: LagoonTheme.space2

    Accessible.role: Accessible.Grouping
    Accessible.name: LagoonParentWording.level

    Repeater {
        model: LagoonParentWording.levels

        T.AbstractButton {
            id: card

            required property int index
            required property string modelData
            readonly property string level: modelData
            readonly property string label: LagoonParentWording.levelName(modelData)
            readonly property bool chosen: root.current === modelData
            readonly property real pad: root.compact ? 10 : LagoonTheme.space3

            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitWidth: 100
            implicitHeight: Math.max(LagoonTheme.targetChild, words.implicitHeight + 2 * pad)
            focusPolicy: Qt.StrongFocus
            hoverEnabled: true

            Accessible.role: Accessible.RadioButton
            Accessible.name: LagoonParentWording.level + ": " + card.label + ". "
                             + LagoonParentWording.levelSays(card.level)
            Accessible.checkable: true
            Accessible.checked: card.chosen

            Keys.onReturnPressed: card.clicked()
            Keys.onEnterPressed: card.clicked()
            onClicked: {
                LagoonTheme.cue("tap");
                root.chosen(card.level);
            }

            background: Item {
                Rectangle {
                    anchors.fill: parent
                    radius: LagoonTheme.radiusM
                    color: {
                        const base = card.chosen
                            ? Qt.tint(LagoonTheme.paper, LagoonTheme.alpha(LagoonTheme.selected, 0.12))
                            : LagoonTheme.paper;
                        return card.down ? LagoonTheme.wash(base, LagoonTheme.pressWash)
                                         : card.hovered ? LagoonTheme.wash(base, LagoonTheme.hoverWash) : base;
                    }
                    border.width: card.chosen ? LagoonTheme.edgeSelected : LagoonTheme.edgeControl
                    border.color: card.chosen ? LagoonTheme.text : LagoonTheme.edge
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -(LagoonTheme.focusWidth + LagoonTheme.focusGap)
                    radius: LagoonTheme.radiusM + LagoonTheme.focusWidth + LagoonTheme.focusGap
                    color: "transparent"
                    border.width: LagoonTheme.focusWidth
                    border.color: LagoonTheme.focus
                    visible: card.visualFocus
                }
            }

            contentItem: Item {
                ColumnLayout {
                    id: words
                    x: card.pad
                    y: card.pad
                    width: parent.width - 2 * card.pad
                    spacing: root.compact ? 2 : 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: LagoonTheme.space2

                        LagoonParentPebbles {
                            lit: card.index + 1
                        }
                        LagoonLabel {
                            Layout.fillWidth: true
                            role: "buttonS"
                            size: LagoonTheme.textSize("buttonS", false) + 1
                            text: card.label
                            wrapMode: Text.Wrap
                            decorative: true
                        }
                        Rectangle {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            radius: 14
                            color: card.chosen ? LagoonTheme.selected : "transparent"
                            border.width: LagoonTheme.edgeControl
                            border.color: card.chosen ? LagoonTheme.selected : LagoonTheme.edge
                            LagoonIcon {
                                anchors.centerIn: parent
                                visible: card.chosen
                                name: "check"
                                size: 18
                                color: LagoonTheme.selectedInk
                            }
                        }
                    }
                    LagoonLabel {
                        Layout.fillWidth: true
                        role: "caption"
                        text: LagoonParentWording.levelSays(card.level)
                        color: LagoonTheme.textSoft
                        wrapMode: Text.WordWrap
                        decorative: true
                    }
                }
            }
        }
    }
}
