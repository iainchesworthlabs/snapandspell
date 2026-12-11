// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// Earlier boards, newest first, as a sheet over whatever screen opened it: each board as a small
// picture, the jewels it gave and how many words were found. It is there to look at. Close, Escape,
// the system's back and a press on the scrim put it away.
//
// `goal` gives the goal boards of this run (GoalModel.earlierBoards, not saved). `older` is the
// boards of free play that the store keeps (SoloModel.history), listed after them with a plain
// jewel for each word. Give it the whole window to dim.
FocusScope {
    id: root

    property var goal: null
    property var older: []
    property bool open: false

    readonly property var boards: {
        const recent = root.goal ? root.goal.earlierBoards : [];
        return recent.concat(root.older.map(board => ({
                    "rows": board.rows,
                    "columns": board.columns,
                    "tiles": board.tiles,
                    "words": board.found.length,
                    "found": board.found.map(() => "")
                })));
    }
    readonly property bool compact: root.width < LagoonTheme.compactWidth || root.height < 500
    readonly property bool empty: root.boards.length === 0

    visible: root.open || holder.opacity > 0
    enabled: root.open

    onOpenChanged: {
        if (root.open) {
            entrance.enter("sheet");
            closeButton.forceActiveFocus();
        } else {
            entrance.leave();
        }
    }
    Component.onCompleted: entrance.rest(root.open)

    Keys.onEscapePressed: event => {
        root.open = false;
        event.accepted = true;
    }
    Keys.onBackPressed: event => {
        root.open = false;
        event.accepted = true;
    }

    Rectangle {
        anchors.fill: parent
        color: LagoonTheme.scrim
        opacity: root.open ? LagoonTheme.scrimOpacity : 0
        Behavior on opacity {
            NumberAnimation { duration: LagoonTheme.ms(LagoonTheme.screen.scrim, LagoonTheme.reduced.screenFade) }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.open = false
            onWheel: wheel => wheel.accepted = true
        }
    }

    LagoonEntrance {
        id: entrance
        target: holder
    }

    Item {
        id: holder

        readonly property real pad: root.compact ? LagoonTheme.space3 : 28
        readonly property real margin: root.compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
        readonly property real inner: width - 2 * pad
        readonly property int columns: Math.max(2, Math.min(3, Math.floor(inner / 190)))
        readonly property real thumb: Math.min(196, inner / columns - 16)
        readonly property real cellHeight: thumb + (root.compact ? 62 : 74) * Math.max(1, LagoonTheme.textScale)

        width: Math.min(740, root.width - 2 * margin)
        height: Math.min(root.height - 2 * margin,
                         2 * pad + sheetHead.height + LagoonTheme.space4
                         + (root.empty ? 260 : Math.ceil(root.boards.length / columns) * cellHeight))
        x: (root.width - width) / 2
        y: (root.height - height) / 2
        opacity: 0

        Accessible.role: Accessible.Dialog
        Accessible.name: LagoonPlayWording.earlierBoards

        // A press on the sheet is not a press on the scrim.
        MouseArea {
            anchors.fill: parent
        }

        LagoonPanel {
            anchors.fill: parent
            kind: "sheet"
            compact: root.compact
            padding: 0
        }

        LayoutMirroring.enabled: LagoonTheme.rightToLeft
        LayoutMirroring.childrenInherit: true

        Item {
            id: sheetHead
            x: holder.pad
            y: holder.pad
            width: holder.inner
            height: Math.max(64, title.height)

            LagoonLabel {
                id: title
                anchors.left: parent.left
                anchors.right: closeButton.left
                anchors.rightMargin: LagoonTheme.space3
                anchors.verticalCenter: parent.verticalCenter
                role: "title"
                compact: root.compact
                text: LagoonPlayWording.earlierBoards
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.Wrap
            }
            LagoonButton {
                id: closeButton
                objectName: "historyClose"
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                onLight: true
                iconName: "close"
                accessibleName: LagoonPlayWording.close
                onClicked: root.open = false
            }
        }

        GridView {
            id: grid
            x: holder.pad
            y: holder.pad + sheetHead.height + LagoonTheme.space4
            width: holder.inner
            height: holder.height - y - holder.pad / 2
            visible: !root.empty
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            cellWidth: width / holder.columns
            cellHeight: holder.cellHeight
            model: root.boards

            Accessible.role: Accessible.List
            Accessible.name: LagoonPlayWording.earlierBoards

            delegate: Item {
                id: entry

                required property var modelData
                readonly property var gems: entry.modelData.found

                width: grid.cellWidth
                height: grid.cellHeight

                Accessible.role: Accessible.ListItem
                Accessible.name: LagoonPlayWording.boardCaption(entry.modelData.rows, entry.modelData.words)

                Column {
                    width: parent.width
                    spacing: root.compact ? 4 : 6

                    Rectangle {
                        id: tray

                        readonly property real pad: width * LagoonTheme.trayPaddingShare
                        readonly property real gap: width * LagoonTheme.tileGapShare
                        readonly property int columns: entry.modelData.columns
                        readonly property real tile: (width - 2 * pad - (columns - 1) * gap) / columns

                        anchors.horizontalCenter: parent.horizontalCenter
                        width: holder.thumb
                        height: width
                        radius: width * LagoonTheme.trayRadiusShare
                        color: LagoonTheme.trayFill

                        // The board never mirrors.
                        Grid {
                            x: tray.pad
                            y: tray.pad
                            columns: tray.columns
                            spacing: tray.gap
                            LayoutMirroring.enabled: false

                            Repeater {
                                model: entry.modelData.tiles

                                Rectangle {
                                    id: die

                                    required property string modelData

                                    width: tray.tile
                                    height: tray.tile
                                    radius: tray.tile * LagoonTheme.tileRadiusShare
                                    color: LagoonTheme.tileShade

                                    Rectangle {
                                        width: parent.width
                                        height: parent.height * 0.94
                                        radius: parent.radius
                                        color: LagoonTheme.tile
                                    }
                                    LagoonLabel {
                                        anchors.centerIn: parent
                                        role: "word"
                                        size: tray.tile * (die.modelData.length > 1 ? LagoonTheme.quShare
                                                                                    : LagoonTheme.letterShare)
                                        lineRatio: 1.2
                                        color: LagoonTheme.tileInk
                                        text: die.modelData === "QU" ? "Qu" : die.modelData
                                        decorative: true
                                    }
                                }
                            }
                        }
                    }
                    Row {
                        id: gemRow

                        readonly property real gem: root.compact ? 16 : 20
                        readonly property int most: Math.max(1, Math.floor(holder.thumb / (gem + 2)) - 1)

                        anchors.horizontalCenter: parent.horizontalCenter
                        height: gem + 2
                        spacing: 2

                        Repeater {
                            model: entry.gems.slice(0, gemRow.most)

                            LagoonPlayJewel {
                                required property string modelData
                                family: modelData
                                size: gemRow.gem
                            }
                        }
                        LagoonLabel {
                            visible: entry.gems.length > gemRow.most
                            size: LagoonTheme.minTextSize
                            lineRatio: 1.3
                            text: "+" + (entry.gems.length - gemRow.most)
                            decorative: true
                        }
                    }
                    LagoonLabel {
                        width: parent.width
                        size: LagoonTheme.textSize("caption", false)
                        font.family: LagoonTheme.textFont
                        font.weight: Font.Bold
                        text: LagoonPlayWording.boardCaption(entry.modelData.rows, entry.modelData.words)
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        decorative: true
                    }
                }
            }
        }

        Column {
            x: holder.pad
            y: holder.pad + sheetHead.height + LagoonTheme.space4
            width: holder.inner
            spacing: LagoonTheme.space4
            visible: root.empty

            Pip {
                anchors.horizontalCenter: parent.horizontalCenter
                size: 120
                pose: "idle"
                alive: false
            }
            LagoonLabel {
                width: parent.width
                role: "heading"
                compact: root.compact
                text: LagoonPlayWording.noBoards
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
            }
        }
    }
}
