// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import SnapAndSpell
import SnapAndSpell.Lagoon

// One goal word on the playing screen and the summary (DESIGN.md, sections 3 and 7). It looks as the
// kit's GoalSlot does, and adds what the game needs of it: a plain jewel for a word in no family, a
// gentle wiggle when the child traces the word again, a ring while the help is about it, and a press
// that asks for its clue.
//
// `shown` is whether the word is drawn as found. It is set when the jewel lands (receive()), not
// bound to the game, which counts the word as soon as it is handed in.
Item {
    id: root

    property string word: ""
    property int letters: 3
    property string family: ""
    property bool shown: false
    // Whether the game counts it found, for sync().
    property bool found: false
    property bool fresh: false
    property bool compact: false
    property bool hinted: false
    // The tick after a found word. An Open board's list has none.
    property bool ticked: true
    // Whether a press asks for this word's clue.
    property bool askable: false

    signal asked

    readonly property string slotState: !root.shown ? "empty" : root.fresh ? "fresh" : "filled"
    readonly property Item jewelItem: jewelHolder
    readonly property bool wiggling: wiggle.running || nudged.running

    readonly property real corner: root.compact ? LagoonTheme.radiusS : LagoonTheme.radiusM
    readonly property real sidePadding: root.compact ? 9 : 14
    readonly property real gap: root.compact ? 7 : 10
    readonly property real jewelSize: root.compact ? 26 : 36
    // The dots give up width before they leave a narrow slot.
    readonly property real dotRoom: Math.max(0, root.width - 2 * root.sidePadding - root.jewelSize - root.gap)
    readonly property real dotSpacing: root.compact ? 5 : 8
    readonly property real dotSize: Math.max(6, Math.min(root.compact ? 12 : 17,
        (root.dotRoom - (root.letters - 1) * root.dotSpacing) / Math.max(1, root.letters)))
    readonly property real freshScale: 1.03

    // How far the found look has come in. Less than 1 only during the reduced cross-fade.
    property real reveal: 1
    readonly property real filledness: root.shown ? root.reveal : 0
    property real restScale: root.slotState === "fresh" && !LagoonTheme.reducedMotion ? root.freshScale : 1
    property real popExtra: 0
    property real shift: 0

    // The jewel has arrived.
    function receive() {
        pop.stop();
        crossFade.stop();
        root.popExtra = 0;
        if (LagoonTheme.reducedMotion) {
            freshTimer.stop();
            root.reveal = 0;
            root.fresh = false;
            root.shown = true;
            crossFade.start();
            return;
        }
        root.reveal = 1;
        root.shown = true;
        root.fresh = true;
        pop.start();
        freshTimer.restart();
    }

    // Drawn as the game has it, with nothing arriving.
    function sync() {
        root.fresh = false;
        root.reveal = 1;
        root.shown = root.found;
    }

    // "You have that one": side to side, or with reduced motion a ring for a moment.
    function nudge() {
        wiggle.stop();
        root.shift = 0;
        if (LagoonTheme.reducedMotion)
            nudged.restart();
        else
            wiggle.start();
    }

    implicitWidth: 160
    implicitHeight: Math.max(root.compact ? LagoonTheme.slotHeightCompact : LagoonTheme.slotHeight,
                             wordLabel.lineHeight + (root.compact ? 6 : 12))
    scale: root.restScale + root.popExtra
    z: root.fresh || root.wiggling ? 1 : 0
    transform: Translate { x: root.shift }

    LayoutMirroring.enabled: LagoonTheme.rightToLeft
    LayoutMirroring.childrenInherit: true

    function press() {
        if (root.askable && !root.shown)
            root.asked();
    }

    Behavior on restScale {
        enabled: !LagoonTheme.reducedMotion
        NumberAnimation { duration: LagoonTheme.found.fade; easing.type: LagoonTheme.curve.out.type }
    }

    SequentialAnimation {
        id: pop
        NumberAnimation {
            target: root; property: "popExtra"; to: LagoonTheme.flight.slotScale - root.freshScale
            duration: LagoonTheme.flight.slotPop * 0.4; easing.type: LagoonTheme.curve.out.type
        }
        NumberAnimation {
            target: root; property: "popExtra"; to: 0
            duration: LagoonTheme.flight.slotPop * 0.6
            easing.type: LagoonTheme.curve.settle.type; easing.overshoot: LagoonTheme.curve.settle.overshoot
        }
    }
    SequentialAnimation {
        id: wiggle
        NumberAnimation { target: root; property: "shift"; to: -6; duration: 70; easing.type: LagoonTheme.curve.sway.type }
        NumberAnimation { target: root; property: "shift"; to: 5; duration: 90; easing.type: LagoonTheme.curve.sway.type }
        NumberAnimation { target: root; property: "shift"; to: -3; duration: 80; easing.type: LagoonTheme.curve.sway.type }
        NumberAnimation { target: root; property: "shift"; to: 0; duration: 80; easing.type: LagoonTheme.curve.sway.type }
    }
    Timer {
        id: nudged
        interval: LagoonTheme.reduced.markHold
    }
    NumberAnimation {
        id: crossFade
        target: root; property: "reveal"; from: 0; to: 1
        duration: LagoonTheme.reduced.fade
    }
    Timer {
        id: freshTimer
        interval: LagoonTheme.flight.freshHold
        onTriggered: root.fresh = false
    }

    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: LagoonTheme.paper
    }
    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: LagoonTheme.success
        opacity: root.slotState === "fresh" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            enabled: !LagoonTheme.reducedMotion
            NumberAnimation { duration: LagoonTheme.found.fade }
        }
    }
    // The solid edge of a found word.
    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: "transparent"
        border.width: LagoonTheme.edgeControl
        border.color: LagoonTheme.successShade
        opacity: root.filledness
        visible: opacity > 0
    }
    // The dashed edge of a word still to find. A Rectangle cannot dash.
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        opacity: 1 - root.filledness
        visible: opacity > 0

        ShapePath {
            strokeColor: LagoonTheme.edge
            strokeWidth: LagoonTheme.edgeControl
            strokeStyle: ShapePath.DashLine
            dashPattern: [LagoonTheme.dashOn, LagoonTheme.dashOff]
            fillColor: "transparent"

            PathRectangle {
                x: LagoonTheme.edgeControl / 2
                y: LagoonTheme.edgeControl / 2
                width: Math.max(0, root.width - LagoonTheme.edgeControl)
                height: Math.max(0, root.height - LagoonTheme.edgeControl)
                radius: Math.max(0, root.corner - LagoonTheme.edgeControl / 2)
            }
        }
    }
    // The help is about this word; also the still form of the wiggle.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -LagoonTheme.edgeControl
        radius: root.corner + LagoonTheme.edgeControl
        color: "transparent"
        border.width: LagoonTheme.edgeSelected
        border.color: root.hinted ? LagoonTheme.primary : LagoonTheme.selected
        visible: (root.hinted && !root.shown) || nudged.running
    }
    // Focus, after a key press.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -(LagoonTheme.focusWidth + LagoonTheme.focusGap)
        radius: root.corner + LagoonTheme.focusWidth + LagoonTheme.focusGap
        color: "transparent"
        border.width: LagoonTheme.focusWidth
        border.color: LagoonTheme.focus
        visible: hit.activeFocus
    }

    Item {
        id: jewelHolder
        anchors.left: parent.left
        anchors.leftMargin: root.sidePadding
        anchors.verticalCenter: parent.verticalCenter
        width: root.jewelSize
        height: root.jewelSize

        LagoonPlayJewel {
            anchors.centerIn: parent
            family: root.family
            size: root.jewelSize
            empty: true
            opacity: 1 - root.filledness
            visible: opacity > 0
        }
        LagoonPlayJewel {
            anchors.centerIn: parent
            family: root.family
            size: root.jewelSize
            opacity: root.filledness
            visible: opacity > 0
        }
    }

    // One dot a letter.
    Row {
        anchors.left: jewelHolder.right
        anchors.leftMargin: root.gap
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.dotSpacing
        opacity: 1 - root.filledness
        visible: opacity > 0

        Repeater {
            model: Math.max(0, root.letters)

            Rectangle {
                width: root.dotSize
                height: root.dotSize
                radius: root.dotSize / 2
                color: LagoonTheme.alpha(LagoonTheme.edge, 0.3)
                border.width: LagoonTheme.edgeControl
                border.color: LagoonTheme.edge
            }
        }
    }

    LagoonLabel {
        id: wordLabel
        anchors.left: jewelHolder.right
        anchors.leftMargin: root.gap
        anchors.right: root.ticked ? check.left : parent.right
        anchors.rightMargin: !root.ticked ? root.sidePadding : root.compact ? 4 : root.gap
        anchors.verticalCenter: parent.verticalCenter
        role: "word"
        compact: root.compact
        text: root.word
        color: root.slotState === "fresh" ? LagoonTheme.successInk : LagoonTheme.text
        // Mirrored with the row; the letters themselves still run left to right.
        horizontalAlignment: Text.AlignLeft
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: LagoonTheme.minTextSize
        decorative: true
        opacity: root.filledness
        visible: opacity > 0
    }

    LagoonIcon {
        id: check
        anchors.right: parent.right
        anchors.rightMargin: root.sidePadding
        anchors.verticalCenter: parent.verticalCenter
        name: "check"
        size: root.compact ? 16 : 20
        color: root.slotState === "fresh" ? LagoonTheme.successInk : LagoonTheme.text
        opacity: root.filledness
        visible: root.ticked && opacity > 0
    }

    // What a finger and the Tab key reach. A slot on a phone is drawn lower than a finger needs (38),
    // so this is the target size tall and reaches into the gaps above and below; it is the item that
    // takes the focus, is named for a screen reader and is held to the 48 dp floor (SizeMatrix.js).
    // Askable for as long as the word is not found, and the focus is kept once it is: Qt refuses to
    // take it from an item that has it.
    Item {
        id: hit

        anchors.centerIn: parent
        width: root.width
        height: Math.max(root.height, LagoonTheme.targetMin)
        activeFocusOnTab: root.askable

        Accessible.role: root.askable && !root.shown ? Accessible.Button : Accessible.StaticText
        Accessible.name: LagoonPlayWording.slotName(root.family, root.letters, root.shown, root.word)
        Accessible.onPressAction: root.press()

        Keys.onReturnPressed: root.press()
        Keys.onSpacePressed: root.press()

        MouseArea {
            objectName: "slotAsk"
            anchors.fill: parent
            enabled: root.askable && !root.shown
            onClicked: {
                LagoonTheme.cue("tap");
                root.asked();
            }
        }
    }
}
