// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell
import SnapAndSpell.Lagoon

// My jewels in Lagoon (docs/design/lagoon, screens `jewels` and `jewels-empty`): a shelf for each word
// family, the bonus stars, and no score anywhere. A touch on a word reads it aloud.
//
// The shelves come from `goals`, a GoalModel or anything with its `collection`, `collectionBonus`,
// `totalJewels` and `totalStars`. Words found before there were goal words are in the parent area's
// store (`controller.dashboard.vault`): those not on another shelf get one of their own, so nothing a
// child found disappears. This screen reads both and writes neither.
//
// LagoonJewelsScreen.qml is this with the application's GoalModel, and is what the window shows.
FocusScope {
    id: root

    required property var controller
    property var goals: null
    // False where the window draws the water itself, behind the safe area too.
    property bool showBackground: true

    signal closed
    signal playRequested
    // A word was touched. The screen has already asked for it to be spoken.
    signal readAloud(string word)

    LayoutMirroring.enabled: LagoonTheme.rightToLeft
    LayoutMirroring.childrenInherit: true

    readonly property bool compact: LagoonTheme.isCompact(width)
    readonly property real edge: compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property real barHeight: compact || height < 600 ? 68 : 80
    readonly property int columns: width < LagoonTheme.compactWidth ? 1 : width < 1000 ? 2 : 3
    readonly property real gap: columns === 1 ? LagoonTheme.space3 : height < 800 ? 10 : 14
    readonly property real gem: compact ? 44 : height >= 1000 ? 60 : height >= 800 ? 52 : 48

    // The shelves: {key, words}. Every family has one, in the library's order, whether or not anything is
    // on it; the shelf of words in no family (key "") and the earlier words appear once they hold one.
    readonly property var shelves: {
        const list = [];
        const known = {};
        const families = root.goals ? root.goals.collection : [];
        for (let i = 0; i < families.length; ++i) {
            const words = Array.from(families[i].words);
            words.forEach(word => known[word] = true);
            if (families[i].family !== "" || words.length > 0)
                list.push({key: families[i].family, words: words});
        }
        const bonus = root.goals ? Array.from(root.goals.collectionBonus) : [];
        bonus.forEach(word => known[word] = true);
        if (families.length > 0 || bonus.length > 0)
            list.push({key: "bonus", words: bonus});
        const dashboard = root.controller ? root.controller.dashboard : null;
        const vault = dashboard && dashboard.vault ? dashboard.vault : [];
        const earlier = [];
        for (let i = 0; i < vault.length; ++i) {
            const word = String(vault[i].word).toLowerCase();
            if (known[word] !== true) {
                known[word] = true;
                earlier.push(word);
            }
        }
        if (earlier.length > 0)
            list.push({key: "earlier", words: earlier});
        return list;
    }
    readonly property int totalJewels: root.goals ? root.goals.totalJewels : 0
    readonly property bool empty: !root.shelves.some(shelf => shelf.words.length > 0)

    // The words earned since the last visit, as "shelf/word" keys, and those whose arrival has been
    // played. A handful arrive one after another; any more are simply there.
    property var freshKeys: ({})
    property var arrivalOrder: []
    property var claimed: ({})
    readonly property int mostArrivals: 6

    function noteArrivals() {
        const keys = [];
        for (const shelf of root.shelves)
            for (const word of shelf.words)
                keys.push(shelf.key + "/" + word);
        const fresh = CollectionMemory.arrivals(keys).slice(0, root.mostArrivals);
        if (fresh.length === 0)
            return;
        const set = {};
        fresh.forEach(key => set[key] = true);
        root.claimed = {};
        root.arrivalOrder = fresh;
        root.freshKeys = set;
        Qt.callLater(root.showFirstArrival);
    }
    // The turn of a new jewel among the arrivals, or -1 if it has had it.
    function claimArrival(key) {
        const order = root.arrivalOrder.indexOf(key);
        if (order < 0 || root.claimed[key] === true)
            return -1;
        root.claimed[key] = true;
        return order;
    }
    // Scrolls to the first new jewel if it is off the screen.
    function showFirstArrival() {
        if (root.arrivalOrder.length === 0)
            return;
        const key = root.arrivalOrder[0];
        const slash = key.indexOf("/");
        const shelfKey = key.slice(0, slash);
        const word = key.slice(slash + 1);
        for (let i = 0; i < root.shelves.length; ++i) {
            if (root.shelves[i].key !== shelfKey)
                continue;
            const item = shelfRepeater.itemAt(i) as CollectionShelf;
            const at = root.shelves[i].words.indexOf(word);
            if (item === null || at < 0)
                return;
            root.reveal(item.y + item.rowTop(at), item.rowHeight);
            return;
        }
    }
    // Brings a stretch of the page, `top` to `top + size`, on to the screen.
    function reveal(top, size) {
        const margin = root.gap + edges.headRoom;
        let to = page.contentY;
        if (top - margin < page.contentY)
            to = top - margin;
        else if (top + size + root.gap > page.contentY + page.height)
            to = top + size + root.gap - page.height;
        to = Math.max(0, Math.min(to, page.contentHeight - page.height));
        if (to === page.contentY)
            return;
        scrollTo.stop();
        if (LagoonTheme.reducedMotion) {
            page.contentY = to;
        } else {
            scrollTo.to = to;
            scrollTo.start();
        }
    }
    function speak(word) {
        // The route every spoken word takes (Feedback.qml).
        Feedback.cue("speak", word);
        root.readAloud(word);
    }

    // Where everything on the page goes: the tally first, then the shelves, in one column on a phone and
    // in rows of two or three otherwise. Rows share the screen's height when they fit in it.
    readonly property var pageLayout: {
        const across = root.columns;
        const contentWidth = Math.min(page.width - 2 * root.edge, 1400);
        const left = Math.round((page.width - contentWidth) / 2);
        const cellWidth = Math.floor((contentWidth - (across - 1) * root.gap) / across);
        const natural = [root.compact ? Math.ceil(68 * Math.max(1, LagoonTheme.textScale))
                                      : Math.ceil(96 * Math.max(1, LagoonTheme.textScale))];
        const perRows = [0];
        for (const shelf of root.shelves) {
            let longest = 0;
            for (const word of shelf.words)
                longest = Math.max(longest, word.length);
            const perRow = metrics.perRowFor(cellWidth, longest);
            const placeWidth = Math.floor((cellWidth - 2 * metrics.sidePadding - (perRow - 1) * metrics.placeGap)
                                          / perRow);
            natural.push(metrics.heightFor(shelf.words.length, perRow, Math.min(root.gem, placeWidth - 8)));
            perRows.push(perRow);
        }
        const bands = Math.ceil(natural.length / across);
        const room = page.height - edges.headRoom - edges.footRoom - (bands - 1) * root.gap;
        const share = across > 1 && bands > 0 ? Math.min(200, Math.floor(room / bands)) : 0;
        const cells = [];
        let y = edges.headRoom;
        for (let band = 0; band < bands; ++band) {
            let tall = share;
            for (let i = band * across; i < Math.min(natural.length, (band + 1) * across); ++i)
                tall = Math.max(tall, natural[i]);
            for (let i = band * across; i < Math.min(natural.length, (band + 1) * across); ++i) {
                const column = i - band * across;
                // Right to left, the first of a row is on the right.
                const place = LagoonTheme.rightToLeft ? across - 1 - column : column;
                // The tally does not stretch down beside a shelf of many rows.
                const height = i === 0 && across > 1 ? Math.max(natural[0], share) : tall;
                cells.push({x: left + place * (cellWidth + root.gap), y: y, width: cellWidth, height: height,
                            perRow: perRows[i]});
            }
            y += tall + root.gap;
        }
        return {cells: cells, height: y - root.gap + edges.footRoom};
    }

    Component.onCompleted: {
        root.controller.refresh();
        root.noteArrivals();
        root.forceActiveFocus();
    }
    onShelvesChanged: {
        if (edges.ready)
            root.noteArrivals();
    }

    Keys.onEscapePressed: event => {
        root.closed();
        event.accepted = true;
    }
    Keys.onUpPressed: root.scrollBy(-LagoonTheme.targetPrimary)
    Keys.onDownPressed: root.scrollBy(LagoonTheme.targetPrimary)
    Keys.onPressed: event => {
        if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) {
            root.scrollBy(event.key === Qt.Key_PageUp ? -page.height * 0.8 : page.height * 0.8);
            event.accepted = true;
        }
    }
    function scrollBy(distance) {
        scrollTo.stop();
        page.contentY = Math.max(0, Math.min(page.contentY + distance, page.contentHeight - page.height));
    }

    QtObject {
        id: edges

        readonly property real headRoom: 4
        // Room under the last shelf for its lip.
        readonly property real footRoom: 16
        property bool ready: false
    }
    Timer {
        interval: 0
        running: true
        onTriggered: edges.ready = true
    }

    // A shelf that is never shown, for the sums the layout needs.
    CollectionShelf {
        id: metrics
        visible: false
        Accessible.ignored: true
    }

    LagoonBackground {
        anchors.fill: parent
        visible: root.showBackground
    }

    Item {
        id: bar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.barHeight

        LagoonButton {
            id: back
            objectName: "collectionBack"
            anchors.left: parent.left
            anchors.leftMargin: root.edge
            anchors.verticalCenter: parent.verticalCenter
            iconName: "back"
            accessibleName: CollectionWording.back
            onClicked: root.closed()
        }
        LagoonLabel {
            anchors.left: back.right
            anchors.leftMargin: LagoonTheme.space4
            anchors.right: parent.right
            anchors.rightMargin: root.edge
            anchors.verticalCenter: parent.verticalCenter
            // No taller than the bar: at the largest text on a phone on its side the title is drawn
            // smaller rather than out of the window.
            height: bar.height
            verticalAlignment: Text.AlignVCenter
            role: "title"
            compact: root.compact
            color: LagoonTheme.groundInk
            text: CollectionWording.title
            horizontalAlignment: Text.AlignLeft
            fontSizeMode: Text.Fit
            minimumPixelSize: LagoonTheme.minTextSize
        }
    }

    Loader {
        anchors.top: bar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        active: root.empty
        sourceComponent: CollectionEmpty {
            objectName: "collectionEmpty"
            compact: root.compact
            onPlayRequested: root.playRequested()
        }
    }

    Flickable {
        id: page
        objectName: "collectionPage"
        anchors.top: bar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: !root.empty
        contentWidth: width
        contentHeight: root.pageLayout.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        NumberAnimation {
            id: scrollTo
            target: page
            property: "contentY"
            duration: LagoonTheme.screen.enter
            easing.type: LagoonTheme.curve.out.type
        }
        onMovementStarted: scrollTo.stop()

        // The tally: how many jewels, and nothing else to beat.
        Rectangle {
            id: tally

            readonly property var cell: root.pageLayout.cells[0]

            objectName: "collectionTally"
            visible: !root.empty
            x: cell.x
            y: cell.y
            width: cell.width
            height: cell.height
            radius: LagoonTheme.radiusM
            color: LagoonTheme.quietFill

            Accessible.role: Accessible.StaticText
            Accessible.name: CollectionWording.totalName(root.totalJewels)

            Row {
                id: tallyRow
                anchors.centerIn: parent
                spacing: root.compact ? LagoonTheme.space3 : LagoonTheme.space4
                // Mirrored this way and not with layoutDirection, which a mirrored parent would turn back.
                LayoutMirroring.enabled: LagoonTheme.rightToLeft

                CollectionJewel {
                    anchors.verticalCenter: parent.verticalCenter
                    family: "clothes"
                    size: root.compact ? 44 : 56
                }
                LagoonLabel {
                    id: number
                    anchors.verticalCenter: parent.verticalCenter
                    role: "numeral"
                    size: (root.compact ? 38 : 52) * LagoonTheme.textScale
                    color: LagoonTheme.groundInk
                    text: root.totalJewels
                    decorative: true
                }
                LagoonLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    // What is left of the tally beside the jewel and the number.
                    width: Math.min(implicitWidth, Math.max(40, tally.width - number.width - (root.compact ? 44 : 56)
                                                                - 2 * tallyRow.spacing - 2 * LagoonTheme.space4))
                    role: "heading"
                    compact: root.compact
                    color: LagoonTheme.groundInk
                    text: CollectionWording.collected(root.totalJewels)
                    wrapMode: Text.WordWrap
                    decorative: true
                }
            }
        }

        Repeater {
            id: shelfRepeater
            model: root.empty ? 0 : root.shelves.length

            CollectionShelf {
                id: shelfItem

                required property int index
                readonly property var shelf: root.shelves[index]
                readonly property var cell: root.pageLayout.cells[index + 1]
                // How far below its place the shelf still is, while it enters.
                property real below: 0

                objectName: "collectionShelf"
                key: shelf ? shelf.key : ""
                words: shelf ? shelf.words : []
                x: cell ? cell.x : 0
                y: cell ? cell.y : 0
                width: cell ? cell.width : 0
                height: cell ? cell.height : 0
                perRow: cell ? cell.perRow : 5
                gem: root.gem
                // Rows within half a screen of the view are made; the rest wait.
                viewTop: page.contentY - y - page.height / 2
                viewBottom: page.contentY - y + page.height * 1.5
                freshKeys: root.freshKeys
                view: root
                transform: Translate { y: shelfItem.below }
                onWordPressed: word => root.speak(word)
                onPlaceFocused: place => {
                    // Not for a touch: the page must not move under a finger.
                    const button = place as CollectionPlace;
                    if (button.focusReason !== Qt.MouseFocusReason)
                        root.reveal(place.mapToItem(page.contentItem, 0, 0).y, place.height);
                }

                // Shelves rise into place one after another; the last starts soon after the first.
                SequentialAnimation {
                    id: enter
                    PauseAnimation { duration: Math.min(shelfItem.index * 45, 360) }
                    ParallelAnimation {
                        NumberAnimation {
                            target: shelfItem
                            property: "opacity"
                            to: 1
                            duration: LagoonTheme.screen.enter
                            easing.type: LagoonTheme.curve.out.type
                        }
                        NumberAnimation {
                            target: shelfItem
                            property: "below"
                            to: 0
                            duration: LagoonTheme.screen.enter
                            easing.type: LagoonTheme.curve.settle.type
                            easing.overshoot: LagoonTheme.curve.settle.overshoot
                        }
                    }
                }
                Component.onCompleted: {
                    if (!LagoonTheme.reducedMotion) {
                        shelfItem.opacity = 0;
                        shelfItem.below = LagoonTheme.screen.slide;
                        enter.start();
                    }
                }
            }
        }
    }

    // There is more below: the page fades into the water at its foot.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: LagoonTheme.space6
        visible: page.visible && page.contentY < page.contentHeight - page.height - 1
        gradient: Gradient {
            GradientStop { position: 0; color: LagoonTheme.alpha(LagoonTheme.groundBottom, 0) }
            GradientStop { position: 1; color: LagoonTheme.groundBottom }
        }
    }
}
