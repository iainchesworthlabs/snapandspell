// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// Home in Lagoon (docs/design/lagoon/DESIGN.md, section 10): one big Play card with Pip for the child,
// My jewels and the earlier boards one press away, and the real board marked for grown-ups. It takes the
// place of Home.qml with the same `controller` and the same four signals.
//
// Upright, the cards are a column (My jewels and Earlier boards side by side on a tablet); on its side
// the Play card has the leading side and the others a column beside it. A page taller than the window
// (a large text size, a very small window) scrolls, with Play near the top.
FocusScope {
    id: root

    required property var controller
    // A GoalModel, for the level the grown-up chose and the board size. Null shows neither.
    property var goal: null
    property bool showSizeChoice: true
    // False where the window draws the water itself, behind the safe area too.
    property bool showBackground: true
    // False where whoever shows the page brings it on (the window's own screen transition).
    property bool entersItself: true
    // How long Pip says hello before settling into the idle breathing; a test shortens it.
    property int greetHold: 2400

    signal soloRequested
    signal parentRequested
    signal collectionRequested
    signal boardsRequested

    // A phone held upright.
    readonly property bool compact: LagoonTheme.isCompact(width) && height >= width
    // A short window: a phone on its side.
    readonly property bool low: height < 520 && width > height
    readonly property bool sideBySide: width > height && width >= 640
    // On its side but lower than the design's tablet and desktop: the column beside Play packs closer.
    readonly property bool snug: sideBySide && !low && height < 700
    readonly property bool small: compact || low

    readonly property real edge: small ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property real gap: low ? LagoonTheme.space2
                              : compact ? (LagoonTheme.textScale > 1 ? LagoonTheme.space2 : LagoonTheme.space3)
                              : sideBySide ? 18 : 20
    // In a window far wider than the design the content keeps its width and sits in the middle.
    readonly property real contentWidth: Math.min(width - 2 * edge, sideBySide ? 1400 : 900)
    readonly property real margin: (width - contentWidth) / 2

    property real arrived: 0
    property bool greeting: true
    readonly property bool entering: entrance.running
    // How far the page still has to slide in from the trailing edge. Reduced motion only fades.
    readonly property real slide: LagoonTheme.reducedMotion ? 0
                                  : (1 - arrived) * LagoonTheme.screen.slide * (LagoonTheme.rightToLeft ? -1 : 1)

    LayoutMirroring.enabled: LagoonTheme.rightToLeft
    LayoutMirroring.childrenInherit: true

    Component.onCompleted: {
        // The keyboard starts on Play. Said here, once the button is inside the scroller's focus scope:
        // `focus: true` on the button itself is dropped while the card is being put together.
        playCard.playButton.focus = true;
        if (root.entersItself)
            entrance.start();
        else
            root.arrived = 1;
    }

    NumberAnimation {
        id: entrance
        target: root
        property: "arrived"
        from: 0
        to: 1
        duration: LagoonTheme.ms(LagoonTheme.screen.enter, LagoonTheme.reduced.screenFade)
        easing.type: LagoonTheme.curve.out.type
    }

    Timer {
        interval: root.greetHold
        running: true
        onTriggered: root.greeting = false
    }

    // Any touch wakes Pip. A passive grab: the press still reaches what is under it.
    PointHandler {
        onActiveChanged: {
            if (active)
                playCard.scene.pip.touched();
        }
    }
    Keys.onPressed: event => {
        playCard.scene.pip.touched();
        event.accepted = false;
    }

    LagoonBackground {
        anchors.fill: parent
        visible: root.showBackground
    }

    Item {
        id: page
        objectName: "homePage"
        width: root.width
        height: root.height
        opacity: root.arrived
        transform: Translate { x: root.slide }

        // --- the top bar: the name of the game and the grown-ups' way in ------------
        Item {
            id: bar
            x: root.margin
            width: root.contentWidth
            height: Math.max(root.low ? 56 : root.compact ? 68 : 80, grownUps.height + LagoonTheme.space2)

            Row {
                id: wordmark
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.small ? LagoonTheme.space2 : LagoonTheme.space3

                LagoonJewel {
                    id: mark
                    anchors.verticalCenter: parent.verticalCenter
                    family: "animals"
                    size: root.small ? 30 : 44
                }
                LagoonLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    // Shrinks rather than runs into the button.
                    width: Math.min(implicitWidth,
                                    bar.width - mark.width - wordmark.spacing - grownUps.width - LagoonTheme.space3)
                    // No taller than the bar: at the largest text on a phone on its side the name is
                    // drawn smaller rather than out of the window.
                    height: bar.height
                    verticalAlignment: Text.AlignVCenter
                    role: "title"
                    compact: root.small
                    text: LagoonHomeWording.gameName
                    color: LagoonTheme.groundInk
                    // The name is English in every language, and keeps its own face.
                    font.family: "Fredoka"
                    font.weight: 700
                    fontSizeMode: Text.Fit
                    minimumPixelSize: LagoonTheme.minTextSize
                    style: Text.Raised
                    styleColor: LagoonTheme.alpha(LagoonTheme.shadow, LagoonTheme.buttonLipOpacity)
                    LayoutMirroring.enabled: false
                    horizontalAlignment: Text.AlignLeft
                }
            }

            // In a short window there is no line for the level in the Play card: it goes in the bar.
            HomeLevelChip {
                objectName: "homeLevelInBar"
                anchors.right: grownUps.left
                anchors.rightMargin: LagoonTheme.space3
                anchors.verticalCenter: parent.verticalCenter
                visible: root.low && playCard.hasGoal
                level: playCard.hasGoal ? root.goal.level : "starter"
                compact: true
            }

            LagoonButton {
                id: grownUps
                objectName: "homeGrownUps"
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                kind: "quiet"
                target: "grownUp"
                width: root.small ? LagoonTheme.targetChild : implicitWidth
                height: implicitHeight
                iconName: "person"
                text: root.small ? "" : LagoonHomeWording.forGrownUps
                accessibleName: LagoonHomeWording.forGrownUps
                onClicked: root.parentRequested()
            }
        }

        // --- the cards --------------------------------------------------------------
        Flickable {
            id: scroller
            objectName: "homeScroller"
            focus: true
            anchors.top: bar.bottom
            anchors.bottom: parent.bottom
            width: parent.width
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            contentWidth: width
            contentHeight: Math.max(height, cards.wanted)

            Item {
                id: cards

                x: root.margin
                width: root.contentWidth
                height: scroller.contentHeight

                readonly property real headRoom: LagoonTheme.space1
                readonly property real tailRoom: root.low ? LagoonTheme.space3 : LagoonTheme.space4
                readonly property real footRoom: root.low ? 0 : foot.implicitHeight + root.gap
                readonly property real room: height - headRoom - tailRoom - footRoom

                readonly property real sideWidth: Math.max(root.low ? 260 : 300,
                                                           Math.min(350, width * 0.31))
                readonly property real playWidth: root.sideBySide ? width - sideWidth - root.edge : width
                readonly property real halfWidth: (width - root.gap) / 2
                // Under the Play card, upright: the two links (side by side on a tablet) and the grown-ups'.
                readonly property real linksHeight: root.compact
                    ? jewelsLink.implicitHeight + root.gap + boardsLink.implicitHeight
                    : Math.max(jewelsLink.implicitHeight, boardsLink.implicitHeight)
                readonly property real underPlay: linksHeight + grown.implicitHeight + 2 * root.gap
                // The column beside it, on its side.
                readonly property real sideMinimum: jewelsLink.implicitHeight + boardsLink.implicitHeight
                                                    + grown.implicitHeight + 2 * root.gap
                // The least height of the page; the Play card takes whatever more there is.
                readonly property real wanted: headRoom + tailRoom + footRoom
                    + (root.sideBySide ? Math.max(playCard.minimumHeight, sideMinimum)
                                       : playCard.minimumHeight + root.gap + underPlay)
                // On its side the Play card keeps to the window even when the column beside it is longer and
                // the page scrolls, so that Play stays in view.
                readonly property real playHeight: root.sideBySide
                    ? Math.max(playCard.minimumHeight, scroller.height - headRoom - tailRoom - footRoom)
                    : room - underPlay - root.gap
                // The two links share what the grown-ups' card leaves of the side column.
                readonly property real spare: Math.max(0, room - sideMinimum)

                // A place measured from the leading edge, as the x it is on the screen.
                function leading(at, itemWidth) {
                    return LagoonTheme.rightToLeft ? cards.width - at - itemWidth : at;
                }

                HomePlayCard {
                    id: playCard
                    objectName: "homePlayCard"
                    x: cards.leading(0, width)
                    y: cards.headRoom
                    width: cards.playWidth
                    height: cards.playHeight
                    compact: root.compact
                    low: root.low
                    pipWanted: root.compact ? (LagoonTheme.textScale > 1 ? 64 : 96)
                             : root.sideBySide || LagoonTheme.textScale > 1 ? 150 : 190
                    greeting: root.greeting
                    goal: root.goal
                    showSizeChoice: root.showSizeChoice
                    onPlayRequested: root.soloRequested()
                }

                HomeLinkCard {
                    id: jewelsLink
                    objectName: "homeJewels"
                    x: cards.leading(root.sideBySide ? cards.playWidth + root.edge : 0, width)
                    y: root.sideBySide ? cards.headRoom : playCard.y + playCard.height + root.gap
                    width: root.sideBySide ? cards.sideWidth : root.compact ? cards.width : cards.halfWidth
                    height: root.sideBySide ? implicitHeight + cards.spare / 2
                          : root.compact ? implicitHeight : cards.linksHeight
                    compact: root.compact
                    low: root.low
                    stacked: root.sideBySide && !root.snug
                    title: LagoonHomeWording.myJewels
                    // Longer names need the width of a fourth jewel.
                    families: ["animals", "food", "home", "nature"].slice(
                                  0, root.small || root.snug || LagoonTheme.language !== "en"
                                     || LagoonTheme.textScale > 1 ? 3 : 4)
                    onClicked: root.collectionRequested()
                }

                HomeLinkCard {
                    id: boardsLink
                    objectName: "homeBoards"
                    x: cards.leading(root.sideBySide ? cards.playWidth + root.edge
                                     : root.compact ? 0 : cards.halfWidth + root.gap, width)
                    y: root.sideBySide || root.compact ? jewelsLink.y + jewelsLink.height + root.gap : jewelsLink.y
                    width: jewelsLink.width
                    height: root.sideBySide ? implicitHeight + cards.spare / 2
                          : root.compact ? implicitHeight : cards.linksHeight
                    compact: root.compact
                    low: root.low
                    stacked: root.sideBySide && !root.snug
                    title: LagoonHomeWording.earlierBoards
                    iconName: "boards"
                    onClicked: root.boardsRequested()
                }

                HomeGrownCard {
                    id: grown
                    objectName: "homeRealBoard"
                    x: cards.leading(root.sideBySide ? cards.playWidth + root.edge : 0, width)
                    y: boardsLink.y + boardsLink.height + root.gap
                    width: root.sideBySide ? cards.sideWidth : cards.width
                    height: implicitHeight
                    compact: root.compact
                    low: root.low
                    stacked: root.sideBySide
                    snug: root.snug
                    onClicked: root.parentRequested()
                }

                LagoonLabel {
                    id: foot
                    visible: !root.low
                    y: cards.height - cards.tailRoom - height
                    width: cards.width
                    role: "caption"
                    text: LagoonHomeWording.stays
                    color: LagoonTheme.groundInk
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
