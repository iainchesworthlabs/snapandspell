// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import SnapAndSpell
import SnapAndSpell.Lagoon

// The child's way in, the largest thing on Home: Pip and the treasure box, the level, the board size and
// the one primary button (docs/design/lagoon/DESIGN.md, sections 7 and 10).
LagoonPanel {
    id: root

    // A short window: a phone on its side.
    property bool low: false
    property real pipWanted: 190
    property bool greeting: true
    // The goal-word model, or null: then there is no level and no size to show.
    property var goal: null
    property bool showSizeChoice: true

    readonly property bool hasGoal: goal !== null && goal !== undefined
    // A board still on the table keeps its size.
    readonly property bool sizeCanChange: hasGoal && (goal.state === undefined || goal.state === "box"
                                                      || goal.state === "resting")
    readonly property bool sizesShown: showSizeChoice && hasGoal
    readonly property real minimumHeight: column.implicitHeight + 2 * padding
    readonly property alias playButton: play
    readonly property alias scene: water

    signal playRequested

    function choose(size) {
        // The model takes a size only in the box; a finished board is put away first.
        if (root.goal.state === "resting")
            root.goal.again();
        root.goal.chooseSize(size);
    }

    padding: low ? LagoonTheme.space3 : compact ? LagoonTheme.space3 : 20

    ColumnLayout {
        id: column
        anchors.fill: parent
        spacing: root.compact || root.low ? LagoonTheme.space2 : 14

        HomeScene {
            id: water
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: minimumHeight
            Layout.minimumHeight: minimumHeight
            compact: root.compact
            low: root.low
            pipWanted: root.pipWanted
            greeting: root.greeting
        }

        // The title, with the level beside it, or under it where the two do not fit on a line.
        Flow {
            id: heading
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            visible: !root.low
            spacing: LagoonTheme.space3

            readonly property bool oneLine: !chip.visible
                                            || title.implicitWidth + spacing + chip.implicitWidth <= width

            LagoonLabel {
                id: title
                role: "title"
                compact: root.compact
                text: LagoonHomeWording.playTitle
                width: heading.oneLine && chip.visible ? heading.width - heading.spacing - chip.implicitWidth
                                                       : heading.width
                wrapMode: Text.Wrap
            }
            HomeLevelChip {
                id: chip
                objectName: "homeLevel"
                visible: root.hasGoal && !root.low
                level: root.hasGoal ? root.goal.level : "starter"
                compact: root.compact
            }
        }

        // Left out where the room is needed: on a phone, and at a large text size.
        LagoonLabel {
            Layout.fillWidth: true
            Layout.topMargin: -LagoonTheme.space2
            visible: !root.compact && !root.low && LagoonTheme.textScale <= 1
            role: "body"
            text: LagoonHomeWording.playSubtitle
            color: LagoonTheme.textSoft
            wrapMode: Text.Wrap
        }

        RowLayout {
            id: sizes
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            // Room for the check mark on the corner.
            Layout.topMargin: 4
            Layout.bottomMargin: 2
            visible: root.sizesShown
            spacing: LagoonTheme.targetGap
            uniformCellSizes: true

            Accessible.role: Accessible.Grouping
            Accessible.name: LagoonHomeWording.boardSize

            Repeater {
                model: root.sizesShown ? root.goal.sizes : []

                HomeSizeOption {
                    required property var modelData

                    objectName: "homeSize" + modelData
                    Layout.fillWidth: true
                    Layout.minimumWidth: LagoonTheme.targetMin
                    size: modelData
                    chosen: root.hasGoal && root.goal.boardSize === modelData
                    enabled: root.sizeCanChange
                    compact: root.compact
                    onClicked: root.choose(modelData)
                }
            }
        }

        LagoonButton {
            id: play
            objectName: "homePlay"
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            // The lip hangs under the button.
            Layout.bottomMargin: 4
            kind: "primary"
            target: "main"
            compact: root.compact || root.low
            onLight: true
            iconName: "play"
            text: LagoonHomeWording.play
            accessibleName: LagoonHomeWording.playTitle
            onClicked: root.playRequested()
        }
    }
}
