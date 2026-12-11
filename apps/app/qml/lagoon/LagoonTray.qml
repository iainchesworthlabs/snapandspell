// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// The tray the dice stand in, with the ribbon of the word under them. It is square: give it a width.
// The tiles are its children and place themselves with cellX() and cellY():
//
//   LagoonTray {
//       id: tray
//       width: 560; columns: 3; path: [8, 7, 3]
//       Repeater {
//           model: 9
//           LetterTile { required property int index; x: tray.cellX(index); y: tray.cellY(index)
//                        width: tray.tileSide; height: tray.tileSide }
//       }
//   }
//
// The board never mirrors in a right-to-left language.
Item {
    id: root

    property int columns: 3
    // The indexes of the tiles of the word being traced, in order.
    property var path: []
    property bool pathGood: false
    default property alias tiles: holder.data

    readonly property real padding: width * LagoonTheme.trayPaddingShare
    readonly property real gap: width * LagoonTheme.tileGapShare
    readonly property real tileSide: (width - 2 * padding - (columns - 1) * gap) / columns

    function cellX(index) {
        return padding + (index % columns) * (tileSide + gap);
    }
    function cellY(index) {
        return padding + Math.floor(index / columns) * (tileSide + gap);
    }
    function cellCentre(index) {
        return Qt.point(cellX(index) + tileSide / 2, cellY(index) + tileSide / 2);
    }

    implicitWidth: 560
    implicitHeight: width

    LayoutMirroring.enabled: false
    LayoutMirroring.childrenInherit: true

    SoftShadow {
        anchors.fill: parent
        radius: background.radius
        dropY: 10
        blur: 16
        strength: 0.24
    }
    Rectangle {
        y: 7
        width: parent.width
        height: parent.height
        radius: background.radius
        color: LagoonTheme.alpha(LagoonTheme.shadow, 0.35)
    }
    Rectangle {
        id: background
        anchors.fill: parent
        radius: root.width * LagoonTheme.trayRadiusShare
        color: LagoonTheme.trayFill
    }
    TraceRibbon {
        anchors.fill: parent
        tileSide: root.tileSide
        good: root.pathGood
        points: root.path.map(index => root.cellCentre(index))
    }
    Item {
        id: holder
        anchors.fill: parent
    }
}
