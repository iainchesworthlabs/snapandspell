// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// A panel of the parent area with its rows one under another, as high as they are. `title` heads it;
// `featured` rings it in the primary colour, for the one thing to do first.
Item {
    id: root

    default property alias rows: body.data
    property string title
    property bool featured: false
    property bool compact: false
    property real padding: compact ? LagoonTheme.space4 : 22
    property real verticalPadding: compact ? 14 : 18
    property real spacing: compact ? LagoonTheme.space2 : 10

    implicitHeight: column.implicitHeight + 2 * verticalPadding

    LagoonPanel {
        id: panel
        anchors.fill: parent
        compact: root.compact
    }
    Rectangle {
        anchors.fill: parent
        radius: panel.radius
        color: "transparent"
        border.width: LagoonTheme.edgeSelected
        border.color: LagoonTheme.primary
        visible: root.featured
    }

    ColumnLayout {
        id: column
        x: root.padding
        y: root.verticalPadding
        width: root.width - 2 * root.padding
        spacing: root.spacing

        LagoonLabel {
            Layout.fillWidth: true
            visible: root.title.length > 0
            role: "heading"
            compact: root.compact
            text: root.title
            wrapMode: Text.WordWrap
        }
        ColumnLayout {
            id: body
            Layout.fillWidth: true
            spacing: root.spacing
        }
    }
}
