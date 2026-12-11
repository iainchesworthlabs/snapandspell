// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// The top bar (DESIGN.md, section 7): no fill, a round Back on the leading edge, a title, and what
// the screen puts on the trailing edge. 80 high, 68 on a phone.
Item {
    id: root

    property string title: ""
    property bool compact: false
    property real edge: compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    // What stands on the trailing edge: one item, which sizes itself.
    default property alias trailing: holder.data
    readonly property Item backButton: back

    signal backRequested

    implicitHeight: Math.max(compact ? 68 : 80, heading.visible ? heading.implicitHeight + 8 : 0,
                             holder.childrenRect.height + 4)

    ScanLagoonButton {
        id: back
        anchors.left: parent.left
        anchors.leftMargin: root.edge
        anchors.verticalCenter: parent.verticalCenter
        kind: "secondary"
        target: "child"
        compact: root.compact
        glyph: "back"
        accessibleName: ScanWording.back
        onClicked: root.backRequested()
    }

    LagoonLabel {
        id: heading
        anchors.left: back.right
        anchors.leftMargin: root.compact ? LagoonTheme.space2 : LagoonTheme.space4
        anchors.right: holder.left
        anchors.rightMargin: LagoonTheme.space2
        anchors.verticalCenter: parent.verticalCenter
        visible: root.title !== ""
        role: "title"
        compact: root.compact
        text: root.title
        color: LagoonTheme.groundInk
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: LagoonTheme.minTextSize
    }

    Item {
        id: holder
        anchors.right: parent.right
        anchors.rightMargin: root.edge
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
}
