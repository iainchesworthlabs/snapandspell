// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T
import SnapAndSpell.Lagoon

// The board size: a row of 48 options (DESIGN.md, section 7, "Choice"). The chosen one is filled,
// outlined and has a check mark, so it is told without colour. Options that do not fit one row wrap
// onto another.
Item {
    id: root

    // [{value: int, label: string}]
    property var options: []
    property int current: 0

    signal chosen(int value)

    readonly property real gap: LagoonTheme.space2
    readonly property real leastWidth: Math.max(LagoonTheme.targetMin,
                                                LagoonTheme.textSize("buttonS", false) * 3.2)
    readonly property int perRow: {
        const count = Math.max(1, root.options.length);
        const fit = Math.max(1, Math.floor((root.width + root.gap) / (root.leastWidth + root.gap)));
        return fit >= count ? count : Math.min(fit, Math.ceil(count / 2));
    }

    implicitHeight: flow.implicitHeight + 4
    implicitWidth: options.length * (leastWidth + gap)

    Accessible.role: Accessible.Grouping
    Accessible.name: ScanWording.boardSize

    Flow {
        id: flow
        width: parent.width
        spacing: root.gap

        Repeater {
            model: root.options

            T.AbstractButton {
                id: option
                required property var modelData
                readonly property bool on: option.modelData.value === root.current
                readonly property string accessibleName: ScanWording.sizeChoice(option.modelData.value)

                width: Math.floor((flow.width - (root.perRow - 1) * root.gap) / root.perRow)
                height: Math.max(LagoonTheme.targetMin, words.implicitHeight + 16)
                focusPolicy: Qt.StrongFocus
                activeFocusOnTab: true

                Accessible.role: Accessible.RadioButton
                Accessible.name: option.accessibleName
                Accessible.checked: option.on
                Accessible.onPressAction: option.clicked()

                Keys.onReturnPressed: option.clicked()
                Keys.onEnterPressed: option.clicked()
                onClicked: {
                    LagoonTheme.cue("tap");
                    root.chosen(option.modelData.value);
                }

                background: Item {
                    Rectangle {
                        y: 3
                        width: parent.width
                        height: parent.height
                        radius: LagoonTheme.radiusM
                        color: LagoonTheme.edge
                        visible: !option.on
                    }
                    Rectangle {
                        y: option.down ? 2 : 0
                        width: parent.width
                        height: parent.height
                        radius: LagoonTheme.radiusM
                        color: option.on ? LagoonTheme.selected : LagoonTheme.paper
                        border.width: option.on ? LagoonTheme.edgeSelected : LagoonTheme.edgeControl
                        border.color: option.on ? LagoonTheme.text : LagoonTheme.edge
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -(LagoonTheme.focusWidth + LagoonTheme.focusGap)
                        radius: LagoonTheme.radiusM + LagoonTheme.focusWidth + LagoonTheme.focusGap
                        color: "transparent"
                        border.width: LagoonTheme.focusWidth
                        border.color: LagoonTheme.focus
                        visible: option.visualFocus
                    }
                }
                contentItem: Item {
                    Row {
                        anchors.centerIn: parent
                        spacing: LagoonTheme.space1
                        LayoutMirroring.enabled: LagoonTheme.rightToLeft

                        LagoonIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: option.on
                            name: "check"
                            size: 16
                            color: LagoonTheme.selectedInk
                        }
                        LagoonLabel {
                            id: words
                            anchors.verticalCenter: parent.verticalCenter
                            decorative: true
                            role: "buttonS"
                            size: Math.max(LagoonTheme.minTextSize,
                                           Math.min(LagoonTheme.textSize("buttonS", false),
                                                    (option.width - (option.on ? 28 : 8)) / 3))
                            text: option.modelData.label
                            color: option.on ? LagoonTheme.selectedInk : LagoonTheme.text
                        }
                    }
                }
            }
        }
    }
}
