// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// scan.check in Lagoon (CheckScreen.qml's behaviour): the replica of the real board with the
// reader's doubtful tiles ringed, the board size, Turn for a camera board, one sentence of guidance,
// the secondary action and "Start playing". Nothing is solved until "Start playing":
// ScanModel::confirm() is the only way from the draft to a Board.
//
// Upright, the board is above the panel and the two actions are side by side at the bottom. On its
// side, the board takes the height on the leading side and the panel and actions stand beside it.
// The actions never scroll out of view; the panel scrolls where the window is too short for it.
// The letter picker and the question about ringed tiles are the scan screen's sheets.
FocusScope {
    id: root

    required property ScanModel scan
    required property AssistModel assist

    signal playRequested

    // The tile the picker opened for, or -1.
    property int picked: -1
    // "noGame" after a press that the assistant could not start, or "".
    property string problem: ""
    // Whether the question about ringed tiles is open.
    property bool askingRinged: false

    readonly property int boardRows: root.scan.rows
    readonly property int boardColumns: root.scan.columns
    readonly property bool ready: root.boardRows > 0 && root.boardColumns > 0
    readonly property bool blank: root.scan.letters.every(letters => letters === "")
    readonly property bool wide: width > height
    // A phone on its side.
    readonly property bool shortWindow: wide && height < 480
    readonly property bool compact: LagoonTheme.isCompact(Math.min(width, height + 150))
    readonly property real edge: compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property bool mirrored: LayoutMirroring.enabled
    // The middle of the confirm button, for a right-to-left check.
    readonly property real yesPlayX: actions.x + startButton.x + startButton.width / 2

    // Where the actions are when they are under the board. Said here, and not read from them, so
    // that the panel's size and theirs do not depend on each other.
    readonly property real actionsUnder: height - actions.height - (compact ? LagoonTheme.space3 : edge)

    // The column beside the board.
    readonly property real sideWidth: Math.round(Math.min(420, Math.max(264, width * (shortWindow ? 0.5 : 0.34))))

    // The sizes offered (3 to 6), and the size the reader counted if it is none of them.
    readonly property var sizeOptions: {
        const sizes = root.scan.sizes.slice();
        if (root.scan.size > 0 && sizes.indexOf(root.scan.size) < 0) {
            sizes.push(root.scan.size);
        }
        sizes.sort((a, b) => a - b);
        return sizes.map(side => ({value: side, label: ScanWording.sizeLabel(side)}));
    }

    // The game draws square boards, 3 to 6 each way: a reading that came out another shape has to be
    // given a size (the size choice below) before it can be played.
    readonly property bool square: root.scan.rows === root.scan.columns

    // The one thing the grown-up most needs to know now.
    readonly property string guidance: {
        if (root.problem === "noGame") {
            return ScanWording.noGame;
        }
        if (!root.scan.draftFromCamera && root.blank) {
            return ScanWording.typedHint;
        }
        if (!root.square) {
            return ScanWording.notSquare;
        }
        if (root.scan.doubtful.length > 0) {
            return ScanWording.doubtfulHint;
        }
        if (!root.scan.complete) {
            return ScanWording.incomplete;
        }
        return root.scan.draftFromCamera ? "" : ScanWording.typedReady;
    }

    activeFocusOnTab: true

    Connections {
        target: root.scan

        function onDraftChanged() {
            root.problem = "";
        }
    }

    function play() {
        root.problem = "";
        if (!root.scan.confirm()) {
            return;
        }
        if (!root.assist.begin(root.scan.rows, root.scan.columns, root.scan.letters)) {
            root.problem = "noGame";
            return;
        }
        root.playRequested();
    }

    // With ringed tiles left, ask first.
    function requestPlay() {
        if (!root.scan.complete || !root.square) {
            return;
        }
        if (root.scan.doubtful.length > 0) {
            root.askingRinged = true;
            return;
        }
        root.play();
    }

    // A typed board starts over as a fresh empty grid; a camera board goes back to the frame.
    function secondaryAction() {
        if (root.scan.draftFromCamera) {
            root.scan.readAgain();
        } else {
            root.scan.typeBoard();
        }
    }

    // --- the board ---------------------------------------------------------------
    Item {
        id: boardArea
        objectName: "boardArea"
        x: root.wide ? (root.mirrored ? root.width - width - root.edge : root.edge) : root.edge
        y: LagoonTheme.space2
        width: root.wide ? root.width - root.sideWidth - 3 * root.edge : root.width - 2 * root.edge
        height: root.wide ? root.height - y - root.edge : panelBox.y - y - (root.compact ? 12 : 20)

        ScanLagoonTray {
            id: tray
            visible: root.ready
            anchors.centerIn: parent
            rows: root.boardRows
            columns: root.boardColumns
            maxWidth: Math.min(parent.width, root.wide ? 800 : 580)
            // The lip hangs below the tray.
            maxHeight: parent.height - 7

            Repeater {
                model: root.scan.tiles

                Item {
                    id: cell
                    required property int index
                    required property var modelData

                    readonly property int row: Math.floor(cell.index / Math.max(root.boardColumns, 1))
                    readonly property int column: cell.index % Math.max(root.boardColumns, 1)

                    x: tray.cellX(cell.index)
                    y: tray.cellY(cell.index)
                    width: tray.tileSide
                    height: tray.tileSide
                    activeFocusOnTab: true

                    LetterTile {
                        anchors.fill: parent
                        letter: cell.modelData.letters === "QU" ? "Qu" : cell.modelData.letters
                        status: cell.modelData.doubtful ? "doubtful" : press.pressed ? "pressed" : "idle"
                        Accessible.ignored: true
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -(LagoonTheme.focusWidth + 1)
                        radius: parent.width * LagoonTheme.tileRadiusShare + LagoonTheme.focusWidth
                        color: "transparent"
                        border.width: LagoonTheme.focusWidth
                        border.color: LagoonTheme.focusOnGround
                        visible: cell.activeFocus
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                                || event.key === Qt.Key_Space) {
                            root.picked = cell.index;
                            event.accepted = true;
                        }
                    }

                    Accessible.role: Accessible.Button
                    Accessible.name: cell.modelData.doubtful
                                     ? ScanWording.doubtfulTileName(cell.modelData.letters, cell.row + 1, cell.column + 1)
                                     : ScanWording.tileName(cell.modelData.letters, cell.row + 1, cell.column + 1)
                    Accessible.focusable: true
                    Accessible.onPressAction: root.picked = cell.index

                    MouseArea {
                        id: press
                        anchors.fill: parent
                        onClicked: root.picked = cell.index
                    }
                }
            }
        }

        // No grid to show.
        LagoonLabel {
            visible: !root.ready
            anchors.fill: parent
            role: "body"
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            color: LagoonTheme.groundInk
            text: ScanWording.readAgainMessage
        }
    }

    // --- the panel: size, turn, what to know ---------------------------------------
    LagoonPanel {
        id: panelBox
        objectName: "checkPanel"
        compact: root.compact || root.shortWindow
        padding: root.shortWindow ? LagoonTheme.space2 : root.compact ? LagoonTheme.space3 : LagoonTheme.space5

        readonly property real wanted: panelColumn.implicitHeight + 2 * padding
        // Beside the board: what is left above the actions. Under it: what leaves the board a
        // tile's 48 to touch.
        readonly property real boardLeast: Math.max(root.boardRows, 3) * 56 + 16
        readonly property real most: root.wide ? root.height - actions.height - 3 * LagoonTheme.space3
                                               : Math.max(96, root.actionsUnder - boardLeast - 40)

        x: root.wide ? (root.mirrored ? root.edge : root.width - width - root.edge) : root.edge
        y: root.wide ? Math.max(LagoonTheme.space2, (root.height - height - actions.height - 24) / 2)
                     : root.actionsUnder - height - (root.compact ? 16 : 24)
        width: root.wide ? root.sideWidth : root.width - 2 * root.edge
        height: Math.min(wanted, most)

        Flickable {
            id: panelScroll
            anchors.fill: parent
            anchors.margins: -5
            contentWidth: width
            contentHeight: panelColumn.implicitHeight + 10
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            interactive: contentHeight > height + 0.5

            ColumnLayout {
                id: panelColumn
                x: 5
                y: 5
                width: panelScroll.width - 10
                spacing: root.shortWindow ? LagoonTheme.space2 : LagoonTheme.space3

                // The board's name, and Turn: on the name's far side upright, under the sizes in
                // the narrow column beside the board.
                GridLayout {
                    Layout.fillWidth: true
                    columns: 1
                    rowSpacing: panelColumn.spacing

                    RowLayout {
                        Layout.row: 0
                        Layout.fillWidth: true
                        spacing: LagoonTheme.space2
                        visible: !root.shortWindow || topTurn.visible

                        LagoonLabel {
                            Layout.fillWidth: true
                            visible: !root.shortWindow
                            role: "heading"
                            compact: root.compact
                            text: ScanWording.boardSize
                            wrapMode: Text.WordWrap
                        }
                        ScanLagoonButton {
                            id: topTurn
                            Layout.alignment: Qt.AlignRight
                            Layout.maximumWidth: panelColumn.width * (root.shortWindow ? 1 : 0.6)
                            Layout.fillWidth: root.shortWindow
                            visible: root.scan.draftFromCamera && !root.wide
                            target: "grownUp"
                            onLight: true
                            glyph: "turn"
                            text: ScanWording.turn
                            onClicked: root.scan.turn()
                        }
                    }

                    ScanLagoonSizeChoice {
                        Layout.row: 1
                        Layout.fillWidth: true
                        options: root.sizeOptions
                        current: root.square ? root.scan.size : 0
                        onChosen: value => root.scan.resize(value, value)
                    }

                    ScanLagoonButton {
                        Layout.row: 2
                        Layout.fillWidth: true
                        Layout.bottomMargin: 4
                        visible: root.scan.draftFromCamera && root.wide
                        target: "grownUp"
                        onLight: true
                        glyph: "turn"
                        text: ScanWording.turn
                        onClicked: root.scan.turn()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: LagoonTheme.space3
                    visible: root.guidance !== ""

                    Rectangle {
                        Layout.preferredWidth: root.compact ? 28 : 36
                        Layout.preferredHeight: Layout.preferredWidth
                        Layout.alignment: Qt.AlignVCenter
                        visible: root.scan.doubtful.length > 0 && root.problem === ""
                        radius: width / 2
                        color: LagoonTheme.selected

                        LagoonIcon {
                            anchors.centerIn: parent
                            name: "question"
                            size: parent.width * 0.7
                            color: LagoonTheme.selectedInk
                        }
                    }
                    LagoonLabel {
                        id: guide
                        objectName: "guidance"
                        Layout.fillWidth: true
                        role: root.compact || root.shortWindow ? "caption" : "body"
                        wrapMode: Text.WordWrap
                        text: root.guidance
                    }
                }
            }
        }
    }

    // --- the actions ---------------------------------------------------------------
    // Beside the board: Start playing over the secondary. Under it: the secondary, then Start
    // playing, on one line. A phone on its side puts them on one line too.
    Item {
        id: actions
        readonly property bool stacked: root.wide && !root.shortWindow
        readonly property real gap: LagoonTheme.space3

        width: root.wide ? root.sideWidth : root.width - 2 * root.edge
        height: stacked ? startButton.height + gap + againButton.height + 6
                        : Math.max(startButton.height, againButton.height) + 6
        x: root.wide ? (root.mirrored ? root.edge : root.width - width - root.edge) : root.edge
        y: root.wide ? Math.min(root.height - height - LagoonTheme.space3,
                                panelBox.y + panelBox.height + 24)
                     : root.actionsUnder
        LayoutMirroring.enabled: false

        ScanLagoonButton {
            id: againButton
            kind: "secondary"
            target: "child"
            compact: root.compact || root.shortWindow
            glyph: "retry"
            text: root.scan.draftFromCamera ? ScanWording.scanAgain : ScanWording.startOver
            width: actions.stacked ? actions.width
                                   : Math.min(implicitWidth, Math.floor(actions.width * 0.45))
            height: Math.max(implicitHeight, actions.stacked ? 0 : root.compact || root.shortWindow ? 64 : 0)
            x: actions.stacked || !root.mirrored ? 0 : actions.width - width
            y: actions.stacked ? startButton.height + actions.gap
                               : (startButton.height - height) / 2
            onClicked: root.secondaryAction()
        }
        ScanLagoonButton {
            id: startButton
            kind: "primary"
            target: "main"
            compact: root.compact || root.shortWindow
            glyph: "check"
            text: ScanWording.startPlaying
            enabled: root.scan.complete && root.square
            width: actions.stacked ? actions.width : actions.width - againButton.width - actions.gap
            x: actions.stacked || root.mirrored ? 0 : againButton.width + actions.gap
            onClicked: root.requestPlay()
        }
    }
}
