// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell.Lagoon

// The real board on the screen, in Lagoon (AssistBoard.qml's behaviour): the tiles as they were
// confirmed, the word being traced with its ribbon under them, the tile the help lights, and what a
// word handed in did to its tiles (docs/design/lagoon/motion.md):
//
//   a word        its tiles turn mint with a check, hop, and fade back
//   not a word    a dashed ring, a cross and a wiggle
//   a word again  nothing here; its place in the list wiggles
//   a real word that does not count here ("tick")   no mark
//
// The touch logic is the model's (PathTracer): this item forwards the first pointer and draws what
// the model says. It never mirrors.
Item {
    id: root

    required property AssistModel assist
    property real maxWidth: 560
    property real maxHeight: 560

    readonly property int rows: root.assist.rows
    readonly property int columns: root.assist.columns
    readonly property real tile: tray.tileSide
    readonly property real gap: tray.gap
    // The span of the tiles, from the first one's corner.
    readonly property real side: root.columns > 0 ? root.columns * tile + (root.columns - 1) * gap : 0
    readonly property real tall: root.rows > 0 ? root.rows * tile + (root.rows - 1) * gap : 0
    // The slack around the tiles in which a finger still counts as on the board.
    readonly property real slack: Math.max(LagoonTheme.targetChild * 0.35, root.tile * 0.35)
    // Where the finger is, in this item's coordinates, while it is down.
    readonly property point finger: Qt.point(pointer.mouseX + pointer.x, pointer.mouseY + pointer.y)
    readonly property bool touched: pointer.pressed

    // The tiles of the word just handed in, and what they show: "found", "wrong" or "".
    property var markedPath: []
    property string markKind: ""
    // Each marked tile's place in its word, set before the mark, for the hops to follow.
    property var markOrder: []

    property int focusIndex: 0
    property bool keyboardUsed: false

    width: tray.width
    height: tray.height

    activeFocusOnTab: true
    Accessible.role: Accessible.Table
    Accessible.name: ScanWording.board

    LayoutMirroring.enabled: false
    LayoutMirroring.childrenInherit: true

    function tileX(index) {
        return tray.cellX(index) - tray.padding;
    }
    function tileItem(index) {
        return cells.itemAt(index);
    }
    function relayout() {
        if (root.rows > 0) {
            root.assist.setGeometry(root.tile, root.gap);
        }
    }

    function clearMark() {
        markTimer.stop();
        root.markKind = "";
        root.markedPath = [];
    }

    function mark(kind, path) {
        root.clearMark();
        root.markOrder = path;
        root.markedPath = path;
        root.markKind = kind;
        if (kind === "found") {
            markTimer.interval = LagoonTheme.ms(LagoonTheme.found.up + LagoonTheme.found.down + LagoonTheme.found.hold
                                                + (path.length - 1) * LagoonTheme.found.stagger,
                                                LagoonTheme.reduced.markHold);
        } else {
            markTimer.interval = LagoonTheme.ms(LagoonTheme.wrong.wiggle + LagoonTheme.wrong.hold,
                                                LagoonTheme.reduced.markHold);
        }
        markTimer.start();
    }

    onTileChanged: root.relayout()
    onGapChanged: root.relayout()
    Component.onCompleted: root.relayout()

    Timer {
        id: markTimer
        onTriggered: root.clearMark()
    }

    Connections {
        target: root.assist

        function onTraced(kind, path, word, tier, stars, again) {
            if (kind === "word" && !again) {
                root.mark("found", path);
            } else if (kind === "fade") {
                root.mark("wrong", path);
            }
        }
        // The next word begins at once; the last one's mark gives way.
        function onPathChanged() {
            if (root.assist.path.length > 0 && root.markKind !== "") {
                root.clearMark();
            }
        }
        function onBoardChanged() {
            root.clearMark();
            root.focusIndex = 0;
            root.relayout();
        }
    }

    ScanLagoonTray {
        id: tray
        rows: root.rows
        columns: root.columns
        maxWidth: root.maxWidth
        maxHeight: root.maxHeight
        path: root.assist.path

        Repeater {
            id: cells
            model: root.assist.tiles

            Item {
                id: cell
                required property int index
                required property string modelData

                readonly property int place: root.assist.path.indexOf(cell.index)
                readonly property string status: cell.place >= 0 ? "selected"
                    : root.markKind !== "" && root.markedPath.indexOf(cell.index) >= 0 ? root.markKind
                    : root.assist.litTile === cell.index ? "startHint" : "idle"

                x: tray.cellX(cell.index)
                y: tray.cellY(cell.index)
                width: tray.tileSide
                height: tray.tileSide
                z: cell.status === "idle" ? 0 : 1

                LetterTile {
                    objectName: "assistTile"
                    anchors.fill: parent
                    letter: cell.modelData === "QU" ? "Qu" : cell.modelData
                    order: cell.place + 1
                    staggerIndex: Math.max(0, root.markOrder.indexOf(cell.index))
                    status: cell.status
                    Accessible.ignored: true
                }

                // "A, row 2, column 3": named by its letter and its place.
                Accessible.role: Accessible.Button
                Accessible.name: ScanWording.tileName(
                    cell.modelData, Math.floor(cell.index / Math.max(root.columns, 1)) + 1,
                    cell.index % Math.max(root.columns, 1) + 1)
                    + (cell.status === "startHint" ? ", " + ScanWording.startHere : "")
                Accessible.checked: cell.place >= 0
                Accessible.onPressAction: root.assist.tapTile(cell.index)
            }
        }

        // The tile the keyboard is on.
        Rectangle {
            readonly property real out: LagoonTheme.focusWidth + 2
            z: 2
            visible: root.activeFocus && root.keyboardUsed && root.focusIndex >= 0
                     && root.focusIndex < root.assist.tiles.length
            x: tray.cellX(Math.max(0, root.focusIndex)) - out
            y: tray.cellY(Math.max(0, root.focusIndex)) - out
            width: tray.tileSide + 2 * out
            height: width
            radius: tray.tileSide * LagoonTheme.tileRadiusShare + out
            color: "transparent"
            border.width: LagoonTheme.focusWidth
            border.color: LagoonTheme.focusOnGround
        }
    }

    // Only the first touch draws: a MouseArea receives the events synthesised from the first touch
    // point, so a second finger or a resting palm is ignored.
    MouseArea {
        id: pointer
        x: tray.padding - root.slack
        y: tray.padding - root.slack
        width: root.side + 2 * root.slack
        height: root.tall + 2 * root.slack
        enabled: root.rows > 0
        preventStealing: true

        // From the first tile's corner, which is what the model measures from.
        function local(mouseX, mouseY) {
            return Qt.point(mouseX - root.slack, mouseY - root.slack);
        }
        function over(mouseX, mouseY) {
            const p = local(mouseX, mouseY);
            const s = root.slack;
            return p.x >= -s && p.y >= -s && p.x <= root.side + s && p.y <= root.tall + s;
        }

        onPressed: mouse => {
            root.keyboardUsed = false;
            root.forceActiveFocus();
            const p = pointer.local(mouse.x, mouse.y);
            root.assist.pressAt(p.x, p.y);
        }
        onPositionChanged: mouse => {
            const p = pointer.local(mouse.x, mouse.y);
            root.assist.moveTo(p.x, p.y);
        }
        onReleased: mouse => {
            const p = pointer.local(mouse.x, mouse.y);
            root.assist.releaseAt(p.x, p.y, pointer.over(mouse.x, mouse.y));
        }
        onCanceled: root.assist.clearPath()
    }

    Keys.onPressed: event => {
        if (root.rows === 0) {
            return;
        }
        root.keyboardUsed = true;
        const row = Math.floor(root.focusIndex / Math.max(root.columns, 1));
        const column = root.focusIndex % Math.max(root.columns, 1);
        switch (event.key) {
        case Qt.Key_Left:
            root.focusIndex = row * root.columns + Math.max(0, column - 1);
            event.accepted = true;
            break;
        case Qt.Key_Right:
            root.focusIndex = row * root.columns + Math.min(root.columns - 1, column + 1);
            event.accepted = true;
            break;
        case Qt.Key_Up:
            root.focusIndex = Math.max(0, row - 1) * root.columns + column;
            event.accepted = true;
            break;
        case Qt.Key_Down:
            root.focusIndex = Math.min(root.rows - 1, row + 1) * root.columns + column;
            event.accepted = true;
            break;
        case Qt.Key_Space:
            root.assist.tapTile(root.focusIndex);
            event.accepted = true;
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.assist.done();
            event.accepted = true;
            break;
        case Qt.Key_Backspace:
            root.assist.removeLast();
            event.accepted = true;
            break;
        case Qt.Key_Escape:
            if (root.assist.path.length > 0) {
                root.assist.clearPath();
                event.accepted = true;
            }
            break;
        default:
            break;
        }
    }
}
