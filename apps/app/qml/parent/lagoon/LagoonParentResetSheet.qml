// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// The second step of a reset: a sheet over a scrim that says what goes and what stays. Keep has the
// focus; Escape and Keep leave everything as it was. Nothing is cleared by anything but Clear.
// It rises as it comes (motion.md, "Sheet"); with reduced motion it only fades in.
FocusScope {
    id: root

    property string label
    property string says

    signal kept
    signal cleared

    readonly property bool compact: LagoonTheme.isCompact(width)
    // 0 as it arrives, 1 in place.
    property real arrived: 0

    focus: true
    Component.onCompleted: {
        enter.start();
        keepButton.forceActiveFocus(Qt.TabFocusReason);
    }
    onActiveFocusChanged: {
        if (activeFocus && !keepButton.activeFocus && !clearButton.activeFocus) {
            keepButton.forceActiveFocus(Qt.TabFocusReason);
        }
    }

    Keys.onEscapePressed: event => {
        root.kept();
        event.accepted = true;
    }

    NumberAnimation {
        id: enter
        target: root
        property: "arrived"
        to: 1
        duration: LagoonTheme.ms(LagoonTheme.screen.sheet, LagoonTheme.reduced.screenFade)
    }

    Rectangle {
        anchors.fill: parent
        color: LagoonTheme.scrim
        opacity: LagoonTheme.scrimOpacity * Math.min(1, root.arrived * 1.6)
    }
    // Nothing under the scrim can be pressed or scrolled.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onWheel: wheel => wheel.accepted = true
    }

    Item {
        id: sheet
        objectName: "resetSheet"
        readonly property real pad: root.compact ? 20 : 28
        readonly property real rise: LagoonTheme.reducedMotion ? 0 : 1 - root.arrived
        width: Math.min(520, root.width - 2 * (root.compact ? LagoonTheme.space4 : LagoonTheme.space5))
        height: Math.min(parts.implicitHeight + 2 * pad, root.height - 2 * LagoonTheme.space4)
        anchors.centerIn: parent
        anchors.verticalCenterOffset: LagoonTheme.screen.sheetRise * rise
        scale: 1 - (1 - LagoonTheme.screen.sheetScale) * rise
        opacity: Math.min(1, root.arrived * 1.6)

        Accessible.role: Accessible.Dialog
        Accessible.name: LagoonParentWording.question(root.label)

        LagoonPanel {
            anchors.fill: parent
            kind: "sheet"
            compact: root.compact
        }

        Flickable {
            anchors.fill: parent
            anchors.margins: sheet.pad
            contentWidth: width
            contentHeight: parts.implicitHeight
            clip: contentHeight > height
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: parts
                width: parent.width
                spacing: root.compact ? LagoonTheme.space3 : LagoonTheme.space4

                LagoonLabel {
                    Layout.fillWidth: true
                    role: "title"
                    compact: root.compact
                    text: LagoonParentWording.question(root.label)
                    wrapMode: Text.WordWrap
                }
                LagoonLabel {
                    Layout.fillWidth: true
                    text: root.says
                    wrapMode: Text.WordWrap
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.margins: LagoonTheme.focusWidth + LagoonTheme.focusGap
                    spacing: LagoonTheme.space4
                    layoutDirection: Qt.RightToLeft

                    // Laid out from the trailing side, so Clear is written first.
                    LagoonButton {
                        id: clearButton
                        objectName: "resetConfirm"
                        kind: "danger"
                        target: "child"
                        onLight: true
                        compact: root.compact
                        iconName: "trash"
                        text: ParentWording.resetConfirm
                        accessibleName: root.label
                        KeyNavigation.tab: keepButton
                        KeyNavigation.backtab: keepButton
                        onClicked: root.cleared()
                    }
                    LagoonButton {
                        id: keepButton
                        objectName: "resetKeep"
                        kind: "secondary"
                        target: "child"
                        onLight: true
                        compact: root.compact
                        text: ParentWording.resetKeep
                        KeyNavigation.tab: clearButton
                        KeyNavigation.backtab: clearButton
                        onClicked: root.kept()
                    }
                }
            }
        }
    }
}
