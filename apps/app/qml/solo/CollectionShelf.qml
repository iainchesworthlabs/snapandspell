// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell.Lagoon

// A shelf of the collection (docs/design/lagoon/DESIGN.md, section 14): the family's name, how many
// words it holds, and rows of places over a ledge. A found jewel has its word under it; a place still
// waiting is the same shape, dashed. A word past the last place starts another row.
//
// Only the rows near the screen are made (`viewTop` to `viewBottom`, in the shelf's own coordinates), so
// a collection of many hundreds of words costs what a screenful does. The view works out the size with
// the metrics below and gives it to the shelf; nothing here sizes itself from its rows.
Item {
    id: root

    property string key: ""
    property var words: []
    property int perRow: 5
    property real gem: 44
    property real viewTop: 0
    property real viewBottom: 0
    // Keys ("shelf/word") whose jewels have just been earned, and the view that hands out each arrival
    // once: a row that is made again by scrolling does not play it again.
    property var freshKeys: ({})
    property var view: null

    signal wordPressed(string word)
    // A place has taken the keyboard: the view brings it on to the screen.
    signal placeFocused(Item place)

    readonly property string family: root.key === "earlier" ? "" : root.key
    readonly property string title: CollectionWording.shelfTitle(root.key)
    readonly property int count: root.words.length

    readonly property real sidePadding: 12
    readonly property real topPadding: 10
    readonly property real bottomPadding: 12
    readonly property real headGap: 8
    readonly property real placeGap: 4
    readonly property real rowGap: 4
    readonly property real ledge: 9
    readonly property real headHeight: Math.ceil(24 * LagoonTheme.textScale)
    readonly property real wordSize: Math.max(LagoonTheme.minTextSize, 18 * LagoonTheme.textScale)
    readonly property real placeWidth: Math.floor((width - 2 * sidePadding - (perRow - 1) * placeGap) / perRow)
    readonly property real gemSize: Math.min(root.gem, root.placeWidth - 8)
    readonly property real rowHeight: rowHeightFor(root.gemSize)
    readonly property int rowCount: rowsFor(root.count, root.perRow)
    readonly property real naturalHeight: heightFor(root.count, root.perRow, root.gemSize)
    // The rows stand in the middle of a shelf that was given more height than it needs.
    readonly property real rowsTop: topPadding + headHeight + headGap + Math.max(0, (height - naturalHeight) / 2)

    // The narrowest a place may be at 100 % text. A little under the child's 64 so that a tablet on its
    // side keeps the design's five; the place is 64 high.
    readonly property real narrowestPlace: 58

    // How many places fit across a shelf this wide: five where there is room, fewer for large text or a
    // long word.
    function perRowFor(shelfWidth: real, longest: int): int {
        const room = shelfWidth - 2 * root.sidePadding + root.placeGap;
        const forText = Math.max(root.narrowestPlace * Math.max(1, LagoonTheme.textScale),
                                 longest * root.wordSize * 0.52 + 6);
        return Math.max(2, Math.min(5, Math.floor(room / (forText + root.placeGap))));
    }
    function rowsFor(wordCount: int, across: int): int {
        return Math.max(1, Math.ceil(wordCount / across));
    }
    function rowHeightFor(gemSide: real): real {
        return Math.ceil(Math.max(LagoonTheme.targetChild, gemSide + 1 + root.wordSize * 1.15 + 4));
    }
    function heightFor(wordCount: int, across: int, gemSide: real): real {
        const rows = rowsFor(wordCount, across);
        return root.topPadding + root.headHeight + root.headGap + rows * rowHeightFor(gemSide)
               + (rows - 1) * root.rowGap + root.ledge + root.bottomPadding;
    }
    // The top of the row that holds the word at `index`.
    function rowTop(index: int): real {
        return root.rowsTop + Math.floor(index / root.perRow) * (root.rowHeight + root.rowGap);
    }

    Accessible.role: Accessible.Grouping
    Accessible.name: CollectionWording.shelfName(root.title, root.count)

    Rectangle {
        y: 5
        width: parent.width
        height: parent.height
        radius: LagoonTheme.radiusM
        color: LagoonTheme.alpha(LagoonTheme.shadow, LagoonTheme.panelLipOpacity)
    }
    Rectangle {
        anchors.fill: parent
        radius: LagoonTheme.radiusM
        color: LagoonTheme.panel
    }

    Item {
        x: root.sidePadding
        y: root.rowsTop - root.headGap - root.headHeight
        width: parent.width - 2 * root.sidePadding
        height: root.headHeight

        LagoonLabel {
            anchors.left: parent.left
            anchors.right: counter.left
            anchors.rightMargin: LagoonTheme.space2
            anchors.verticalCenter: parent.verticalCenter
            role: "heading"
            compact: true
            text: root.title
            horizontalAlignment: Text.AlignLeft
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: LagoonTheme.minTextSize
            elide: Text.ElideRight
            decorative: true
        }
        LagoonLabel {
            id: counter
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            role: "label"
            color: LagoonTheme.textSoft
            text: root.count
            decorative: true
        }
    }

    Repeater {
        model: root.rowCount

        Loader {
            id: row

            required property int index
            readonly property real rowY: root.rowsTop + index * (root.rowHeight + root.rowGap)

            x: root.sidePadding
            y: rowY
            width: root.width - 2 * root.sidePadding
            height: root.rowHeight
            active: rowY + height > root.viewTop && rowY < root.viewBottom

            sourceComponent: Item {
                // Left to right in every language, as the words in the places are.
                Repeater {
                    model: root.perRow

                    Loader {
                        id: cell

                        required property int index
                        readonly property int at: row.index * root.perRow + index
                        readonly property bool filled: at < root.count

                        x: index * (root.placeWidth + root.placeGap)
                        width: root.placeWidth
                        height: root.rowHeight
                        sourceComponent: filled ? found : waiting

                        Component {
                            id: found

                            CollectionPlace {
                                id: place

                                readonly property string placeKey: root.key + "/" + word
                                readonly property bool fresh: root.freshKeys[placeKey] === true

                                function claim() {
                                    if (fresh && root.view !== null) {
                                        const order = root.view.claimArrival(placeKey);
                                        if (order >= 0)
                                            arrive(LagoonTheme.flight.delay + order * 3 * LagoonTheme.found.stagger);
                                    }
                                }

                                objectName: "collectionPlace"
                                word: root.words[cell.at] ?? ""
                                family: root.family
                                gem: root.gemSize
                                wordSize: root.wordSize
                                accessibleName: fresh ? CollectionWording.newWord(word) : word
                                onClicked: root.wordPressed(word)
                                onActiveFocusChanged: {
                                    if (activeFocus)
                                        root.placeFocused(place);
                                }
                                onFreshChanged: claim()
                                Component.onCompleted: claim()
                            }
                        }

                        Component {
                            id: waiting

                            Item {
                                objectName: "collectionSocket"

                                // The same height as a filled place's jewel, over an empty line for the word.
                                CollectionJewel {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: Math.round((parent.height - root.gemSize - root.wordSize * 1.15) / 2)
                                    family: root.family
                                    size: root.gemSize
                                    empty: true
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // The ledge under the last row.
    Rectangle {
        x: root.sidePadding
        y: root.rowsTop + root.rowCount * (root.rowHeight + root.rowGap) - root.rowGap + 3
        width: parent.width - 2 * root.sidePadding
        height: 6
        radius: 3
        color: LagoonTheme.alpha(LagoonTheme.edge, 0.55)
    }
}
