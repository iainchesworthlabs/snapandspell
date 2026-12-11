// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// The goal words found, a cell for each word family: its jewel, its name, how many and up to three of
// them. A family with none yet is an empty socket that says so. The goal words that are in no family
// have a cell of their own, with a plain jewel, once there is one.
LagoonParentCard {
    id: root

    // ParentController.goalFamilies: {family, count, examples}.
    property var families: []
    readonly property var shown: families.filter(entry => entry.family !== "" || entry.count > 0)

    title: LagoonParentWording.familiesHeading

    GridLayout {
        Layout.fillWidth: true
        columns: root.width >= 320 * LagoonTheme.textScale ? 2 : 1
        uniformCellWidths: true
        columnSpacing: LagoonTheme.space2
        rowSpacing: LagoonTheme.space2

        Accessible.role: Accessible.List
        Accessible.name: LagoonParentWording.familiesHeading

        Repeater {
            model: root.shown

            Item {
                id: cell
                objectName: "family_" + (modelData.family === "" ? "none" : modelData.family)

                required property var modelData
                readonly property bool met: modelData.count > 0
                readonly property string name: LagoonParentWording.familyName(modelData.family)
                readonly property string detail: met ? modelData.examples.join(", ") : ParentWording.notMetYet
                readonly property real jewelSize: root.compact ? 30 : 36

                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitWidth: 100
                implicitHeight: Math.max(root.compact ? 56 : 60, line.implicitHeight + LagoonTheme.space4)

                Accessible.role: Accessible.ListItem
                Accessible.name: cell.met ? cell.name + ": " + cell.modelData.count + ". " + cell.detail
                                          : cell.name + ": " + cell.detail

                Rectangle {
                    anchors.fill: parent
                    radius: root.compact ? LagoonTheme.radiusS : LagoonTheme.radiusM
                    color: cell.met ? LagoonTheme.paper : "transparent"
                }
                OutlineRing {
                    anchors.fill: parent
                    visible: !cell.met
                    radius: root.compact ? LagoonTheme.radiusS : LagoonTheme.radiusM
                    color: LagoonTheme.alpha(LagoonTheme.edge, 0.55)
                    dashed: true
                }

                RowLayout {
                    id: line
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: root.compact ? LagoonTheme.space2 : LagoonTheme.space3
                    anchors.rightMargin: root.compact ? LagoonTheme.space2 : LagoonTheme.space3
                    spacing: root.compact ? LagoonTheme.space2 : LagoonTheme.space3

                    LagoonJewel {
                        visible: cell.modelData.family !== ""
                        family: cell.modelData.family
                        size: cell.jewelSize
                        empty: !cell.met
                    }
                    LagoonParentPlainJewel {
                        visible: cell.modelData.family === ""
                        size: cell.jewelSize
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: LagoonTheme.space2
                            LagoonLabel {
                                Layout.fillWidth: true
                                role: "buttonS"
                                size: LagoonTheme.textSize(root.compact ? "label" : "buttonS", false) - 1
                                text: cell.name
                                wrapMode: Text.Wrap
                                decorative: true
                            }
                            LagoonLabel {
                                visible: cell.met
                                role: "word"
                                size: LagoonTheme.textSize("body", false)
                                text: cell.modelData.count
                                decorative: true
                            }
                        }
                        // The words are the board's, which is English in every language.
                        LagoonLabel {
                            Layout.fillWidth: true
                            role: "caption"
                            text: cell.detail
                            color: LagoonTheme.textSoft
                            elide: Text.ElideRight
                            decorative: true
                        }
                    }
                }
            }
        }
    }
}
