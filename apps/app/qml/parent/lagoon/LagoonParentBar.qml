// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell.Lagoon

// The parent area's bar: round Back, "Parent area" and, past the gate, the four pages as tabs. The tabs
// share the bar's line when there is room for them and take a line of their own when there is not.
Item {
    id: root

    property string title
    // [{id, label}]; none at the gate.
    property var tabs: []
    property string current
    // In an upright window the tabs always take a line of their own.
    property bool upright: false

    signal back
    signal tabSelected(string id)

    readonly property bool compact: LagoonTheme.isCompact(width)
    readonly property real edge: compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property real lineHeight: compact ? 76 : 88
    readonly property alias backItem: backButton
    property real tabsWidth: 0
    // The tabs share the title's line.
    readonly property bool inline: tabs.length > 0 && !upright
                                   && tabsWidth <= width - 3 * edge - backButton.width - LagoonTheme.space3
                                                   - titleLabel.implicitWidth

    implicitHeight: lineHeight + (tabs.length > 0 && !inline ? flow.height + LagoonTheme.space3 : 0)

    function measure() {
        let total = 0;
        for (let i = 0; i < repeater.count; ++i) {
            const tab = repeater.itemAt(i);
            if (tab) {
                total += tab.implicitWidth + (i > 0 ? flow.spacing : 0);
            }
        }
        root.tabsWidth = Math.ceil(total);
    }

    LagoonButton {
        id: backButton
        objectName: "parentBack"
        anchors.left: parent.left
        anchors.leftMargin: root.edge
        y: (root.lineHeight - height) / 2
        kind: "secondary"
        target: "child"
        iconName: "back"
        accessibleName: ParentWording.back
        onClicked: root.back()
    }

    LagoonLabel {
        id: titleLabel
        anchors.left: backButton.right
        anchors.leftMargin: LagoonTheme.space3
        anchors.verticalCenter: backButton.verticalCenter
        width: Math.min(implicitWidth, root.width - 2 * root.edge - backButton.width - LagoonTheme.space3)
        role: "title"
        compact: root.compact
        text: root.title
        color: LagoonTheme.groundInk
        elide: Text.ElideRight
    }

    Flow {
        id: flow
        spacing: root.compact ? LagoonTheme.space1 : LagoonTheme.space2
        width: Math.min(root.tabsWidth, root.width - 2 * root.edge)
        // Placed by hand for both directions: beside the title at the trailing side, or centred.
        x: !root.inline ? (root.width - width) / 2
           : flow.effectiveLayoutDirection === Qt.RightToLeft ? root.edge : root.width - root.edge - width
        y: root.inline ? (root.lineHeight - height) / 2 : root.lineHeight

        Accessible.role: Accessible.PageTabList
        Accessible.name: root.title

        Repeater {
            id: repeater
            model: root.tabs.length
            onItemAdded: root.measure()
            onItemRemoved: root.measure()

            LagoonParentTab {
                required property int index
                readonly property var tab: root.tabs[index] ?? ({id: "", label: ""})
                compact: root.compact
                label: tab.label
                chosen: root.current === tab.id
                onClicked: root.tabSelected(tab.id)
                onImplicitWidthChanged: root.measure()
            }
        }
    }
}
