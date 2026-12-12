// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// The bar over a screen of the game, with no fill of its own (DESIGN.md, section 7): the way back
// on the leading edge, the level, and on the trailing edge Finish (a child's, 64 high) and the way
// to the grown-ups' area (48).
Item {
    id: root

    property bool compact: false
    // "starter", "explorer" or "open"; "" shows no chip.
    property string level: ""
    // The size of the board the level is for.
    property int boardSize: 3
    // The round button is a close rather than a way back.
    property bool closes: false
    property bool showFinish: false
    property bool showGrownUps: true
    // The earlier boards, by their picture alone.
    property bool showBoards: false
    property bool showLevel: true
    // What the buttons take at each end, with a gap: what is between them is free.
    readonly property real leadingRoom: root.edge + backButton.width + (root.compact ? LagoonTheme.space2 : 14)
    readonly property real trailingRoom: root.edge + trailing.width + (root.compact ? LagoonTheme.space2 : 14)

    readonly property real edge: root.compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge

    signal backRequested
    signal finishRequested
    signal grownUpsRequested
    signal boardsRequested

    implicitHeight: root.compact ? 68 : 80

    LayoutMirroring.enabled: LagoonTheme.rightToLeft
    LayoutMirroring.childrenInherit: true

    LagoonButton {
        id: backButton
        objectName: "backButton"
        anchors.left: parent.left
        anchors.leftMargin: root.edge
        anchors.verticalCenter: parent.verticalCenter
        iconName: root.closes ? "close" : "back"
        accessibleName: root.closes ? LagoonPlayWording.close : LagoonPlayWording.back
        compact: root.compact
        onClicked: root.backRequested()
    }

    LagoonLevelChip {
        nameShown: fullWidth <= root.width - 2 * root.edge - backButton.width - trailing.width
                                - 2 * (root.compact ? LagoonTheme.space2 : 14)
        anchors.left: backButton.right
        anchors.leftMargin: root.compact ? LagoonTheme.space2 : 14
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showLevel && root.level !== ""
        level: root.level
        boardSize: root.boardSize
        compact: root.compact
    }

    Row {
        id: trailing
        anchors.right: parent.right
        anchors.rightMargin: root.edge
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.compact ? LagoonTheme.space2 : 14

        LagoonButton {
            objectName: "finishButton"
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showFinish
            kind: "quiet"
            compact: root.compact
            text: LagoonPlayWording.finish
            onClicked: root.finishRequested()
        }
        LagoonPlayButton {
            objectName: "boardsButton"
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showBoards
            kind: "quiet"
            compact: root.compact
            glyph: "boards"
            width: 64
            accessibleName: LagoonPlayWording.earlierBoards
            onClicked: root.boardsRequested()
        }
        LagoonButton {
            objectName: "grownUpsButton"
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showGrownUps
            kind: "quiet"
            target: "grownUp"
            compact: root.compact
            iconName: "person"
            text: root.compact ? "" : LagoonPlayWording.grownUps
            // A phone has room for the picture alone; its name is still said.
            width: root.compact ? 64 : implicitWidth
            accessibleName: LagoonPlayWording.grownUps
            onClicked: root.grownUpsRequested()
        }
    }
}
