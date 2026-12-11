// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Templates as T
import SnapAndSpell
import SnapAndSpell.Lagoon

// One option of the board size choice (docs/design/lagoon/DESIGN.md, section 7, "Choice"): 64 high; the
// chosen one has the selected fill, a heavy outline and a check mark, so colour never says it alone. A
// disabled one is flat with a dashed outline.
T.AbstractButton {
    id: root

    required property int size
    property bool chosen: false
    property bool compact: false

    readonly property color ink: !enabled ? LagoonTheme.disabledInk
                               : chosen ? LagoonTheme.selectedInk : LagoonTheme.text
    readonly property real lip: enabled ? 4 : 0
    readonly property real sink: down && enabled ? Math.min(LagoonTheme.pressDepth, lip) : 0

    implicitWidth: Math.max(LagoonTheme.targetChild, label.implicitWidth + 2 * LagoonTheme.space2)
    implicitHeight: Math.max(LagoonTheme.targetChild, label.implicitHeight + 2 * LagoonTheme.space3)
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus

    Accessible.role: Accessible.RadioButton
    Accessible.name: LagoonHomeWording.sizeName(root.size)
    Accessible.checkable: true
    Accessible.checked: root.chosen

    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()

    onClicked: LagoonTheme.cue("tap")

    background: Item {
        Rectangle {
            y: root.lip
            width: parent.width
            height: parent.height
            radius: LagoonTheme.radiusM
            color: LagoonTheme.edge
            visible: root.lip > 0
        }
        Rectangle {
            y: root.sink
            width: parent.width
            height: parent.height
            radius: LagoonTheme.radiusM
            color: !root.enabled ? LagoonTheme.disabledFill
                 : root.chosen ? LagoonTheme.selected
                 : root.hovered ? LagoonTheme.wash(LagoonTheme.paper, LagoonTheme.hoverWash) : LagoonTheme.paper
            border.width: !root.enabled ? 0 : root.chosen ? LagoonTheme.edgeSelected : LagoonTheme.edgeControl
            border.color: root.chosen ? LagoonTheme.text : LagoonTheme.edge
        }
        OutlineRing {
            width: parent.width
            height: parent.height
            visible: !root.enabled
            radius: LagoonTheme.radiusM
            color: LagoonTheme.disabledInk
            thickness: root.chosen ? LagoonTheme.edgeSelected : LagoonTheme.edgeControl
            dashed: true
        }
        Rectangle {
            readonly property real out: LagoonTheme.focusWidth + LagoonTheme.focusGap
            x: -out
            y: root.sink - out
            width: parent.width + 2 * out
            height: parent.height + 2 * out
            radius: LagoonTheme.radiusM + out
            color: "transparent"
            border.width: LagoonTheme.focusWidth
            border.color: LagoonTheme.focus
            visible: root.visualFocus
        }
        // The check mark on the corner of the chosen one.
        Rectangle {
            objectName: "tick"
            visible: root.chosen
            x: LagoonTheme.rightToLeft ? -6 : parent.width - width + 6
            y: root.sink - 8
            width: 28
            height: 28
            radius: 14
            color: LagoonTheme.paper
            border.width: 3
            border.color: LagoonTheme.text

            LagoonIcon {
                anchors.centerIn: parent
                name: "check"
                size: 16
            }
        }
    }

    contentItem: Item {
        LagoonLabel {
            id: label
            anchors.centerIn: parent
            anchors.verticalCenterOffset: root.sink
            // Four share a phone's width: at a large text size the numbers shrink to stay inside.
            width: Math.min(implicitWidth, Math.max(1, root.width - 2 * LagoonTheme.space2))
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: LagoonTheme.minTextSize
            horizontalAlignment: Text.AlignHCenter
            role: "word"
            compact: root.compact
            text: LagoonHomeWording.sizeLabel(root.size)
            color: root.ink
            decorative: true
            // The numbers of a board read the same way in every language.
            LayoutMirroring.enabled: false
        }
    }
}
