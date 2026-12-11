// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// A page of the parent area that scrolls: one column, centred and no wider than it reads well, and a
// thumb at the trailing side while there is more than the window shows.
Item {
    id: root

    default property alias content: column.data
    property real maximumWidth: 680
    readonly property bool compact: LagoonTheme.isCompact(width)
    readonly property real edge: compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property alias view: flickable
    property real spacing: compact ? 14 : 20

    function toEnd() {
        flickable.contentY = Math.max(0, flickable.contentHeight - flickable.height);
    }

    Flickable {
        id: flickable
        objectName: "parentPage"
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight + LagoonTheme.space2 + LagoonTheme.space6
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ColumnLayout {
            id: column
            x: (flickable.width - width) / 2
            y: LagoonTheme.space2
            width: Math.min(flickable.width - 2 * root.edge, root.maximumWidth)
            spacing: root.spacing
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 6
        y: flickable.visibleArea.yPosition * root.height
        width: 6
        height: flickable.visibleArea.heightRatio * root.height
        radius: 3
        color: LagoonTheme.groundInk
        opacity: 0.55
        visible: flickable.contentHeight > flickable.height + 1
    }
}
