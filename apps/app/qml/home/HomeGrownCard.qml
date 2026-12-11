// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import SnapAndSpell
import SnapAndSpell.Lagoon

// The grown-ups' way to play, with a real board: dashed on the water and tagged with a lock, so a child
// can tell it is not for them (docs/design/lagoon/screens/home--tp.html). It leads to the parent gate; the
// scanner is behind it. The whole card is the button; "Continue" on it is only its picture.
HomeCard {
    id: root

    // In the column beside the Play card.
    property bool stacked: false
    property bool low: false
    property bool snug: false

    readonly property bool column: stacked && !low
    readonly property bool small: compact || low
    readonly property bool hintShown: !small && !snug && LagoonTheme.textScale <= 1
    readonly property bool arrowShown: small

    onWater: true
    leftPadding: small ? LagoonTheme.space3 : 18
    rightPadding: leftPadding
    topPadding: low ? 6 : small ? 10 : 18
    bottomPadding: topPadding
    implicitHeight: grid.implicitHeight + topPadding + bottomPadding

    Accessible.name: LagoonHomeWording.realBoard
    Accessible.description: LagoonHomeWording.forGrownUps

    // "For grown-ups", with a lock.
    component LockTag: Rectangle {
        implicitWidth: tag.implicitWidth + 20
        implicitHeight: tag.implicitHeight + 6
        radius: height / 2
        color: LagoonTheme.paper

        Row {
            id: tag
            anchors.centerIn: parent
            spacing: 6

            HomeIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "lock"
                size: 15
            }
            LagoonLabel {
                anchors.verticalCenter: parent.verticalCenter
                role: "label"
                text: LagoonHomeWording.forGrownUps
                decorative: true
            }
        }
    }

    contentItem: Item {
        GridLayout {
            id: grid
            width: parent.width
            y: (parent.height - height) / 2 + root.sink
            // In the column the camera and the tag share a line, and the rest runs under them.
            columns: root.column ? 2 : 3
            columnSpacing: root.small ? 10 : LagoonTheme.space4
            rowSpacing: 10
            LayoutMirroring.enabled: LagoonTheme.rightToLeft
            LayoutMirroring.childrenInherit: true

            Rectangle {
                Layout.preferredWidth: root.small ? 44 : 64
                Layout.preferredHeight: Layout.preferredWidth
                Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                radius: width / 2
                color: "transparent"
                border.width: LagoonTheme.edgeControl
                border.color: LagoonTheme.quietEdge

                HomeIcon {
                    anchors.centerIn: parent
                    name: "camera"
                    size: root.small ? 22 : 32
                    color: LagoonTheme.groundInk
                }
            }

            // The cell takes the width, so that the tag stays beside the camera.
            Item {
                visible: root.column
                Layout.fillWidth: true
                Layout.preferredHeight: beside.implicitHeight

                LockTag {
                    id: beside
                    width: Math.min(implicitWidth, parent.width)
                    height: implicitHeight
                    anchors.left: parent.left
                }
            }

            ColumnLayout {
                Layout.columnSpan: root.column ? 2 : 1
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: root.low ? 2 : LagoonTheme.space1

                LockTag {
                    visible: !root.column
                    Layout.preferredWidth: Math.min(implicitWidth, parent.width)
                    Layout.alignment: Qt.AlignLeft
                }
                LagoonLabel {
                    Layout.fillWidth: true
                    role: "heading"
                    compact: root.small
                    text: LagoonHomeWording.realBoard
                    color: LagoonTheme.groundInk
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignLeft
                    decorative: true
                }
                LagoonLabel {
                    Layout.fillWidth: true
                    visible: root.hintShown
                    role: "caption"
                    text: LagoonHomeWording.realBoardHint
                    color: LagoonTheme.groundInk
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignLeft
                    decorative: true
                }
            }

            LagoonIcon {
                visible: root.arrowShown
                Layout.alignment: Qt.AlignVCenter
                name: "forward"
                color: LagoonTheme.groundInk
            }

            Rectangle {
                visible: !root.arrowShown
                Layout.columnSpan: root.column ? 2 : 1
                Layout.fillWidth: root.column
                Layout.preferredWidth: carryOn.implicitWidth + 2 * LagoonTheme.space5
                Layout.preferredHeight: Math.max(LagoonTheme.targetMin, carryOn.implicitHeight + 2 * LagoonTheme.space2)
                radius: LagoonTheme.radiusM
                color: LagoonTheme.quietFill
                border.width: LagoonTheme.edgeControl
                border.color: LagoonTheme.quietEdge

                LagoonLabel {
                    id: carryOn
                    anchors.centerIn: parent
                    role: "buttonS"
                    text: LagoonHomeWording.carryOn
                    color: LagoonTheme.groundInk
                    decorative: true
                }
            }
        }
    }
}
