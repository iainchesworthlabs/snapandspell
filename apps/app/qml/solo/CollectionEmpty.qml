// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell.Lagoon

// A first visit (docs/design/lagoon/screens/jewels-empty): Pip invites a first game, a socket waits for
// each family and the bonus star, and Play is the one main action. Play stays at the foot of the screen;
// in a window too short for the rest, the rest scrolls above it.
Item {
    id: root

    property bool compact: false

    signal playRequested

    readonly property bool wide: width > height
    readonly property bool short_: height < 520
    readonly property real edge: compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property real columnWidth: Math.min(width - 2 * edge, wide ? 800 : 640)
    readonly property var families: ["animals", "food", "home", "clothes", "body", "nature", "transport",
                                     "family", "colors", "shapes", "bonus"]
    readonly property real pipSide: short_ ? 96 : compact ? 150 : wide ? 170 : 200

    Flickable {
        id: page
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: play.top
        anchors.bottomMargin: LagoonTheme.space3
        contentWidth: width
        contentHeight: Math.max(height, hello.height + card.height + 3 * LagoonTheme.space4)
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        // The room left over, shared above, between and below.
        readonly property real gap: Math.max(LagoonTheme.space4, (contentHeight - hello.height - card.height) / 3)

        // Pip and the bubble: the bubble above Pip upright, beside Pip on a wide screen.
        Item {
            id: hello

            readonly property bool beside: root.wide

            y: page.gap
            x: (page.width - width) / 2
            width: beside ? pip.width + LagoonTheme.space5 + bubble.width : Math.max(pip.width, bubble.width)
            height: beside ? Math.max(pip.height, bubble.height) : bubble.height + LagoonTheme.space5 + pip.height

            Pip {
                id: pip
                size: root.pipSide
                speaks: true
                onPressed: bubble.again()
                x: !hello.beside ? (hello.width - width) / 2 : LagoonTheme.rightToLeft ? hello.width - width : 0
                y: hello.height - height
                pose: "idle"
            }
            SpeechBubble {
                id: bubble
                objectName: "collectionHello"
                x: !hello.beside ? (hello.width - width) / 2 : LagoonTheme.rightToLeft ? 0 : hello.width - width
                y: hello.beside ? (hello.height - height) / 2 : 0
                tail: hello.beside ? "start" : "down"
                compact: root.compact || root.short_
                maximumWidth: hello.beside ? root.columnWidth - pip.width - LagoonTheme.space5 : root.columnWidth
                text: CollectionWording.hello
                voiced: true
            }
        }

        LagoonPanel {
            id: card

            y: hello.y + hello.height + page.gap
            x: (page.width - width) / 2
            width: root.columnWidth
            height: column.height + 2 * padding
            compact: root.compact

            Column {
                id: column
                width: parent.width
                spacing: root.compact ? LagoonTheme.space3 : LagoonTheme.space4

                LagoonLabel {
                    width: parent.width
                    role: "title"
                    compact: root.compact
                    text: CollectionWording.emptyTitle
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                }
                // One socket for each family and the bonus star. In one row where it fits.
                Flow {
                    id: sockets

                    readonly property real side: root.compact ? 40 : root.wide ? 54 : 60
                    readonly property real full: root.families.length * (side + spacing) - spacing
                    // Six to a row when they must wrap, as drawn.
                    readonly property real wrapped: 6 * (side + spacing) - spacing

                    anchors.horizontalCenter: parent.horizontalCenter
                    width: full <= parent.width ? full : Math.min(parent.width, wrapped)
                    spacing: root.compact ? LagoonTheme.space3 : 14
                    LayoutMirroring.enabled: false

                    Repeater {
                        model: root.families

                        CollectionJewel {
                            required property string modelData
                            objectName: "collectionEmptySocket"
                            family: modelData
                            size: sockets.side
                            empty: true
                        }
                    }
                }
                LagoonLabel {
                    width: parent.width
                    role: "body"
                    color: LagoonTheme.textSoft
                    text: CollectionWording.emptyBody
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }

    LagoonButton {
        id: play
        objectName: "collectionPlay"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.compact || root.short_ ? LagoonTheme.space3 : LagoonTheme.space6
        width: root.columnWidth
        kind: "primary"
        target: "main"
        compact: root.compact || root.short_
        iconName: "play"
        text: CollectionWording.play
        onClicked: root.playRequested()
    }
}
