// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// The one overlay above a screen that owns everything that flies: jewels, stars and confetti, so a
// celebration survives the layout under it (motion.md). It takes no input. A celebration is cancellable:
// finish() leaves the state as if every flight had landed.
Item {
    id: root

    anchors.fill: parent
    z: 100

    readonly property int inFlight: root.airborne

    property int airborne: 0
    property var flyers: []
    property bool leaving: false

    // A jewel leaves the centre of `fromItem` for the centre of `toItem`.
    // options: {duration, delay, size, arrived}, all optional.
    function fly(family, fromItem, toItem, options) {
        const wanted = options || {};
        const arrived = wanted.arrived || null;
        if (LagoonTheme.reducedMotion || !fromItem || !toItem) {
            root.chime(family);
            if (arrived)
                arrived();
            return;
        }
        const flyer = flyerComponent.createObject(root, {
            "family": family,
            "fromItem": fromItem,
            "toItem": toItem,
            "size": wanted.size ?? 36,
            "duration": wanted.duration ?? LagoonTheme.flight.duration,
            "delay": wanted.delay ?? 0,
            "arrived": arrived
        });
        root.flyers.push(flyer);
        root.airborne = root.flyers.length;
        flyer.takeOff();
    }

    // Completes every flight now. No cue: nothing is seen to land.
    function finish() {
        const now = root.flyers.slice();
        for (const flyer of now)
            root.land(flyer, false);
    }

    function celebrate(x, y) {
        confetti.burst(x, y);
    }

    function stop() {
        root.finish();
        confetti.stop();
    }

    // The bonus star's cue is the caller's.
    function chime(family) {
        if (family !== "bonus")
            LagoonTheme.cue("jewel");
    }

    function land(flyer, heard) {
        const index = root.flyers.indexOf(flyer);
        if (index < 0)
            return;
        root.flyers.splice(index, 1);
        root.airborne = root.flyers.length;
        const arrived = flyer.arrived;
        const family = flyer.family;
        flyer.halt();
        flyer.destroy();
        if (heard)
            root.chime(family);
        if (arrived)
            arrived();
    }

    onVisibleChanged: {
        // An item also turns invisible as it is taken apart, when its children may already be gone.
        if (!root.visible && !root.leaving)
            root.stop();
    }

    // Whoever is waiting still hears that the jewel arrived. What they would update may be going too.
    Component.onDestruction: {
        root.leaving = true;
        const left = root.flyers.splice(0, root.flyers.length);
        for (const flyer of left) {
            try {
                if (flyer.arrived)
                    flyer.arrived();
            } catch (error) {
                console.debug("MotionLayer: a flight ended with its screen:", error);
            }
        }
    }

    Component {
        id: flyerComponent

        Item {
            id: flyer

            property string family: "home"
            property Item fromItem: null
            property Item toItem: null
            property real size: 36
            property int duration: 0
            property int delay: 0
            property var arrived: null

            property point start: Qt.point(0, 0)
            property point end: Qt.point(0, 0)
            property real progress: 0
            // The control point, above the higher end.
            readonly property real controlX: (start.x + end.x) / 2
            readonly property real controlY: Math.min(start.y, end.y) - LagoonTheme.flight.arc

            function bezier(from, control, to, t) {
                return (1 - t) * (1 - t) * from + 2 * (1 - t) * t * control + t * t * to;
            }

            function centreOf(item) {
                return item.mapToItem(root, item.width / 2, item.height / 2);
            }

            // Where the two ends are now. An item that has gone leaves its last place.
            function aim() {
                if (flyer.fromItem)
                    flyer.start = flyer.centreOf(flyer.fromItem);
                if (flyer.toItem)
                    flyer.end = flyer.centreOf(flyer.toItem);
            }

            function takeOff() {
                flyer.aim();
                journey.start();
            }

            function halt() {
                journey.stop();
                flyer.visible = false;
            }

            width: size
            height: size
            visible: false
            x: bezier(start.x, controlX, end.x, progress) - size / 2
            y: bezier(start.y, controlY, end.y, progress) - size / 2
            scale: {
                const spec = LagoonTheme.flight;
                if (progress < spec.peakAt)
                    return spec.startScale + (spec.peakScale - spec.startScale) * progress / spec.peakAt;
                return spec.peakScale + (1 - spec.peakScale) * (progress - spec.peakAt) / (1 - spec.peakAt);
            }
            rotation: LagoonTheme.flight.spinDegrees * progress

            LagoonJewel {
                anchors.centerIn: parent
                family: flyer.family
                size: flyer.size
                empty: false
            }

            SequentialAnimation {
                id: journey

                onFinished: root.land(flyer, true)

                PauseAnimation { duration: flyer.delay }
                ScriptAction {
                    script: {
                        flyer.aim();
                        flyer.visible = true;
                    }
                }
                NumberAnimation {
                    target: flyer
                    property: "progress"
                    from: 0
                    to: 1
                    duration: flyer.duration
                    easing.type: LagoonTheme.curve.glide.type
                }
            }
        }
    }

    ConfettiBurst {
        id: confetti
        anchors.fill: parent
    }
}
