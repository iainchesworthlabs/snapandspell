// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Templates as T
import SnapAndSpell.Lagoon

// A button (DESIGN.md, section 7; motion.md, "Tile press"). It sinks onto its lip under a finger and
// springs back. `kind` says what it is and `target` how big a hand it is for:
//
//   kind    "primary" (mango; one a screen), "secondary", "quiet" (on the water), "danger"
//   target  "grownUp" 48, "child" 64, "main" 96 (72 where `compact`, and then give it the full width)
//
// `onLight` says it stands on a panel, a card or a sheet rather than on the water. A press asks for the
// "tap" cue (LagoonTheme.cued).
T.AbstractButton {
    id: root

    property string kind: "secondary"
    property string target: "child"
    property bool onLight: false
    property bool compact: false
    // A LagoonIcon's name, shown before the text. With no text the button is round.
    property string iconName: ""
    property string accessibleName: ""

    readonly property real targetHeight: target === "grownUp" ? LagoonTheme.targetMin
                                       : target === "main" ? (compact ? LagoonTheme.targetPrimaryCompact
                                                                      : LagoonTheme.targetPrimary)
                                       : LagoonTheme.targetChild
    readonly property bool round: root.text === "" && root.iconName !== ""
    readonly property real radius: round ? height / 2
                                 : target === "grownUp" ? LagoonTheme.radiusM
                                 : target === "main" ? (compact ? LagoonTheme.radiusL : LagoonTheme.radiusXl)
                                 : LagoonTheme.radiusButtonChild
    readonly property string textRole: target === "grownUp" ? "buttonS" : target === "main" ? "buttonL" : "buttonM"
    readonly property bool quiet: kind === "quiet"

    readonly property color fill: {
        if (!enabled)
            return onLight ? LagoonTheme.disabledFill : LagoonTheme.groundDisabledFill;
        if (quiet)
            return onLight ? LagoonTheme.alpha(LagoonTheme.paper, down || hovered ? 1 : 0)
                           : LagoonTheme.alpha(LagoonTheme.shadow, down ? 0.46 : hovered ? 0.38 : 0.30);
        const base = kind === "primary" ? LagoonTheme.primary : LagoonTheme.paper;
        return down ? LagoonTheme.wash(base, LagoonTheme.pressWash)
                    : hovered ? LagoonTheme.wash(base, LagoonTheme.hoverWash) : base;
    }
    readonly property color ink: {
        if (!enabled)
            return onLight ? LagoonTheme.disabledInk : LagoonTheme.groundDisabledInk;
        if (kind === "primary")
            return LagoonTheme.primaryInk;
        return quiet && !onLight ? LagoonTheme.groundInk : LagoonTheme.text;
    }
    // The lip: the button's own thickness. A disabled or quiet button has none.
    readonly property real lip: !enabled || quiet ? 0 : kind === "primary" ? 6 : (kind === "danger" || onLight) ? 4 : 5
    readonly property color lipColour: kind === "primary" ? LagoonTheme.primaryShade
                                     : kind === "danger" ? LagoonTheme.alert
                                     : onLight ? LagoonTheme.edge
                                     : LagoonTheme.alpha(LagoonTheme.shadow, LagoonTheme.buttonLipOpacity)
    // How far the face has sunk, in px.
    property real sink: 0
    readonly property real iconSize: round ? Math.round(targetHeight * 0.45)
                                           : target === "main" ? 34 : target === "child" ? 26 : 20
    readonly property real gap: target === "main" ? LagoonTheme.space3 : LagoonTheme.space2
    readonly property real sidePadding: target === "main" ? LagoonTheme.space6
                                      : target === "child" ? LagoonTheme.space5 : LagoonTheme.space4
    readonly property real iconRoom: iconName === "" ? 0 : iconSize + (text === "" ? 0 : gap)

    implicitHeight: targetHeight
    implicitWidth: round ? targetHeight
                         : Math.max(targetHeight, Math.ceil(iconRoom + label.implicitWidth) + 2 * sidePadding)
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus

    Accessible.role: Accessible.Button
    Accessible.name: root.accessibleName !== "" ? root.accessibleName : root.text

    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()

    onClicked: LagoonTheme.cue("tap")

    onDownChanged: {
        sinkDown.stop();
        sinkBack.stop();
        if (LagoonTheme.reducedMotion) {
            root.sink = root.down ? LagoonTheme.pressDepth : 0;
        } else if (root.down) {
            sinkDown.start();
        } else {
            sinkBack.start();
        }
    }

    NumberAnimation {
        id: sinkDown
        target: root
        property: "sink"
        to: LagoonTheme.pressDepth
        duration: LagoonTheme.press.down
        easing.type: LagoonTheme.curve.rise.type
    }
    SpringAnimation {
        id: sinkBack
        target: root
        property: "sink"
        to: 0
        spring: LagoonTheme.spring.touch.spring
        damping: LagoonTheme.spring.touch.damping
        mass: LagoonTheme.spring.touch.mass
        epsilon: LagoonTheme.spring.touch.epsilon
    }

    background: Item {
        SoftShadow {
            anchors.fill: parent
            radius: root.radius
            dropY: root.kind === "primary" ? 8 - root.sink : 6 - root.sink
            blur: root.kind === "primary" ? 14 : 10
            strength: root.lip === 0 ? 0 : root.kind === "primary" ? 0.30 : 0.20
        }
        Rectangle {
            y: root.lip
            width: parent.width
            height: parent.height
            radius: root.radius
            color: root.lipColour
            visible: root.lip > 0
        }
        Rectangle {
            id: face
            y: root.sink
            width: parent.width
            height: parent.height
            radius: root.radius
            color: root.fill
            border.width: !root.enabled ? 0
                        : root.kind === "danger" ? LagoonTheme.edgeDanger
                        : root.quiet || (root.onLight && root.kind === "secondary") ? LagoonTheme.edgeControl : 0
            border.color: root.kind === "danger" ? LagoonTheme.alert
                        : root.quiet && !root.onLight ? LagoonTheme.quietEdge : LagoonTheme.edge
        }
        OutlineRing {
            y: root.sink
            width: parent.width
            height: parent.height
            visible: !root.enabled && root.onLight
            radius: root.radius
            color: LagoonTheme.disabledInk
            dashed: true
        }
        // Focus, after a key press: a ring outside the button.
        Rectangle {
            readonly property real out: LagoonTheme.focusWidth + LagoonTheme.focusGap
            x: -out
            y: root.sink - out
            width: parent.width + 2 * out
            height: parent.height + 2 * out
            radius: root.radius + out
            color: "transparent"
            border.width: LagoonTheme.focusWidth
            border.color: root.onLight ? LagoonTheme.focus : LagoonTheme.focusOnGround
            visible: root.visualFocus
        }
    }

    contentItem: Item {
        Row {
            id: row
            anchors.centerIn: parent
            anchors.verticalCenterOffset: root.sink
            spacing: root.gap
            // Mirrored this way and not with layoutDirection, which a mirrored parent would turn back.
            LayoutMirroring.enabled: LagoonTheme.rightToLeft

            LagoonIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.iconName !== ""
                name: root.iconName
                size: root.iconSize
                color: root.enabled && root.kind === "danger" ? LagoonTheme.alert : root.ink
            }
            LagoonLabel {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                visible: root.text !== ""
                role: root.textRole
                compact: root.compact
                text: root.text
                color: root.ink
                decorative: true
                // A label too wide for the button it was given wraps rather than spills.
                readonly property real room: root.width - 2 * LagoonTheme.space2 - root.iconRoom
                width: room > 0 ? Math.min(implicitWidth, Math.ceil(room)) : implicitWidth
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
