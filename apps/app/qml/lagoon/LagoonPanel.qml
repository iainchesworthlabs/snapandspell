// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// A surface to put things on: a panel, a card or a sheet (DESIGN.md, section 7). It has a lip below it
// and a soft drop. Children go inside the padding; a LagoonButton among them sets `onLight`.
Item {
    id: root

    // "panel", "card" or "sheet".
    property string kind: "panel"
    property bool compact: false
    property real padding: compact ? LagoonTheme.space4 : LagoonTheme.space5
    default property alias content: holder.data

    readonly property color fill: kind === "card" ? LagoonTheme.paper : LagoonTheme.panel
    readonly property real radius: kind === "card" ? LagoonTheme.radiusM
                                 : kind === "sheet" ? (compact ? LagoonTheme.radiusL : LagoonTheme.radiusXl)
                                 : LagoonTheme.radiusL
    readonly property int level: kind === "card" ? 1 : kind === "sheet" ? 3 : 2
    readonly property real lip: LagoonTheme.elevations[level].lip

    implicitWidth: holder.childrenRect.width + 2 * padding
    implicitHeight: holder.childrenRect.height + 2 * padding

    SoftShadow {
        anchors.fill: parent
        radius: root.radius
        dropY: LagoonTheme.elevations[root.level].dropY
        blur: LagoonTheme.elevations[root.level].blur
        strength: LagoonTheme.elevations[root.level].opacity
    }
    Rectangle {
        y: root.lip
        width: parent.width
        height: parent.height
        radius: root.radius
        color: LagoonTheme.alpha(LagoonTheme.shadow,
                                 root.kind === "card" ? LagoonTheme.cardLipOpacity : LagoonTheme.panelLipOpacity)
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.fill
    }
    Item {
        id: holder
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
