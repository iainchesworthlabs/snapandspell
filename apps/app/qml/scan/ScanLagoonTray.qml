// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// The tray of a real board. It is the kit's LagoonTray with two differences a real board needs: it
// need not be square (a reading or a turned board may not be), and from six tiles across its gaps
// and padding are tighter, so that a tile of a 6 x 6 board on a phone is still 48 to touch.
//
// It is as large as fits `maxWidth` x `maxHeight`; the tiles are its children and place themselves
// with cellX() and cellY(). The board never mirrors.
Item {
    id: root

    property int rows: 4
    property int columns: 4
    property real maxWidth: 560
    property real maxHeight: 560
    property var path: []
    default property alias tiles: holder.data

    readonly property int across: Math.max(1, root.columns)
    readonly property int down: Math.max(1, root.rows)
    readonly property bool dense: Math.max(across, down) >= 6
    readonly property real paddingShare: dense ? 0.025 : LagoonTheme.trayPaddingShare
    readonly property real gapShare: dense ? 0.02 : LagoonTheme.tileGapShare
    // A tile as a share of the tray's width, and the tray's height in widths.
    readonly property real tileShare: (1 - 2 * paddingShare - (across - 1) * gapShare) / across
    readonly property real tall: 2 * paddingShare + down * tileShare + (down - 1) * gapShare

    width: Math.max(1, Math.floor(Math.min(maxWidth, maxHeight / Math.max(tall, 0.01))))
    height: width * tall

    readonly property real padding: width * paddingShare
    readonly property real gap: width * gapShare
    readonly property real tileSide: width * tileShare

    function cellX(index) {
        return padding + (index % across) * (tileSide + gap);
    }
    function cellY(index) {
        return padding + Math.floor(index / across) * (tileSide + gap);
    }
    function cellCentre(index) {
        return Qt.point(cellX(index) + tileSide / 2, cellY(index) + tileSide / 2);
    }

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
        objectName: "trayBackground"
        anchors.fill: parent
        radius: Math.min(root.width, root.height) * LagoonTheme.trayRadiusShare
        color: LagoonTheme.trayFill
    }
    TraceRibbon {
        anchors.fill: parent
        tileSide: root.tileSide
        points: root.path.map(index => root.cellCentre(index))
    }
    Item {
        id: holder
        anchors.fill: parent
    }
}
