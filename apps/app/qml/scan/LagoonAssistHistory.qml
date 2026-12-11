// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// The earlier boards over the real board, in Lagoon (AssistHistory.qml's behaviour;
// docs/design/lagoon, history): newest first, each a small board with a star for each word found on
// it and a caption. An empty history says so.
ScanLagoonSheet {
    id: root

    required property AssistModel assist

    readonly property bool hasBoards: root.assist.history.length > 0
    readonly property int across: Math.max(2, Math.min(3, Math.floor(bodyWidth / 150)))
    readonly property real thumb: Math.floor(Math.min(196, (bodyWidth - 14 - (across - 1) * LagoonTheme.space4) / across))
    // The most stars drawn under a board; the caption has the number.
    readonly property int mostStars: Math.max(3, Math.floor(thumb / 22))

    title: ScanWording.earlierBoards
    onClose: root.open = false

    Grid {
        Layout.alignment: Qt.AlignHCenter
        visible: root.hasBoards
        columns: root.across
        columnSpacing: LagoonTheme.space4
        rowSpacing: LagoonTheme.space4

        Accessible.role: Accessible.List
        Accessible.name: ScanWording.earlierBoards

        Repeater {
            model: root.open ? root.assist.history : []

            Column {
                id: entry
                objectName: "earlierBoard"
                required property var modelData
                readonly property string caption: ScanWording.historyCaption(entry.modelData.rows,
                                                                             entry.modelData.found.length)

                width: root.thumb
                spacing: LagoonTheme.space1

                Accessible.role: Accessible.ListItem
                Accessible.name: entry.caption

                Rectangle {
                    id: mini
                    readonly property int across: Math.max(1, entry.modelData.columns)
                    readonly property real inset: width * 0.045
                    readonly property real cell: (width - 2 * inset) / across

                    width: root.thumb
                    height: 2 * inset + cell * entry.modelData.rows
                    radius: width * LagoonTheme.trayRadiusShare
                    color: LagoonTheme.tray
                    LayoutMirroring.enabled: false
                    LayoutMirroring.childrenInherit: true

                    Repeater {
                        model: entry.modelData.tiles

                        Rectangle {
                            id: die
                            required property int index
                            required property string modelData
                            x: mini.inset + (die.index % mini.across) * mini.cell + mini.cell * 0.05
                            y: mini.inset + Math.floor(die.index / mini.across) * mini.cell + mini.cell * 0.05
                            width: mini.cell * 0.9
                            height: width
                            radius: width * LagoonTheme.tileRadiusShare
                            color: LagoonTheme.tile

                            LagoonLabel {
                                anchors.centerIn: parent
                                decorative: true
                                role: "word"
                                // A picture of the board, not text to read.
                                size: die.width * (die.modelData.length > 1 ? 0.42 : 0.56)
                                lineRatio: 1.2
                                text: die.modelData === "QU" ? "Qu" : die.modelData
                                color: LagoonTheme.tileInk
                            }
                        }
                    }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 22
                    spacing: 2

                    Repeater {
                        model: Math.min(entry.modelData.found.length, root.mostStars)

                        LagoonJewel {
                            family: "bonus"
                            size: 20
                        }
                    }
                }
                LagoonLabel {
                    width: parent.width
                    decorative: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    role: "caption"
                    font.weight: Font.Bold
                    text: entry.caption
                }
            }
        }
    }

    ColumnLayout {
        visible: !root.hasBoards
        Layout.fillWidth: true
        Layout.bottomMargin: LagoonTheme.space3
        spacing: LagoonTheme.space3

        LagoonJewel {
            Layout.alignment: Qt.AlignHCenter
            family: "bonus"
            empty: true
            size: 64
        }
        LagoonLabel {
            Layout.fillWidth: true
            role: "heading"
            compact: root.compact
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: ScanWording.historyEmpty
        }
        LagoonLabel {
            Layout.fillWidth: true
            role: "body"
            color: LagoonTheme.textSoft
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: ScanWording.historyEmptyHint
        }
    }
}
