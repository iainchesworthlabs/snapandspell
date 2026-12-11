// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell.Lagoon

// The scanner's three steps, Place, Check, Play (DESIGN.md, section 7): numbered badges, a step
// done is a check, the current one is mango and its name underlined. Where the three names do not
// fit (a small phone at big text) only the current step keeps its name.
Item {
    id: root

    property int step: 1
    property bool compact: false
    // The width it may take.
    property real room: 10000

    readonly property var names: [ScanWording.stepPlace, ScanWording.stepCheck, ScanWording.stepPlay]
    readonly property real badgeSide: compact ? 28 : 36
    readonly property real linkWidth: compact ? 14 : 34
    readonly property real gap: compact ? 6 : 10
    readonly property real fullWidth: {
        let total = 3 * root.badgeSide + 2 * root.linkWidth + 7 * root.gap;
        for (let i = 0; i < measures.count; ++i) {
            const item = measures.itemAt(i);
            total += item ? item.implicitWidth : 0;
        }
        return total;
    }
    readonly property bool allNamed: root.fullWidth <= root.room

    implicitWidth: row.implicitWidth
    // The underline hangs below the names.
    implicitHeight: row.implicitHeight + 6

    Accessible.role: Accessible.List
    Accessible.name: ScanWording.stepsName

    // The names' widths, measured apart from the labels shown, which may be hidden.
    Repeater {
        id: measures
        model: root.names

        LagoonLabel {
            required property string modelData
            visible: false
            decorative: true
            role: "buttonS"
            size: LagoonTheme.textSize("buttonS", false) * (root.compact ? 0.84 : 1)
            text: modelData
        }
    }

    Row {
        id: row
        spacing: root.gap

        Repeater {
            model: 3

            Row {
                id: entry
                required property int index
                readonly property int number: entry.index + 1
                readonly property string status: entry.number < root.step ? "done"
                                                 : entry.number === root.step ? "current" : "ahead"
                spacing: root.gap

                Accessible.role: Accessible.ListItem
                Accessible.name: ScanWording.stepName(entry.number, root.names[entry.index], entry.status)

                Rectangle {
                    visible: entry.index > 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.linkWidth
                    height: 4
                    radius: 2
                    color: LagoonTheme.alpha(LagoonTheme.groundInk, 0.55)
                }
                Rectangle {
                    objectName: "stepBadge"
                    readonly property string status: entry.status
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.badgeSide
                    height: width
                    radius: width / 2
                    color: entry.status === "current" ? LagoonTheme.primary
                           : entry.status === "done" ? LagoonTheme.paper : "transparent"
                    border.width: entry.status === "current" ? 3 : 2
                    border.color: entry.status === "done" ? LagoonTheme.paper : LagoonTheme.groundInk

                    LagoonIcon {
                        anchors.centerIn: parent
                        visible: entry.status === "done"
                        name: "check"
                        size: root.badgeSide * 0.6
                        color: LagoonTheme.text
                    }
                    LagoonLabel {
                        anchors.centerIn: parent
                        visible: entry.status !== "done"
                        decorative: true
                        role: "word"
                        size: root.badgeSide * 0.48
                        lineRatio: 1.2
                        text: entry.number
                        color: entry.status === "current" ? LagoonTheme.primaryInk : LagoonTheme.groundInk
                    }
                }
                LagoonLabel {
                    id: stepLabel
                    objectName: "stepLabel"
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.allNamed || entry.status === "current"
                    decorative: true
                    role: "buttonS"
                    size: LagoonTheme.textSize("buttonS", false) * (root.compact ? 0.84 : 1)
                    text: root.names[entry.index]
                    color: LagoonTheme.groundInk

                    Rectangle {
                        visible: entry.status === "current"
                        anchors.top: parent.bottom
                        anchors.topMargin: 1
                        width: parent.width
                        height: 4
                        radius: 2
                        color: LagoonTheme.groundInk
                    }
                }
            }
        }
    }
}
