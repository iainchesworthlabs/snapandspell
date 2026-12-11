// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// The line through the letters of a word being traced (DESIGN.md, section 8). It is drawn UNDER the
// tiles and shows only in the gaps, so it never hides a letter: put it before the tiles, as
// LagoonTray does. `points` are the centres of the tiles of the word, in order, in this item's
// coordinates. A point added grows the ribbon to it; a point taken away draws it back.
Item {
    id: root

    property var points: []
    property real tileSide: 100
    property bool good: false

    readonly property real thickness: tileSide * LagoonTheme.ribbonShare
    // How much of the moving segment is drawn, 0 to 1.
    property real reach: 1
    // The point just taken away, while the ribbon draws back from it.
    property var leaving: null
    property var before: []

    // What is drawn now.
    readonly property var drawn: {
        const all = root.points.slice();
        if (root.leaving !== null && all.length > 0) {
            all.push(between(all[all.length - 1], root.leaving, root.reach));
        } else if (root.reach < 1 && all.length > 1) {
            all[all.length - 1] = between(all[all.length - 2], all[all.length - 1], root.reach);
        }
        return all;
    }

    function between(a, b, share) {
        return Qt.point(a.x + (b.x - a.x) * share, a.y + (b.y - a.y) * share);
    }

    onPointsChanged: {
        const was = root.before;
        const now = root.points.length;
        root.before = root.points.slice();
        growing.stop();
        shrinking.stop();
        root.leaving = null;
        root.reach = 1;
        if (LagoonTheme.reducedMotion)
            return;
        if (now === was.length + 1 && now > 1) {
            root.reach = 0;
            growing.start();
        } else if (now === was.length - 1 && now > 0) {
            root.leaving = was[was.length - 1];
            shrinking.start();
        }
    }

    NumberAnimation {
        id: growing
        target: root; property: "reach"; from: 0; to: 1
        duration: LagoonTheme.path.ribbon; easing.type: LagoonTheme.curve.out.type
    }
    SequentialAnimation {
        id: shrinking
        NumberAnimation {
            target: root; property: "reach"; from: 1; to: 0
            duration: LagoonTheme.path.ribbon; easing.type: LagoonTheme.curve.out.type
        }
        ScriptAction { script: { root.leaving = null; root.reach = 1; } }
    }

    Shape {
        anchors.fill: parent
        visible: root.drawn.length > 1
        opacity: LagoonTheme.ribbonOpacity
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.good ? LagoonTheme.success : LagoonTheme.primary
            strokeWidth: root.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: root.drawn.length > 1 ? root.drawn : [Qt.point(0, 0), Qt.point(0, 0)] }
        }
    }
}
