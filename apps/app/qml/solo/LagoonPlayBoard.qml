// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// The board of a goal game: the kit's tray and tiles, with the finger, the keyboard and the marks a
// word leaves. The model (GoalModel) decides which tiles join a word; this turns the pointer into the
// model's pixels (from the first tile's top left), shows the path and the help, and plays a find's
// mint, a miss's wiggle, the dice falling in and the wave over a cleared board. It is square: give it
// a width. It never mirrors.
Item {
    id: root

    required property var goal
    property bool interactive: false
    // Whether Tab reaches it. Set once: Qt refuses to take it from an item that has the focus.
    property bool tabStop: false

    readonly property int columns: Math.max(1, root.goal.columns)
    readonly property int count: root.goal.tiles.length
    // Where the finger is, in this item's coordinates, and whether it is down.
    property point finger: Qt.point(0, 0)
    readonly property bool fingerDown: pointer.pressed && root.goal.pointerDown
    readonly property real tileSide: tray.tileSide
    property int focusIndex: 0
    property bool keyboardUsed: false
    // The dice are on their way down.
    property bool falling: false
    property int landedCount: 0

    // The marks a handed-in word leaves for a moment: tile index to {status, step}.
    property var marks: ({})

    signal dropped

    function tileAt(index) {
        return tiles.itemAt(index);
    }

    function letterOf(index) {
        const tile = root.goal.tiles[index] ?? "";
        return tile === "QU" ? "Qu" : tile;
    }

    // Sets every tile's state from the game and the marks. A tile that is in the word being traced
    // shows that, whatever else is true of it, so the next word can begin while the last one is
    // still celebrating.
    function refresh() {
        const path = root.goal.path;
        const hints = root.goal.hintTiles;
        for (let i = 0; i < tiles.count; ++i) {
            const tile = tiles.itemAt(i);
            if (!tile)
                continue;
            const at = path.indexOf(i);
            const mark = root.marks[i];
            let status = "idle";
            if (at >= 0) {
                tile.order = at + 1;
                status = "selected";
            } else if (mark !== undefined) {
                tile.staggerIndex = mark.step;
                status = mark.status;
            } else if (hints.length > 0 && hints[0] === i) {
                status = "startHint";
            } else if (hints.length > 1 && hints.indexOf(i) > 0) {
                // The second tile and, as the help's last rung, the rest of the word, each with
                // its place in the word.
                tile.order = hints.indexOf(i) + 1;
                status = "secondHint";
            }
            tile.status = status;
        }
    }

    // `path` is the tiles of the word handed in; `status` is "found" or "wrong".
    function mark(path, status) {
        const next = {};
        for (let i = 0; i < path.length; ++i)
            next[path[i]] = {"status": status, "step": i};
        // The same tiles again must arrive again.
        root.marks = ({});
        root.refresh();
        root.marks = next;
        root.refresh();
        if (LagoonTheme.reducedMotion)
            markTimer.interval = LagoonTheme.reduced.markHold;
        else if (status === "wrong")
            markTimer.interval = LagoonTheme.wrong.wiggle + LagoonTheme.wrong.hold;
        else
            markTimer.interval = (path.length - 1) * LagoonTheme.found.stagger + LagoonTheme.found.up
                                 + LagoonTheme.found.down + LagoonTheme.found.hold;
        markTimer.restart();
    }

    function clearMarks() {
        markTimer.stop();
        root.marks = ({});
        root.refresh();
    }

    // The dice fall into their places, in a random order (motion.md, "Dice drop"). dropped() once
    // the last has settled; with reduced motion they fade in together.
    function drop() {
        root.clearMarks();
        const n = tiles.count;
        if (n === 0) {
            root.dropped();
            return;
        }
        const order = [];
        for (let i = 0; i < n; ++i)
            order.push(i);
        for (let i = n - 1; i > 0; --i) {
            const j = Math.floor(Math.random() * (i + 1));
            [order[i], order[j]] = [order[j], order[i]];
        }
        const step = n > 1 ? Math.min(LagoonTheme.drop.stagger, LagoonTheme.drop.staggerTotalMax / (n - 1)) : 0;
        root.falling = true;
        root.landedCount = 0;
        for (let i = 0; i < n; ++i) {
            const tile = tiles.itemAt(order[i]);
            tile.fallIn(LagoonTheme.reducedMotion ? 0 : i * step, root.height * LagoonTheme.drop.height);
        }
    }

    // Stops a drop where it would have ended, saying nothing.
    function settle() {
        settleTimer.stop();
        root.falling = false;
        for (let i = 0; i < tiles.count; ++i)
            tiles.itemAt(i)?.still();
        root.refresh();
    }

    // Every tile hops, one diagonal after another: the cleared board.
    function wave() {
        root.clearMarks();
        for (let i = 0; i < tiles.count; ++i) {
            const diagonal = Math.floor(i / root.columns) + i % root.columns;
            (tiles.itemAt(i) as LetterTile)?.hop(diagonal * LagoonTheme.cleared.waveStagger);
        }
    }

    function sendGeometry() {
        if (root.interactive && tray.tileSide > 0)
            root.goal.setGeometry(tray.tileSide, tray.gap);
    }

    implicitWidth: 560
    implicitHeight: width
    height: width

    LayoutMirroring.enabled: false
    LayoutMirroring.childrenInherit: true

    activeFocusOnTab: root.tabStop

    Accessible.role: Accessible.Table
    Accessible.name: LagoonPlayWording.board

    onInteractiveChanged: root.sendGeometry()
    Component.onCompleted: {
        root.sendGeometry();
        root.refresh();
    }

    Connections {
        target: root.goal
        function onPathChanged() {
            root.refresh();
        }
        function onHelpChanged() {
            root.refresh();
        }
        function onBoardChanged() {
            root.focusIndex = 0;
            root.sendGeometry();
            root.clearMarks();
        }
    }

    Timer {
        id: markTimer
        onTriggered: root.clearMarks()
    }
    Timer {
        id: settleTimer
        interval: LagoonTheme.reducedMotion ? 0 : LagoonTheme.drop.squash + LagoonTheme.drop.rebound
                                                  + LagoonTheme.drop.settle
        onTriggered: {
            root.falling = false;
            root.dropped();
        }
    }

    LagoonTray {
        id: tray
        width: root.width
        columns: root.columns
        // The ribbon follows the word being traced.
        path: root.goal.path
        // From the tray's own sizes, which follow this item's a moment later.
        onTileSideChanged: root.sendGeometry()
        onGapChanged: root.sendGeometry()

        // The hollows the dice are falling into.
        Repeater {
            model: root.falling ? root.count : 0

            Rectangle {
                required property int index

                x: tray.cellX(index)
                y: tray.cellY(index)
                width: tray.tileSide
                height: tray.tileSide
                radius: tray.tileSide * LagoonTheme.tileRadiusShare
                color: LagoonTheme.alpha(LagoonTheme.shadow, 0.35)
            }
        }

        Repeater {
            id: tiles
            model: root.count

            onItemAdded: root.refresh()

            LetterTile {
                id: die

                required property int index
                readonly property int place: root.goal.path.indexOf(die.index)

                x: tray.cellX(die.index)
                y: tray.cellY(die.index)
                width: tray.tileSide
                height: tray.tileSide
                letter: root.letterOf(die.index)
                accessibleName: die.status === "startHint" ? die.letter + ", " + LagoonPlayWording.startHere
                              : die.status === "secondHint" ? die.letter + ", " + LagoonPlayWording.thenThis
                                + (die.order > 2 ? " (" + die.order + ")" : "")
                              : LagoonPlayWording.tileName(die.letter, die.place + 1)
                z: die.status === "selected" || die.status === "found" ? 1 : 0

                Accessible.role: root.interactive ? Accessible.Button : Accessible.StaticText
                Accessible.onPressAction: {
                    if (root.interactive)
                        root.goal.tapTile(die.index);
                }

                onLanded: {
                    if (!root.falling)
                        return;
                    root.landedCount += 1;
                    if (root.landedCount >= tiles.count)
                        settleTimer.restart();
                }

                // The keyboard's place on the board.
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -(LagoonTheme.focusWidth + LagoonTheme.focusGap)
                    radius: die.radius + LagoonTheme.focusWidth + LagoonTheme.focusGap
                    color: "transparent"
                    border.width: LagoonTheme.focusWidth
                    border.color: LagoonTheme.focusOnGround
                    visible: root.interactive && root.activeFocus && root.keyboardUsed
                             && root.focusIndex === die.index
                }
            }
        }
    }

    MouseArea {
        id: pointer
        // A little beyond the tray, so a finger that strays is still on the board.
        anchors.fill: parent
        anchors.margins: -LagoonTheme.space3
        enabled: root.interactive
        preventStealing: true

        function inBoard(mouse) {
            return Qt.point(mouse.x - LagoonTheme.space3, mouse.y - LagoonTheme.space3);
        }

        onPressed: mouse => {
            root.keyboardUsed = false;
            root.forceActiveFocus();
            const p = pointer.inBoard(mouse);
            root.finger = p;
            root.goal.pressAt(p.x - tray.padding, p.y - tray.padding);
        }
        onPositionChanged: mouse => {
            const p = pointer.inBoard(mouse);
            root.finger = p;
            root.goal.moveTo(p.x - tray.padding, p.y - tray.padding);
        }
        onReleased: mouse => {
            const p = pointer.inBoard(mouse);
            const inside = pointer.contains(Qt.point(mouse.x, mouse.y));
            root.goal.releaseAt(p.x - tray.padding, p.y - tray.padding, inside);
        }
        onCanceled: root.goal.clearPath()
    }

    Keys.onPressed: event => {
        if (!root.interactive || root.count === 0)
            return;
        const row = Math.floor(root.focusIndex / root.columns);
        const column = root.focusIndex % root.columns;
        const rows = Math.ceil(root.count / root.columns);
        let used = true;
        switch (event.key) {
        case Qt.Key_Left:
            root.focusIndex = row * root.columns + Math.max(0, column - 1);
            break;
        case Qt.Key_Right:
            root.focusIndex = row * root.columns + Math.min(root.columns - 1, column + 1);
            break;
        case Qt.Key_Up:
            root.focusIndex = Math.max(0, row - 1) * root.columns + column;
            break;
        case Qt.Key_Down:
            root.focusIndex = Math.min(rows - 1, row + 1) * root.columns + column;
            break;
        // A key that is held is one press: repeated, it would tap the tile again and hand the
        // path in.
        case Qt.Key_Space:
            if (!event.isAutoRepeat)
                root.goal.tapTile(root.focusIndex);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (!event.isAutoRepeat)
                root.goal.done();
            break;
        case Qt.Key_Backspace:
            root.goal.removeLast();
            break;
        case Qt.Key_Escape:
            used = root.goal.path.length > 0;
            if (used)
                root.goal.clearPath();
            break;
        default:
            used = false;
        }
        if (used) {
            root.keyboardUsed = true;
            event.accepted = true;
        }
    }
}
