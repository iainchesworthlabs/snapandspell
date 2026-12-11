// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// One burst of confetti (motion.md, "Board cleared"). The pieces are plain rectangles moved from one clock,
// so it draws in the software renderer too. It takes no input, and between bursts it holds no pieces and
// runs nothing.
Item {
    id: root

    property int pieces: LagoonTheme.cleared.confettiPieces
    // 0: a different burst each time. Anything else: the same one, for a screenshot.
    property int seed: 0

    readonly property bool running: clock.running

    // ms since the burst.
    property real time: 0
    property var bits: []

    function burst(x, y) {
        if (LagoonTheme.reducedMotion)
            return;
        clock.stop();
        root.time = 0;
        root.bits = root.scatter(x, y);
        root.place();
        clock.start();
    }

    // The burst as it is `ms` after it began, standing still.
    function showAt(x, y, ms) {
        clock.stop();
        root.time = ms;
        root.bits = ms < LagoonTheme.cleared.confettiLife ? root.scatter(x, y) : [];
        root.place();
    }

    // Puts every piece where it is now. One loop a frame: three bindings on each of 120 pieces cost
    // several times as much.
    function place() {
        const seconds = root.time / 1000;
        const fallen = LagoonTheme.cleared.gravity * seconds * seconds / 2;
        const count = pool.count;
        for (let i = 0; i < count; ++i) {
            const piece = pool.itemAt(i);
            if (piece === null)
                continue;
            const bit = piece.modelData;
            piece.x = bit.x + bit.vx * seconds - piece.width / 2;
            piece.y = bit.y + bit.vy * seconds + fallen - piece.height / 2;
            piece.rotation = bit.angle + bit.spin * seconds;
        }
    }

    onTimeChanged: root.place()

    function stop() {
        clock.stop();
        root.bits = [];
        root.time = 0;
    }

    function scatter(x, y) {
        let state = root.seed;
        const random = () => {
            if (root.seed === 0)
                return Math.random();
            state = ((state >>> 0) * 1664525 + 1013904223) % 4294967296;
            return state / 4294967296;
        };
        const between = (low, high) => low + (high - low) * random();
        const colours = LagoonTheme.confettiColours;
        const made = [];
        for (let i = 0; i < root.pieces; ++i) {
            made.push({
                "x": x,
                "y": y,
                // px/s, and degrees/s for the spin.
                "vx": between(-420, 420),
                "vy": between(-760, -80),
                "size": between(7, 14),
                "colour": colours[Math.floor(random() * colours.length) % colours.length],
                "angle": between(0, 360),
                "spin": between(-540, 540)
            });
        }
        return made;
    }

    NumberAnimation {
        id: clock
        target: root
        property: "time"
        from: 0
        to: LagoonTheme.cleared.confettiLife
        duration: LagoonTheme.cleared.confettiLife
        onFinished: root.stop()
    }

    Item {
        // All the pieces leave together, so they fade together.
        opacity: Math.max(0, Math.min(1, (LagoonTheme.cleared.confettiLife - root.time)
                                         / LagoonTheme.cleared.confettiFade))

        Repeater {
            id: pool
            model: root.bits

            Rectangle {
                required property var modelData

                width: modelData.size
                height: modelData.size * 0.6
                radius: 2
                color: modelData.colour
                antialiasing: true
            }
        }
    }
}
