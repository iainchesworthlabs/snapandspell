// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// How a Lagoon screen arrives and leaves (docs/design/lagoon/motion.md, "Screen transitions"). It
// moves another item, its `target`, so any screen can use it, whatever it is made of:
//
//   LagoonEntrance { id: entrance; target: screen }
//   entrance.enter("forward")      // or "back", or "sheet"
//   entrance.leave()
//
// Forward slides 40 px in from the trailing edge while fading in; back from the leading edge; both
// turn round in a right-to-left language. A sheet rises 48 px and grows from 0.96. With reduced
// motion each is a 120 ms cross-fade. Only transforms and opacity move, so nothing reflows.
// LagoonPage is this for a page that is simply shown or not.
Item {
    id: root

    property Item target: null

    readonly property bool running: arriving.running || leaving.running

    visible: false

    function enter(kind) {
        if (!root.target)
            return;
        leaving.stop();
        arriving.stop();
        const sheet = kind === "sheet";
        const still = LagoonTheme.reducedMotion;
        const trailing = (kind === "back" ? -1 : 1) * (LagoonTheme.rightToLeft ? -1 : 1);
        shift.x = still || sheet ? 0 : trailing * LagoonTheme.screen.slide;
        shift.y = still || !sheet ? 0 : LagoonTheme.screen.sheetRise;
        root.target.scale = still || !sheet ? 1 : LagoonTheme.screen.sheetScale;
        root.target.opacity = 0;
        const duration = still ? LagoonTheme.reduced.screenFade
                               : sheet ? LagoonTheme.screen.sheet : LagoonTheme.screen.enter;
        for (const animation of [moveX, moveY, grow, appear])
            animation.duration = duration;
        arriving.start();
    }

    function leave() {
        if (!root.target)
            return;
        arriving.stop();
        leaving.stop();
        vanish.duration = LagoonTheme.reducedMotion ? LagoonTheme.reduced.screenFade : LagoonTheme.screen.exit;
        leaving.start();
    }

    // At rest, shown or not, without moving there.
    function rest(shown) {
        arriving.stop();
        leaving.stop();
        shift.x = 0;
        shift.y = 0;
        if (root.target) {
            root.target.scale = 1;
            root.target.opacity = shown ? 1 : 0;
        }
    }

    onTargetChanged: {
        if (root.target)
            root.target.transform = [shift];
    }

    Translate { id: shift }

    ParallelAnimation {
        id: arriving
        NumberAnimation {
            id: moveX
            target: shift; property: "x"; to: 0
            easing.type: LagoonTheme.curve.out.type
        }
        NumberAnimation {
            id: moveY
            target: shift; property: "y"; to: 0
            easing.type: LagoonTheme.curve.settle.type; easing.overshoot: LagoonTheme.curve.settle.overshoot
        }
        NumberAnimation {
            id: grow
            target: root.target; property: "scale"; to: 1
            easing.type: LagoonTheme.curve.settle.type; easing.overshoot: LagoonTheme.curve.settle.overshoot
        }
        NumberAnimation {
            id: appear
            target: root.target; property: "opacity"; to: 1
            easing.type: LagoonTheme.curve.out.type
        }
    }
    ParallelAnimation {
        id: leaving
        NumberAnimation { id: vanish; target: root.target; property: "opacity"; to: 0 }
    }
}
