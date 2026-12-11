// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import SnapAndSpell.Lagoon

// A sheet (DESIGN.md, section 7; motion.md, "Screen transitions"): a panel of radius 32, 560 wide
// at most, over a 68% scrim, with a title and Close. It is the kit's panel with the behaviour of a
// modal, as the application's Sheet has it: Escape, the scrim and Close ask to close it, Tab stays
// inside, and the focus goes back where it was. The owner sets `open`.
FocusScope {
    id: root

    property bool open: false
    property string title: ""
    property string closeLabel: ScanWording.closePicker
    property real maxWidth: LagoonTheme.sheetMaxWidth
    default property alias content: body.data

    readonly property bool compact: LagoonTheme.isCompact(Math.min(width, height))
    readonly property real edge: compact ? LagoonTheme.space3 : LagoonTheme.space5
    readonly property real padding: compact ? LagoonTheme.space4 : LagoonTheme.space5
    // What the body has across.
    readonly property real bodyWidth: panel.width - 2 * padding
    readonly property Item panelItem: panel

    property Item opener: null
    property Item lastInside: null

    signal close

    visible: root.open
    z: 90

    function holds(item) {
        for (let at = item; at; at = at.parent) {
            if (at === root) {
                return true;
            }
        }
        return false;
    }

    function stops() {
        const found = [];
        const walk = item => {
            if (item.visible && item.enabled && item.activeFocusOnTab === true) {
                found.push(item);
            }
            for (let i = 0; i < item.children.length; ++i) {
                walk(item.children[i]);
            }
        };
        walk(root);
        return found;
    }

    // Focus that leaves the sheet is sent back in, at the other end from where it left.
    function keepFocusInside() {
        const at = root.Window.activeFocusItem;
        if (!root.open || !at) {
            return;
        }
        if (root.holds(at)) {
            root.lastInside = at;
            return;
        }
        const inside = root.stops();
        if (inside.length === 0) {
            root.forceActiveFocus();
            return;
        }
        const back = root.lastInside === inside[0];
        inside[back ? inside.length - 1 : 0].forceActiveFocus(back ? Qt.BacktabFocusReason : Qt.TabFocusReason);
    }

    readonly property Item windowFocus: root.Window.activeFocusItem
    onWindowFocusChanged: Qt.callLater(root.keepFocusInside)

    onOpenChanged: {
        if (root.open) {
            root.opener = root.Window.activeFocusItem;
            root.forceActiveFocus();
            scroller.contentY = 0;
            entrance.restart();
        } else {
            entrance.stop();
            if (root.opener) {
                root.opener.forceActiveFocus();
            }
            root.opener = null;
        }
    }

    Keys.onEscapePressed: event => {
        root.close();
        event.accepted = true;
    }

    ParallelAnimation {
        id: entrance
        NumberAnimation {
            target: scrim; property: "opacity"; from: 0; to: LagoonTheme.scrimOpacity
            duration: LagoonTheme.ms(LagoonTheme.screen.scrim, LagoonTheme.reduced.screenFade)
        }
        NumberAnimation {
            target: panel; property: "opacity"; from: 0; to: 1
            duration: LagoonTheme.ms(LagoonTheme.screen.scrim, LagoonTheme.reduced.screenFade)
        }
        NumberAnimation {
            target: panel; property: "rise"
            from: LagoonTheme.ms(LagoonTheme.screen.sheetRise, 0); to: 0
            duration: LagoonTheme.ms(LagoonTheme.screen.sheet, 0)
            easing.type: LagoonTheme.curve.settle.type
            easing.overshoot: LagoonTheme.curve.settle.overshoot
        }
        NumberAnimation {
            target: panel; property: "scale"
            from: LagoonTheme.reducedMotion ? 1 : LagoonTheme.screen.sheetScale; to: 1
            duration: LagoonTheme.ms(LagoonTheme.screen.sheet, 0)
            easing.type: LagoonTheme.curve.settle.type
            easing.overshoot: LagoonTheme.curve.settle.overshoot
        }
    }

    Rectangle {
        id: scrim
        anchors.fill: parent
        color: LagoonTheme.scrim
        opacity: LagoonTheme.scrimOpacity

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    LagoonPanel {
        id: panel
        objectName: "sheetPanel"
        property real rise: 0
        kind: "sheet"
        compact: root.compact
        padding: root.padding
        x: (root.width - width) / 2
        y: (root.height - height) / 2 + rise
        width: Math.min(root.maxWidth, root.width - 2 * root.edge)
        height: Math.min(root.height - 2 * root.edge, column.implicitHeight + 2 * root.padding)

        Accessible.role: Accessible.Dialog
        Accessible.name: root.title

        // Presses on the sheet are the sheet's, not the scrim's.
        MouseArea {
            anchors.fill: parent
            anchors.margins: -root.padding
        }

        ColumnLayout {
            id: column
            anchors.fill: parent
            spacing: root.compact ? LagoonTheme.space3 : LagoonTheme.space4

            RowLayout {
                Layout.fillWidth: true
                spacing: LagoonTheme.space3

                LagoonLabel {
                    Layout.fillWidth: true
                    role: "title"
                    compact: root.compact
                    text: root.title
                    wrapMode: Text.WordWrap
                }
                ScanLagoonButton {
                    Layout.alignment: Qt.AlignTop
                    target: "grownUp"
                    onLight: true
                    glyph: "close"
                    accessibleName: root.closeLabel
                    onClicked: root.close()
                }
            }

            // The body scrolls under the title when the window leaves it too little.
            Flickable {
                id: scroller
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: contentHeight
                Layout.minimumHeight: Math.min(contentHeight, LagoonTheme.targetChild)
                contentWidth: width
                contentHeight: body.implicitHeight + 2 * body.y
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                interactive: contentHeight > height + 0.5

                ColumnLayout {
                    id: body
                    // Room for a focus ring and a key's lip, which the clip would otherwise cut.
                    x: 7
                    y: 7
                    width: scroller.width - 14
                    spacing: LagoonTheme.space3
                }
            }
        }
    }
}
