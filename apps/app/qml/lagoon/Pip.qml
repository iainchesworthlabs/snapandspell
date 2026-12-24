// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// Pip, the small pink jewel who talks to the child (docs/design/lagoon/DESIGN.md, section 9), drawn on
// a 100 x 100 grid (source/art.py) and moved as motion.md says. The owner asks for a `pose`; `face` is
// what is drawn now, which a cheer, a finger, a blink or sleep can change for a while.
// What Pip says is in the SpeechBubble beside it.
Item {
    id: root

    // idle, look, blink, happy, cheer, thinking or sleepy.
    property string pose: "idle"
    property real size: LagoonTheme.pipSize
    property bool showShadow: true
    // The idle behaviour: breathing, blinking and falling asleep. False is a still picture.
    property bool alive: true
    // The finger, in px from Pip's centre, and whether it is down.
    property point lookAt: Qt.point(0, 0)
    property bool looking: false
    // Beside a bubble Pip is a button: a press, or the reader's or the keyboard's, asks to hear the
    // sentence again. Elsewhere Pip is a picture.
    property bool speaks: false

    signal pressed

    // The idle times, which a test shortens.
    property int sleepAfter: LagoonTheme.pip.sleepAfter
    property int blinkMin: LagoonTheme.pip.blinkMin
    property int blinkMax: LagoonTheme.pip.blinkMax
    property int blinkStopsAfter: LagoonTheme.pip.blinkStopsAfter
    property int breathAgain: LagoonTheme.pip.breathAgain
    property int cheerHold: LagoonTheme.pip.cheerHold

    readonly property string face: root.cheering ? "cheer"
                                 : root.following ? "look"
                                 : root.asleep ? "sleepy"
                                 : root.blinking ? "blink" : root.pose
    readonly property bool breathing: breathAnimation.running
    readonly property alias asleep: state_.asleep

    // How the body is stretched and how high it is off the ground (grid units), for the motion.
    readonly property real stretchX: state_.breathX * state_.jumpX
    readonly property real stretchY: state_.breathY * state_.jumpY
    readonly property real lift: state_.jumpLift

    readonly property alias cheering: state_.cheering
    readonly property alias following: state_.following
    readonly property alias blinking: state_.blinking

    // Where the pupils are heading, in grid units from the middle of the eye.
    readonly property point pupilTarget: {
        const still = LagoonTheme.reducedMotion;
        if (root.face === "look") {
            if (still)
                return Qt.point(0, 0.5);
            // The pose with no finger to follow looks down and to the side.
            return root.following ? state_.gaze : Qt.point(-4, 3);
        }
        return root.face === "thinking" ? Qt.point(3.5, -4.5) : Qt.point(0, 0.5);
    }

    readonly property bool idling: root.alive && root.pose === "idle" && !root.asleep && !root.cheering
                                   && !root.following
    readonly property bool canBreathe: root.idling && !LagoonTheme.reducedMotion
    readonly property bool canBlink: root.idling && !LagoonTheme.reducedMotion && !state_.quiet
    readonly property bool motionReduced: LagoonTheme.reducedMotion

    // Celebrate: leap `times` times with the hands up. With reduced motion only the face changes.
    function cheer(times) {
        const count = times === undefined ? 1 : Math.max(1, times);
        state_.asleep = false;
        state_.blinking = false;
        state_.cheering = true;
        leapAnimation.stop();
        root.land();
        // Each leap after the first keeps the hands up for its own length longer.
        const leapLength = LagoonTheme.pip.crouch + LagoonTheme.pip.leap + LagoonTheme.pip.land
                           + LagoonTheme.pip.squash + LagoonTheme.pip.settle;
        cheerTimer.interval = root.cheerHold + (LagoonTheme.reducedMotion ? 0 : (count - 1) * leapLength);
        cheerTimer.restart();
        if (!LagoonTheme.reducedMotion) {
            leapAnimation.loops = count;
            leapAnimation.start();
        }
    }

    // The person touched the screen: wake up and count the idle times from now.
    function touched() {
        // Before waking, so that waking does not start a breath at once.
        breathDelay.restart();
        root.stopBreath();
        state_.quiet = false;
        if (quietTimer.running)
            quietTimer.restart();
        if (sleepTimer.running)
            sleepTimer.restart();
        state_.asleep = false;
    }

    function ask() {
        root.touched();
        root.pressed();
    }

    function startBreath() {
        restAnimation.stop();
        breathAnimation.restart();
    }

    function stopBreath() {
        breathAnimation.stop();
        if (LagoonTheme.reducedMotion) {
            restAnimation.stop();
            state_.breathX = 1;
            state_.breathY = 1;
        } else {
            restAnimation.restart();
        }
    }

    function land() {
        state_.jumpX = 1;
        state_.jumpY = 1;
        state_.jumpLift = 0;
    }

    function follow() {
        const distance = Math.hypot(root.lookAt.x, root.lookAt.y);
        if (distance <= 0) {
            state_.gaze = Qt.point(0, 0);
            return;
        }
        const reach = Math.min(LagoonTheme.pip.lookMax, distance / LagoonTheme.pip.lookDistance);
        state_.gaze = Qt.point(root.lookAt.x / distance * reach, root.lookAt.y / distance * reach);
    }

    implicitWidth: size
    implicitHeight: size

    activeFocusOnTab: root.speaks
    Accessible.ignored: !root.speaks
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Hear Pip again")
    Accessible.onPressAction: root.ask()
    Keys.enabled: root.speaks
    Keys.onSpacePressed: root.ask()
    Keys.onReturnPressed: root.ask()
    Keys.onEnterPressed: root.ask()

    onCanBreatheChanged: {
        if (root.canBreathe && !breathDelay.running)
            root.startBreath();
        else
            root.stopBreath();
    }
    onPoseChanged: {
        state_.asleep = false;
        state_.blinking = false;
    }
    onAliveChanged: {
        state_.asleep = false;
        state_.blinking = false;
    }
    onMotionReducedChanged: {
        if (root.motionReduced) {
            leapAnimation.stop();
            root.land();
        }
    }
    onLookingChanged: {
        if (root.looking) {
            lookTimer.stop();
            root.follow();
            state_.following = true;
        } else {
            lookTimer.restart();
        }
        root.touched();
    }
    onLookAtChanged: {
        if (root.looking)
            root.follow();
    }
    Component.onCompleted: {
        if (root.looking) {
            root.follow();
            state_.following = true;
        }
        if (root.canBreathe)
            root.startBreath();
    }

    TapHandler {
        enabled: root.speaks
        onTapped: root.ask()
    }
    Rectangle {
        readonly property real out: LagoonTheme.focusWidth + LagoonTheme.focusGap
        x: -out
        y: -out
        width: root.width + 2 * out
        height: root.height + 2 * out
        radius: LagoonTheme.radiusM
        color: "transparent"
        border.width: LagoonTheme.focusWidth
        border.color: LagoonTheme.focusOnGround
        visible: root.speaks && root.activeFocus
    }

    QtObject {
        id: state_

        property bool asleep: false
        property bool blinking: false
        property bool cheering: false
        property bool following: false
        // No touch for so long that blinking has stopped.
        property bool quiet: false
        property point gaze: Qt.point(0, 0)
        // Where between the shortest and the longest wait the next blink comes.
        property real blinkRoll: Math.random()
        property real breathX: 1
        property real breathY: 1
        property real jumpX: 1
        property real jumpY: 1
        property real jumpLift: 0
    }

    Timer {
        id: sleepTimer
        interval: root.sleepAfter
        running: root.idling
        onTriggered: state_.asleep = true
    }
    Timer {
        id: quietTimer
        interval: root.blinkStopsAfter
        running: root.alive && !state_.quiet
        onTriggered: state_.quiet = true
    }
    Timer {
        interval: root.blinkMin + state_.blinkRoll * Math.max(0, root.blinkMax - root.blinkMin)
        running: root.canBlink && !state_.blinking
        onTriggered: state_.blinking = true
    }
    Timer {
        interval: LagoonTheme.pip.blink
        running: state_.blinking
        onTriggered: {
            state_.blinkRoll = Math.random();
            state_.blinking = false;
        }
    }
    Timer {
        id: breathDelay
        interval: root.breathAgain
        onTriggered: {
            if (root.canBreathe)
                root.startBreath();
        }
    }
    Timer {
        id: lookTimer
        interval: LagoonTheme.pip.lookReturn
        onTriggered: state_.following = false
    }
    Timer {
        id: cheerTimer
        onTriggered: state_.cheering = false
    }

    // A few breaths, then still.
    SequentialAnimation {
        id: breathAnimation
        loops: LagoonTheme.pip.breaths

        ParallelAnimation {
            NumberAnimation {
                target: state_; property: "breathX"; to: LagoonTheme.pip.breathNarrow
                duration: LagoonTheme.pip.breath / 2; easing.type: LagoonTheme.curve.sway.type
            }
            NumberAnimation {
                target: state_; property: "breathY"; to: LagoonTheme.pip.breathScale
                duration: LagoonTheme.pip.breath / 2; easing.type: LagoonTheme.curve.sway.type
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: state_; property: "breathX"; to: 1
                duration: LagoonTheme.pip.breath / 2; easing.type: LagoonTheme.curve.sway.type
            }
            NumberAnimation {
                target: state_; property: "breathY"; to: 1
                duration: LagoonTheme.pip.breath / 2; easing.type: LagoonTheme.curve.sway.type
            }
        }
    }
    // A breath cut short eases out rather than jumping.
    ParallelAnimation {
        id: restAnimation
        NumberAnimation {
            target: state_; property: "breathX"; to: 1
            duration: LagoonTheme.pip.settle; easing.type: LagoonTheme.curve.out.type
        }
        NumberAnimation {
            target: state_; property: "breathY"; to: 1
            duration: LagoonTheme.pip.settle; easing.type: LagoonTheme.curve.out.type
        }
    }

    // Crouch, leap, fall, squash, settle.
    SequentialAnimation {
        id: leapAnimation

        ParallelAnimation {
            NumberAnimation {
                target: state_; property: "jumpX"; to: LagoonTheme.pip.crouchX
                duration: LagoonTheme.pip.crouch; easing.type: LagoonTheme.curve.rise.type
            }
            NumberAnimation {
                target: state_; property: "jumpY"; to: LagoonTheme.pip.crouchY
                duration: LagoonTheme.pip.crouch; easing.type: LagoonTheme.curve.rise.type
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: state_; property: "jumpLift"; to: LagoonTheme.pip.leapShare * 100
                duration: LagoonTheme.pip.leap; easing.type: LagoonTheme.curve.rise.type
            }
            NumberAnimation {
                target: state_; property: "jumpX"; to: LagoonTheme.pip.leapX
                duration: LagoonTheme.pip.leap; easing.type: LagoonTheme.curve.rise.type
            }
            NumberAnimation {
                target: state_; property: "jumpY"; to: LagoonTheme.pip.leapY
                duration: LagoonTheme.pip.leap; easing.type: LagoonTheme.curve.rise.type
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: state_; property: "jumpLift"; to: 0
                duration: LagoonTheme.pip.land; easing.type: LagoonTheme.curve.fall.type
            }
            NumberAnimation {
                target: state_; property: "jumpX"; to: 1
                duration: LagoonTheme.pip.land; easing.type: LagoonTheme.curve.fall.type
            }
            NumberAnimation {
                target: state_; property: "jumpY"; to: 1
                duration: LagoonTheme.pip.land; easing.type: LagoonTheme.curve.fall.type
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: state_; property: "jumpX"; to: LagoonTheme.pip.landX
                duration: LagoonTheme.pip.squash; easing.type: LagoonTheme.curve.out.type
            }
            NumberAnimation {
                target: state_; property: "jumpY"; to: LagoonTheme.pip.landY
                duration: LagoonTheme.pip.squash; easing.type: LagoonTheme.curve.out.type
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: state_; property: "jumpX"; to: 1
                duration: LagoonTheme.pip.settle; easing.type: LagoonTheme.curve.settle.type
                easing.overshoot: LagoonTheme.curve.settle.overshoot
            }
            NumberAnimation {
                target: state_; property: "jumpY"; to: 1
                duration: LagoonTheme.pip.settle; easing.type: LagoonTheme.curve.settle.type
                easing.overshoot: LagoonTheme.curve.settle.overshoot
            }
        }
    }

    // A path on the grid: filled, stroked with round ends, or both.
    component Mark: Shape {
        id: mark

        property string path
        property color fill: "transparent"
        property color line: "transparent"
        property real lineWidth: -1

        width: 100
        height: 100
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: mark.fill
            strokeColor: mark.line
            strokeWidth: mark.lineWidth
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: mark.path }
        }
    }

    // A round dot, drawn as a curve: a Rectangle with a radius is a staircase of pixels when Pip is drawn
    // large (a retina iPad, the store header), and everything of Pip is drawn in 100 units and scaled.
    component Dot: Shape {
        id: dot

        property real cx
        property real cy
        property real r
        property color color: "transparent"
        // An edge inside the dot, as a Rectangle's border is.
        property real borderWidth: 0
        property color borderColor: "transparent"

        x: cx - r
        y: cy - r
        width: 2 * r
        height: 2 * r
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: dot.color
            strokeColor: dot.borderWidth > 0 ? dot.borderColor : "transparent"
            strokeWidth: dot.borderWidth > 0 ? dot.borderWidth : -1

            PathAngleArc {
                centerX: dot.r
                centerY: dot.r
                radiusX: dot.r - dot.borderWidth / 2
                radiusY: dot.r - dot.borderWidth / 2
                startAngle: 0
                sweepAngle: 360
            }
        }
    }

    component Eye: Item {
        id: eye

        property real cx
        property string face
        property real pupilX
        property real pupilY

        readonly property bool happy: eye.face === "happy" || eye.face === "cheer"
        readonly property bool shut: eye.face === "blink" || eye.happy
        readonly property bool drowsy: eye.face === "sleepy"

        width: 100
        height: 100

        Mark {
            visible: eye.shut
            path: eye.happy ? `M${eye.cx - 9} 55 Q${eye.cx} 43 ${eye.cx + 9} 55`
                            : `M${eye.cx - 9} 52 Q${eye.cx} 58 ${eye.cx + 9} 52`
            line: LagoonTheme.pipInk
            lineWidth: eye.happy ? 5 : 4.5
        }
        // The white, with its edge half outside the 12 units.
        Dot {
            visible: !eye.shut
            cx: eye.cx
            cy: 51
            r: 13
            color: LagoonTheme.pipEyeWhite
            borderWidth: 2
            borderColor: LagoonTheme.pipEdge
        }
        Item {
            visible: !eye.shut && !eye.drowsy
            transform: Translate { x: eye.pupilX; y: eye.pupilY }

            Dot { cx: eye.cx; cy: 51; r: 6.8; color: LagoonTheme.pipInk }
            Dot { cx: eye.cx + 2.4; cy: 48.4; r: 2.3; color: LagoonTheme.pipEyeWhite }
        }
        Dot { visible: eye.drowsy; cx: eye.cx; cy: 55; r: 5.5; color: LagoonTheme.pipInk }
        // The heavy lid.
        Mark {
            visible: eye.drowsy
            path: `M${eye.cx - 12.8} 51 A12.8 12.8 0 0 1 ${eye.cx + 12.8} 51 Z`
            fill: LagoonTheme.pipFill
        }
        Mark {
            visible: eye.drowsy
            path: `M${eye.cx - 12.5} 51 H${eye.cx + 12.5}`
            line: LagoonTheme.pipEdge
            lineWidth: 3
        }
    }

    component Hand: Mark {
        id: hand

        property real cx
        property real cy
        property real turn

        path: `M${hand.cx - 8.5} ${hand.cy} A8.5 7 0 1 1 ${hand.cx + 8.5} ${hand.cy} `
              + `A8.5 7 0 1 1 ${hand.cx - 8.5} ${hand.cy} Z`
        fill: LagoonTheme.pipFill
        line: LagoonTheme.pipEdge
        lineWidth: 3
        transform: Rotation { origin.x: hand.cx; origin.y: hand.cy; angle: hand.turn }
    }

    component Spark: Mark {
        id: spark

        property real cx
        property real cy
        property real s

        path: `M${cx} ${cy - s} L${cx + s * 0.3} ${cy - s * 0.3} L${cx + s} ${cy} `
              + `L${cx + s * 0.3} ${cy + s * 0.3} L${cx} ${cy + s} L${cx - s * 0.3} ${cy + s * 0.3} `
              + `L${cx - s} ${cy} L${cx - s * 0.3} ${cy - s * 0.3} Z`
        fill: LagoonTheme.pipSpark
        line: LagoonTheme.pipSparkEdge
        lineWidth: 1
    }

    Item {
        id: grid

        property real pupilX: root.pupilTarget.x
        property real pupilY: root.pupilTarget.y

        width: 100
        height: 100
        scale: root.size / 100
        transformOrigin: Item.TopLeft

        Behavior on pupilX {
            enabled: !LagoonTheme.reducedMotion
            SpringAnimation {
                spring: LagoonTheme.spring.follow.spring
                damping: LagoonTheme.spring.follow.damping
                mass: LagoonTheme.spring.follow.mass
                epsilon: LagoonTheme.spring.follow.epsilon
            }
        }
        Behavior on pupilY {
            enabled: !LagoonTheme.reducedMotion
            SpringAnimation {
                spring: LagoonTheme.spring.follow.spring
                damping: LagoonTheme.spring.follow.damping
                mass: LagoonTheme.spring.follow.mass
                epsilon: LagoonTheme.spring.follow.epsilon
            }
        }

        // The shadow stays on the ground while the body moves.
        Mark {
            visible: root.showShadow
            path: "M23 95 A27 4.5 0 1 1 77 95 A27 4.5 0 1 1 23 95 Z"
            fill: LagoonTheme.pipShadow
        }

        Item {
            id: body

            width: 100
            height: 100
            // Squash and stretch about the bottom centre.
            transform: [
                Scale { origin.x: 50; origin.y: 100; xScale: root.stretchX; yScale: root.stretchY },
                Translate { y: -root.lift }
            ]

            Mark {
                path: "M43.5 9.5 Q50 4.5 56.5 9.5 L84 30 Q90.5 35 88.5 42.5 L77.5 79 Q75.5 86 68.5 88 "
                      + "Q50 93.5 31.5 88 Q24.5 86 22.5 79 L11.5 42.5 Q9.5 35 16 30 Z"
                fill: LagoonTheme.pipFill
                line: LagoonTheme.pipEdge
                lineWidth: 3.5
            }
            // The lighter facet of the crown and the light on it.
            Mark {
                path: "M45 12 Q50 9 55 12 L82 32 Q86 36 81 36.5 Q50 43 19 36.5 Q14 36 18 32 Z"
                fill: LagoonTheme.pipCrown
            }
            Mark {
                path: "M30 26 L44 15.5"
                line: LagoonTheme.shine
                lineWidth: 4
                opacity: 0.85
            }
            Dot { cx: 23; cy: 66; r: 5; color: LagoonTheme.pipCheek }
            Dot { cx: 77; cy: 66; r: 5; color: LagoonTheme.pipCheek }

            Eye { cx: 35; face: root.face; pupilX: grid.pupilX; pupilY: grid.pupilY }
            Eye { cx: 65; face: root.face; pupilX: grid.pupilX; pupilY: grid.pupilY }

            Mark {
                readonly property bool open: root.face === "happy" || root.face === "cheer"
                readonly property bool round: root.face === "sleepy"

                path: root.face === "happy" ? "M39 66 Q50 85 61 66 Z"
                    : root.face === "cheer" ? "M38 64 Q50 90 62 64 Z"
                    : root.face === "look" ? "M43 70 Q50 75 57 70"
                    : root.face === "thinking" ? "M44 72 Q50 70 57 71"
                    : root.face === "sleepy" ? "M46 72 A4 4.5 0 1 1 54 72 A4 4.5 0 1 1 46 72 Z"
                    : "M42 69 Q50 76 58 69"
                fill: open || round ? LagoonTheme.pipInk : "transparent"
                line: round ? "transparent" : LagoonTheme.pipInk
                lineWidth: round ? -1 : open ? 3 : 4
            }
            // The tongue.
            Mark {
                visible: root.face === "happy" || root.face === "cheer"
                path: root.face === "cheer" ? "M44 76 Q50 71 56 76 Q50 81 44 76 Z"
                                            : "M45 75 Q50 71 55 75 Q50 78 45 75 Z"
                fill: LagoonTheme.pipTongue
            }

            Hand { visible: root.face === "cheer"; cx: 8; cy: 24; turn: -40 }
            Hand { visible: root.face === "cheer"; cx: 92; cy: 24; turn: 40 }
            Hand { visible: root.face === "thinking"; cx: 66; cy: 83; turn: -20 }
        }

        // Sparks around a cheer.
        Item {
            visible: root.face === "cheer"

            Spark { cx: 22; cy: 7; s: 6 }
            Spark { cx: 80; cy: 8; s: 5 }
            Spark { cx: 96; cy: 55; s: 4.5 }
        }
        // Thought bubbles.
        Item {
            visible: root.face === "thinking"

            Dot { cx: 83; cy: 19; r: 3; color: LagoonTheme.shine }
            Dot { cx: 90; cy: 11; r: 4.2; color: LagoonTheme.shine }
            Dot { cx: 97; cy: 1; r: 5; color: LagoonTheme.shine }
        }
        // Dozing.
        Item {
            visible: root.face === "sleepy"

            Dot { cx: 84; cy: 22; r: 3.2; color: LagoonTheme.shine; opacity: 0.9 }
            Dot { cx: 92; cy: 12; r: 5; color: LagoonTheme.shine; opacity: 0.9 }
        }
    }
}
