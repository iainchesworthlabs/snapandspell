// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// One die of the board (DESIGN.md, section 8; motion.md). The tile does not take input: the board
// traces over it and sets its `status`, and the tile moves by itself when the status changes.
//
//   status      what it looks like without colour          what it does on arriving there
//   idle        cream, thick lip                           springs back after a press
//   pressed     smaller, thinner lip                       shrinks
//   selected    mango, lifted, its `order` in a dark disc  pops up; the disc scales in
//   found       mint, a check disc                         hops, `staggerIndex` steps late
//   startHint   a solid ring and a play mark               the ring arrives, three pulses, then still
//   secondHint  a dashed ring and a "2"                    the ring appears a moment later
//   wrong       tilted, a dashed inner ring, a cross       wiggles
//   doubtful    a dashed inner ring and a "?"              nothing (the scanner's check screen)
//   disabled    flat, a dashed outline, no lip             nothing
//
// Everything that moves is a transform of the tile's body, so the tile's own size and place never change
// and nothing around it moves. With reduced motion each state is simply there.
Item {
    id: root

    property string letter: ""
    property string status: "idle"
    // The place in the word, from 1, while selected.
    property int order: 0
    // The place in a found word, from 0: the hops follow each other. Set it before `status`.
    property int staggerIndex: 0
    property string accessibleName: ""

    signal landed()

    readonly property real side: Math.min(width, height)
    readonly property real radius: side * LagoonTheme.tileRadiusShare
    readonly property bool flat: status === "disabled"
    readonly property bool lifted: status === "selected" || status === "found"
    readonly property real lip: flat ? 0 : side * (status === "pressed" ? LagoonTheme.tileLipPressedShare
                                                                        : LagoonTheme.tileLipShare)
    readonly property color fill: status === "selected" ? LagoonTheme.primary
                                : status === "found" ? LagoonTheme.success
                                : flat ? LagoonTheme.disabledFill : LagoonTheme.tile
    readonly property color shade: status === "selected" ? LagoonTheme.primaryShade
                                 : status === "found" ? LagoonTheme.successShade : LagoonTheme.tileShade
    readonly property color ink: status === "selected" ? LagoonTheme.primaryInk
                               : status === "found" ? LagoonTheme.successInk
                               : flat ? LagoonTheme.disabledInk : LagoonTheme.tileInk
    readonly property string badge: status === "selected" ? (order > 0 ? "order" : "")
                                  : status === "startHint" ? "start"
                                  : status === "secondHint" ? "second"
                                  : status === "found" ? "found"
                                  : status === "wrong" ? "wrong"
                                  : status === "doubtful" ? "doubtful" : ""
    readonly property bool moving: scaleTo.running || spring.running || hopping.running || wiggling.running
                                   || pulsing.running || dropping.running || fadingIn.running

    // The body's motion. Tests read these; nothing outside sets them.
    property real bodyScale: 1
    property real hopY: 0
    property real shiftX: 0
    property real wiggleAngle: 0
    property real dropSpin: 0
    property real squashX: 1
    property real squashY: 1
    property real ringScale: 1
    property real ringOpacity: 1
    property real badgeScale: 1
    // A die is on its way down and has not said that it landed.
    property bool landing: false

    property string previousStatus: "idle"
    // How long the colour takes to change: a tile joining the path is quick, a found one fades back.
    property int colourTime: 0

    implicitWidth: 120
    implicitHeight: 120

    Accessible.role: Accessible.StaticText
    Accessible.name: root.accessibleName !== "" ? root.accessibleName : root.letter

    function restScale(of) {
        if (of === "selected")
            return LagoonTheme.path.scale;
        return of === "pressed" && !LagoonTheme.reducedMotion ? LagoonTheme.press.scale : 1;
    }

    function still() {
        for (const animation of [scaleTo, spring, hopping, wiggling, pulsing, secondRing, badgeIn, dropping, fadingIn])
            animation.stop();
        root.hopY = 0;
        root.shiftX = 0;
        root.wiggleAngle = 0;
        root.dropSpin = 0;
        root.squashX = 1;
        root.squashY = 1;
        root.ringScale = 1;
        root.ringOpacity = 1;
        root.badgeScale = 1;
        body.opacity = 1;
        // A drop that is cut short has landed too.
        land();
    }

    // Once for each fallIn(): when the die reaches its cell, when a fade in ends, or when either is
    // cut short. The cue's detail is the pitch, in semitones.
    function land() {
        if (!root.landing)
            return;
        root.landing = false;
        LagoonTheme.cue("tile-landed", (Math.random() * 4 - 2).toFixed(2));
        root.landed();
    }

    function enter() {
        const from = root.previousStatus;
        root.previousStatus = root.status;
        const current = root.bodyScale;
        still();
        root.bodyScale = current;
        if (LagoonTheme.reducedMotion) {
            root.bodyScale = restScale(root.status);
            return;
        }
        switch (root.status) {
        case "pressed":
            animateScale(restScale("pressed"), LagoonTheme.press.down, LagoonTheme.curve.rise);
            break;
        case "selected":
            animateScale(LagoonTheme.path.scale, LagoonTheme.path.grow, LagoonTheme.curve.pop);
            root.badgeScale = 0;
            badgeIn.start();
            break;
        default:
            if (from === "pressed")
                spring.start();
            else
                animateScale(1, LagoonTheme.path.release, LagoonTheme.curve.out);
        }
        if (root.status === "found") {
            hopPause.duration = root.staggerIndex * LagoonTheme.found.stagger;
            hopping.start();
        } else if (root.status === "wrong") {
            wiggling.start();
        } else if (root.status === "startHint") {
            root.ringScale = LagoonTheme.hint.arriveScale;
            root.ringOpacity = 0;
            pulsing.start();
        } else if (root.status === "secondHint") {
            root.ringOpacity = 0;
            root.badgeScale = 0;
            secondRing.start();
        }
    }

    function animateScale(to, duration, curve) {
        scaleTo.to = to;
        scaleTo.duration = duration;
        scaleTo.easing.type = curve.type;
        scaleTo.easing.overshoot = curve.overshoot;
        scaleTo.start();
    }

    // The tile hops, as it does in a found word and in the wave over a cleared board.
    function hop(delay) {
        if (LagoonTheme.reducedMotion)
            return;
        hopping.stop();
        hopPause.duration = delay === undefined ? 0 : delay;
        hopping.start();
    }

    // The die falls into its place from `height` px above, `delay` ms from now (motion.md, "Dice
    // drop"). With reduced motion it fades in.
    function fallIn(delay, height) {
        // Starting again is not landing.
        root.landing = false;
        still();
        root.bodyScale = restScale(root.status);
        body.opacity = 0;
        root.landing = true;
        if (LagoonTheme.reducedMotion) {
            fadingIn.start();
            return;
        }
        dropPause.duration = delay;
        fallMove.from = -(height === undefined ? root.side * 4 : height);
        fallTurn.from = (Math.random() * 2 - 1) * LagoonTheme.drop.spinDegrees;
        root.hopY = fallMove.from;
        root.dropSpin = fallTurn.from;
        dropping.start();
    }

    onStatusChanged: {
        root.colourTime = LagoonTheme.ms(root.previousStatus === "found" ? LagoonTheme.found.fade
                                                                        : LagoonTheme.path.colour, 0);
        enter();
    }
    Component.onCompleted: {
        // A tile made already in a state is in it, without arriving.
        root.previousStatus = root.status;
        root.bodyScale = restScale(root.status);
    }

    Connections {
        target: LagoonTheme
        function onReducedMotionChanged() {
            root.still();
            root.bodyScale = root.restScale(root.status);
        }
    }

    NumberAnimation { id: scaleTo; target: root; property: "bodyScale" }
    SpringAnimation {
        id: spring
        target: root
        property: "bodyScale"
        to: 1
        spring: LagoonTheme.spring.touch.spring
        damping: LagoonTheme.spring.touch.damping
        mass: LagoonTheme.spring.touch.mass
        epsilon: LagoonTheme.spring.touch.epsilon
    }
    SequentialAnimation {
        id: badgeIn
        PauseAnimation { duration: LagoonTheme.path.badgeDelay }
        NumberAnimation {
            target: root; property: "badgeScale"; from: 0; to: 1
            duration: LagoonTheme.path.badge
            easing.type: LagoonTheme.curve.pop.type; easing.overshoot: LagoonTheme.curve.pop.overshoot
        }
    }
    SequentialAnimation {
        id: hopping
        PauseAnimation { id: hopPause }
        NumberAnimation {
            target: root; property: "hopY"; to: -root.side * LagoonTheme.found.hop
            duration: LagoonTheme.found.up; easing.type: LagoonTheme.curve.rise.type
        }
        NumberAnimation {
            target: root; property: "hopY"; to: 0
            duration: LagoonTheme.found.down; easing.type: LagoonTheme.curve.fall.type
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "squashX"; to: LagoonTheme.found.squashX; duration: LagoonTheme.found.squash }
            NumberAnimation { target: root; property: "squashY"; to: LagoonTheme.found.squashY; duration: LagoonTheme.found.squash }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root; property: "squashX"; to: 1; duration: LagoonTheme.found.settle
                easing.type: LagoonTheme.curve.settle.type; easing.overshoot: LagoonTheme.curve.settle.overshoot
            }
            NumberAnimation {
                target: root; property: "squashY"; to: 1; duration: LagoonTheme.found.settle
                easing.type: LagoonTheme.curve.settle.type; easing.overshoot: LagoonTheme.curve.settle.overshoot
            }
        }
    }
    // Side to side through the angles of motion.md, ending at rest.
    SequentialAnimation {
        id: wiggling
        readonly property real step: LagoonTheme.wrong.wiggle / (LagoonTheme.wrong.angles.length - 1)
        ParallelAnimation {
            NumberAnimation { target: root; property: "wiggleAngle"; to: LagoonTheme.wrong.angles[1]; duration: wiggling.step; easing.type: LagoonTheme.curve.sway.type }
            NumberAnimation { target: root; property: "shiftX"; to: -root.side * LagoonTheme.wrong.shift; duration: wiggling.step; easing.type: LagoonTheme.curve.sway.type }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "wiggleAngle"; to: LagoonTheme.wrong.angles[2]; duration: wiggling.step; easing.type: LagoonTheme.curve.sway.type }
            NumberAnimation { target: root; property: "shiftX"; to: root.side * LagoonTheme.wrong.shift; duration: wiggling.step; easing.type: LagoonTheme.curve.sway.type }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "wiggleAngle"; to: LagoonTheme.wrong.angles[3]; duration: wiggling.step; easing.type: LagoonTheme.curve.sway.type }
            NumberAnimation { target: root; property: "shiftX"; to: -root.side * LagoonTheme.wrong.shift; duration: wiggling.step; easing.type: LagoonTheme.curve.sway.type }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "wiggleAngle"; to: LagoonTheme.wrong.angles[4]; duration: wiggling.step; easing.type: LagoonTheme.curve.sway.type }
            NumberAnimation { target: root; property: "shiftX"; to: root.side * LagoonTheme.wrong.shift; duration: wiggling.step; easing.type: LagoonTheme.curve.sway.type }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "wiggleAngle"; to: LagoonTheme.wrong.angles[5]; duration: wiggling.step; easing.type: LagoonTheme.curve.sway.type }
            NumberAnimation { target: root; property: "shiftX"; to: 0; duration: wiggling.step; easing.type: LagoonTheme.curve.sway.type }
        }
    }
    // The start hint: the ring arrives, the tile pulses and then stays still with its ring.
    SequentialAnimation {
        id: pulsing
        ParallelAnimation {
            NumberAnimation { target: root; property: "ringScale"; to: 1; duration: LagoonTheme.hint.arrive; easing.type: LagoonTheme.curve.out.type }
            NumberAnimation { target: root; property: "ringOpacity"; to: 1; duration: LagoonTheme.hint.arrive; easing.type: LagoonTheme.curve.out.type }
        }
        SequentialAnimation {
            loops: LagoonTheme.hint.pulses
            NumberAnimation { target: root; property: "bodyScale"; to: LagoonTheme.hint.pulseScale; duration: LagoonTheme.hint.pulse / 2; easing.type: LagoonTheme.curve.sway.type }
            NumberAnimation { target: root; property: "bodyScale"; to: 1; duration: LagoonTheme.hint.pulse / 2; easing.type: LagoonTheme.curve.sway.type }
        }
    }
    SequentialAnimation {
        id: secondRing
        PauseAnimation { duration: LagoonTheme.hint.secondAfter }
        PropertyAction { target: root; property: "badgeScale"; value: 1 }
        NumberAnimation { target: root; property: "ringOpacity"; to: 1; duration: LagoonTheme.hint.arrive; easing.type: LagoonTheme.curve.out.type }
    }
    SequentialAnimation {
        id: dropping
        PauseAnimation { id: dropPause }
        PropertyAction { target: body; property: "opacity"; value: 1 }
        ParallelAnimation {
            NumberAnimation { id: fallMove; target: root; property: "hopY"; to: 0; duration: LagoonTheme.drop.fall; easing.type: LagoonTheme.curve.fall.type }
            NumberAnimation { id: fallTurn; target: root; property: "dropSpin"; to: 0; duration: LagoonTheme.drop.fall; easing.type: LagoonTheme.curve.fall.type }
        }
        ScriptAction { script: root.land() }
        ParallelAnimation {
            NumberAnimation { target: root; property: "squashX"; to: LagoonTheme.drop.squashX; duration: LagoonTheme.drop.squash }
            NumberAnimation { target: root; property: "squashY"; to: LagoonTheme.drop.squashY; duration: LagoonTheme.drop.squash }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "hopY"; to: -root.side * LagoonTheme.drop.reboundLift; duration: LagoonTheme.drop.rebound; easing.type: LagoonTheme.curve.rise.type }
            NumberAnimation { target: root; property: "squashX"; to: LagoonTheme.drop.reboundX; duration: LagoonTheme.drop.rebound; easing.type: LagoonTheme.curve.rise.type }
            NumberAnimation { target: root; property: "squashY"; to: LagoonTheme.drop.reboundY; duration: LagoonTheme.drop.rebound; easing.type: LagoonTheme.curve.rise.type }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "hopY"; to: 0; duration: LagoonTheme.drop.settle; easing.type: LagoonTheme.curve.settle.type; easing.overshoot: LagoonTheme.curve.settle.overshoot }
            NumberAnimation { target: root; property: "squashX"; to: 1; duration: LagoonTheme.drop.settle; easing.type: LagoonTheme.curve.settle.type; easing.overshoot: LagoonTheme.curve.settle.overshoot }
            NumberAnimation { target: root; property: "squashY"; to: 1; duration: LagoonTheme.drop.settle; easing.type: LagoonTheme.curve.settle.type; easing.overshoot: LagoonTheme.curve.settle.overshoot }
        }
    }
    NumberAnimation {
        id: fadingIn
        target: body; property: "opacity"; from: 0; to: 1
        duration: LagoonTheme.reduced.fade
        onFinished: root.land()
    }

    Item {
        id: body
        width: root.width
        height: root.height

        transform: [
            // Squash and stretch stand on the bottom edge.
            Scale { origin.x: root.width / 2; origin.y: root.height; xScale: root.squashX; yScale: root.squashY },
            Scale { origin.x: root.width / 2; origin.y: root.height / 2; xScale: root.bodyScale; yScale: root.bodyScale },
            Rotation {
                origin.x: root.width / 2
                origin.y: root.height / 2
                angle: root.wiggleAngle + root.dropSpin + (root.status === "wrong" ? LagoonTheme.tileTilt : 0)
            },
            Translate { x: root.shiftX; y: root.hopY }
        ]

        SoftShadow {
            anchors.fill: parent
            radius: root.radius
            dropY: root.side * (root.status === "pressed" ? 0.015 : root.lifted ? 0.07 : 0.04)
            blur: root.side * (root.lifted ? 0.10 : 0.07)
            strength: root.flat ? 0 : 0.42
        }
        // The lip is the tile's thickness: the shade shows below the face.
        Rectangle {
            anchors.fill: parent
            radius: root.radius
            color: root.shade
            visible: !root.flat
            Behavior on color { ColorAnimation { duration: root.colourTime } }
        }
        Rectangle {
            id: face
            width: parent.width
            height: parent.height - root.lip
            radius: root.radius
            color: root.fill
            Behavior on color { ColorAnimation { duration: root.colourTime } }
        }
        OutlineRing {
            anchors.fill: parent
            visible: root.flat
            radius: root.radius
            thickness: Math.max(2, root.side * 0.027)
            color: LagoonTheme.disabledInk
            dashed: true
        }
        // Not a word, and a doubtful reading: a dashed ring inside the tile.
        OutlineRing {
            anchors.fill: parent
            anchors.margins: root.side * LagoonTheme.tileRingInsetShare
            visible: root.status === "wrong" || root.status === "doubtful"
            radius: root.radius - anchors.margins
            thickness: Math.max(2, root.side * 0.027)
            color: root.status === "wrong" ? LagoonTheme.tileWrongRing : LagoonTheme.tileDoubtRing
            dashed: true
        }
        LagoonLabel {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: face.verticalCenter
            role: "word"
            size: root.side * (root.letter.length > 1 ? LagoonTheme.quShare : LagoonTheme.letterShare)
            lineRatio: 1.2
            text: root.letter
            color: root.ink
            decorative: true
        }
        // The hint's ring, outside the tile: solid for the first letter, dashed for the second.
        OutlineRing {
            readonly property real thick: Math.max(3, root.side * LagoonTheme.tileRingShare)
            readonly property real out: thick + root.side * LagoonTheme.tileRingGapShare
            x: -out
            y: -out
            width: root.width + 2 * out
            height: root.height + 2 * out
            visible: root.status === "startHint" || root.status === "secondHint"
            radius: root.radius + out
            thickness: root.status === "secondHint" ? thick * 0.75 : thick
            color: LagoonTheme.primary
            dashed: root.status === "secondHint"
            scale: root.ringScale
            opacity: root.ringOpacity
        }
        Rectangle {
            id: disc
            readonly property bool leading: root.badge === "order" || root.badge === "start" || root.badge === "second"
            readonly property color mark: root.badge === "order" ? LagoonTheme.badgeNumberInk
                                        : root.badge === "found" ? LagoonTheme.badgeGoodInk
                                        : root.badge === "wrong" ? LagoonTheme.badgeBadInk
                                        : root.badge === "doubtful" ? LagoonTheme.badgeAskInk : LagoonTheme.badgeHintInk
            // The board never mirrors, so neither do the badges.
            x: leading ? -LagoonTheme.space1 : root.width - width + LagoonTheme.space1
            y: -LagoonTheme.space1
            width: Math.round(Math.max(LagoonTheme.tileBadgeMin, root.side * LagoonTheme.tileBadgeShare))
            height: width
            radius: width / 2
            visible: root.badge !== ""
            scale: root.badgeScale
            color: root.badge === "order" ? LagoonTheme.badgeNumberFill
                 : root.badge === "start" || root.badge === "second" ? LagoonTheme.badgeHintFill
                 : root.badge === "doubtful" ? LagoonTheme.badgeAskFill : LagoonTheme.badgeFill
            border.width: 2
            border.color: root.badge === "start" || root.badge === "second" ? LagoonTheme.badgeHintInk
                        : root.badge === "found" ? LagoonTheme.badgeGoodInk
                        : root.badge === "wrong" ? LagoonTheme.badgeBadInk : LagoonTheme.badgeEdge

            LagoonIcon {
                anchors.centerIn: parent
                visible: name !== ""
                name: root.badge === "start" ? "play" : root.badge === "found" ? "check"
                    : root.badge === "wrong" ? "close" : root.badge === "doubtful" ? "question" : ""
                size: disc.width * 0.68
                color: disc.mark
            }
            LagoonLabel {
                anchors.centerIn: parent
                visible: root.badge === "order" || root.badge === "second"
                role: "word"
                size: Math.max(LagoonTheme.minTextSize, disc.width * 0.62)
                lineRatio: 1.2
                // The second tile of a hint says "2"; the rest of a whole-word hint say their place.
                text: root.badge === "order" || root.order > 2 ? root.order : "2"
                color: disc.mark
                decorative: true
            }
        }
    }
}
