// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import SnapAndSpell
import SnapAndSpell.Lagoon

// A way on from Home that a child may take: My jewels (a few jewels as its picture) or Earlier boards (an
// icon in a disc), its name and an arrow. In the column beside the Play card (`stacked`) the picture sits
// above the name.
HomeCard {
    id: root

    property string title
    // Jewel families to show as the picture; if none, `iconName` in a disc.
    property var families: []
    property string iconName: ""
    property bool stacked: false
    property bool low: false

    readonly property bool tall: stacked && !low
    readonly property real gemSize: compact || low ? 26 : 36
    readonly property real discSize: compact || low ? 44 : 64

    leftPadding: compact || low ? LagoonTheme.space3 : 20
    rightPadding: leftPadding
    topPadding: compact || low ? 6 : 14
    bottomPadding: topPadding
    implicitHeight: Math.max(low ? 56 : compact ? 68 : tall ? 132 : 96,
                             grid.implicitHeight + topPadding + bottomPadding)

    Accessible.name: root.title

    contentItem: Item {
        GridLayout {
            id: grid
            width: parent.width
            y: (parent.height - height) / 2 + root.sink
            columns: root.tall ? 2 : 3
            columnSpacing: root.compact || root.low ? 10 : LagoonTheme.space4
            rowSpacing: 10
            // Positioned by the layout, so mirrored by it too.
            LayoutMirroring.enabled: LagoonTheme.rightToLeft
            LayoutMirroring.childrenInherit: true

            Item {
                Layout.columnSpan: root.tall ? 2 : 1
                Layout.preferredWidth: root.families.length > 0 ? gems.implicitWidth : root.discSize
                Layout.preferredHeight: root.families.length > 0 ? root.gemSize : root.discSize
                Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter

                Row {
                    id: gems
                    spacing: 2
                    visible: root.families.length > 0

                    Repeater {
                        model: root.families

                        LagoonJewel {
                            required property var modelData
                            family: modelData
                            size: root.gemSize
                        }
                    }
                }
                Rectangle {
                    visible: root.families.length === 0
                    anchors.fill: parent
                    radius: width / 2
                    color: LagoonTheme.paper
                    border.width: LagoonTheme.edgeControl
                    border.color: LagoonTheme.edge

                    HomeIcon {
                        anchors.centerIn: parent
                        name: root.iconName
                        size: root.compact || root.low ? 24 : 32
                    }
                }
            }

            LagoonLabel {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                role: "heading"
                compact: root.compact || root.low
                text: root.title
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignLeft
                decorative: true
            }

            // Pointing the way the language reads.
            LagoonIcon {
                Layout.alignment: Qt.AlignVCenter
                name: "forward"
            }
        }
    }
}
