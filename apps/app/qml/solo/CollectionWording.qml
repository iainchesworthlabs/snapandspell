// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

// Every sentence and screen-reader name of the Lagoon collection (CollectionView.qml). One file, as
// JewelsWording is for the screen it replaces, so the words a child sees can be reviewed together.
QtObject {
    id: root

    readonly property string title: qsTr("My jewels")
    readonly property string back: qsTr("Back")

    // Beside the big number, which stands on its own.
    function collected(count) {
        return count === 1 ? qsTr("jewel collected") : qsTr("jewels collected");
    }
    // The same as one sentence, for a screen reader.
    function totalName(count) {
        return count === 1 ? qsTr("1 jewel collected") : qsTr("%1 jewels collected").arg(count);
    }

    // The title of a shelf, by its key: a word family of the library, "" for goal words in no family,
    // "bonus" for bonus words and "earlier" for the words found before there were goal words.
    function shelfTitle(key) {
        switch (key) {
        case "animals":
            return qsTr("Animals");
        case "body":
            return qsTr("My body");
        case "clothes":
            return qsTr("Clothes");
        case "colors":
            return qsTr("Colours");
        case "family":
            return qsTr("Family");
        case "food":
            return qsTr("Food");
        case "home":
            return qsTr("Home things");
        case "nature":
            return qsTr("Outside");
        case "shapes":
            return qsTr("Shapes");
        case "transport":
            return qsTr("Things that go");
        case "bonus":
            return qsTr("Bonus words");
        case "earlier":
            return qsTr("Earlier words");
        default:
            return qsTr("More words");
        }
    }
    function shelfName(title, count) {
        return count === 1 ? qsTr("%1: 1 word").arg(title) : qsTr("%1: %2 words").arg(title).arg(count);
    }
    function newWord(word) {
        return qsTr("%1, new").arg(word);
    }

    readonly property string hello: qsTr("Let’s find your first jewel!")
    readonly property string emptyTitle: qsTr("Your jewel box is waiting")
    readonly property string emptyBody: qsTr("Play a board and the words you find will fill this shelf.")
    readonly property string play: qsTr("Play")
}
