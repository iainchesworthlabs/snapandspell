// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

// Every sentence of the Lagoon play flow: the box, the board, the summary and the earlier boards.
// What Pip says is one sentence of eight words or fewer, in words a six-year-old knows
// (docs/design/lagoon/DESIGN.md, section 9). A clue never has the word it is a clue for: it says the
// word's family and how long it is.
QtObject {
    id: root

    // --- the bar ------------------------------------------------------------
    readonly property string back: qsTr("Back")
    readonly property string close: qsTr("Close")
    readonly property string finish: qsTr("Finish")
    readonly property string grownUps: qsTr("For grown-ups")

    function levelName(level) {
        return level === "explorer" ? qsTr("Explorer") : level === "open" ? qsTr("Open") : qsTr("Starter");
    }
    function levelDescription(level) {
        return qsTr("Level: %1").arg(levelName(level));
    }
    // What a level asks for on a board of `size`: the bigger boards ask for longer words (sns::target_length).
    function levelWords(level, size) {
        const bigger = size >= 5;
        if (level === "explorer")
            return bigger ? qsTr("Words of 4 to 6 letters") : qsTr("Words of 4 or 5 letters");
        if (level === "open")
            return qsTr("Any word. No list to find.");
        return bigger ? qsTr("Words of 3 or 4 letters") : qsTr("Words of 3 letters");
    }
    readonly property string chooseWords: qsTr("Choose your words")
    readonly property string levelGroup: qsTr("Words")

    // --- the box ------------------------------------------------------------
    readonly property string pickOne: qsTr("Choose one. Then shake!")
    readonly property string shakeShake: qsTr("Shake, shake, shake!")
    readonly property string lookInside: qsTr("Ooh, look inside!")
    readonly property string hereCome: qsTr("Here come the letters!")
    readonly property string chooseBoard: qsTr("Choose a board")
    readonly property string shake: qsTr("Shake")
    readonly property string shakingBox: qsTr("Shaking the box…")
    readonly property string boardFailed: qsTr("Shake the box again!")

    function sizeName(size) {
        return qsTr("%1 by %1 board").arg(size);
    }

    // --- playing ------------------------------------------------------------
    readonly property string wordsToFind: qsTr("Words to find")
    readonly property string wordsFound: qsTr("Words I found")
    readonly property string bonusWords: qsTr("Bonus words")
    readonly property string helpMe: qsTr("Help me")
    readonly property string clear: qsTr("Clear")
    readonly property string done: qsTr("Done")
    readonly property string board: qsTr("The letter board")

    readonly property string howMany: qsTr("How many can you find?")
    readonly property string youFoundIt: qsTr("You found it!")
    // What is said of a bonus word, which has just been said itself.
    readonly property string bonusAloud: qsTr("A bonus word!")
    // The first game: how a word is made.
    readonly property string guideSlide: qsTr("Slide your finger over the glowing letters!")
    readonly property string guideDone: qsTr("Now tap the big tick!")
    readonly property string guideAnyWord: qsTr("Slide over letters to make a word!")
    readonly property string notThatOne: qsTr("Hmm, not that one.")
    readonly property string foundBefore: qsTr("You found that one already!")
    // Pip fills the last slot when the child has found many words and not that one.
    readonly property string pipHelped: qsTr("Pip found the last one with you!")

    // The device would not take what was found: for the grown-up the child fetches.
    readonly property string notSaved: qsTr("I cannot save your words. Tell a grown-up!")

    // A real board, which hides what it hides.
    readonly property string noHiddenWords: qsTr("No hidden words here. Find any word!")
    function boardHides(count) {
        return count === 1 ? qsTr("Your board hides 1 word!") : qsTr("Your board hides %1 words!").arg(count);
    }
    function canYouFind(count) {
        return count === 1 ? qsTr("Can you find my word?") : qsTr("Can you find my %1 words?").arg(count);
    }
    function bonusFound(word) {
        return qsTr("%1! A bonus word!").arg(word.charAt(0).toUpperCase() + word.slice(1));
    }
    function countOf(found, all) {
        return qsTr("%1 of %2").arg(found).arg(all);
    }

    // The help: the family of the word and how many letters it has.
    function clue(family, letters) {
        switch (family) {
        case "animals":
            return qsTr("An animal with %1 letters.").arg(letters);
        case "body":
            return qsTr("Part of your body. %1 letters.").arg(letters);
        case "clothes":
            return qsTr("Something to wear. %1 letters.").arg(letters);
        case "colors":
            return qsTr("A colour with %1 letters.").arg(letters);
        case "family":
            return qsTr("A family word. %1 letters.").arg(letters);
        case "food":
            return qsTr("Something to eat. %1 letters.").arg(letters);
        case "home":
            return qsTr("Something at home. %1 letters.").arg(letters);
        case "nature":
            return qsTr("Something outside. %1 letters.").arg(letters);
        case "shapes":
            return qsTr("A shape with %1 letters.").arg(letters);
        case "transport":
            return qsTr("Something that goes. %1 letters.").arg(letters);
        default:
            return qsTr("A word with %1 letters.").arg(letters);
        }
    }

    // A goal word found: its family.
    function foundFamily(family) {
        switch (family) {
        case "animals":
            return qsTr("You found an animal!");
        case "body":
            return qsTr("You found part of your body!");
        case "clothes":
            return qsTr("You found something to wear!");
        case "colors":
            return qsTr("You found a colour!");
        case "family":
            return qsTr("You found a family word!");
        case "food":
            return qsTr("You found something to eat!");
        case "home":
            return qsTr("You found something at home!");
        case "nature":
            return qsTr("You found something outside!");
        case "shapes":
            return qsTr("You found a shape!");
        case "transport":
            return qsTr("You found something that goes!");
        default:
            return root.youFoundIt;
        }
    }

    function familyName(family) {
        switch (family) {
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
            return qsTr("Bonus word");
        default:
            return qsTr("A word");
        }
    }

    // What a screen reader says of a goal word's place.
    function slotName(family, letters, found, word) {
        return found ? qsTr("Found: %1").arg(word)
                     : qsTr("%1, %2 letters, not found yet").arg(familyName(family)).arg(letters);
    }
    function tileName(letter, order) {
        return order > 0 ? qsTr("%1, letter %2 of your word").arg(letter).arg(order) : letter;
    }
    readonly property string startHere: qsTr("Start here")
    readonly property string thenThis: qsTr("Then this one")

    // --- after a board ------------------------------------------------------
    readonly property string myWords: qsTr("My words")
    readonly property string playAgain: qsTr("Play again")
    readonly property string changeSize: qsTr("Change board size")
    readonly property string home: qsTr("Home")
    readonly property string wordsSafe: qsTr("Your words are safe in your collection.")

    // --- the word lists could not be read ------------------------------------
    readonly property string noListsMessage: qsTr("Oh no! My word lists are lost.")
    readonly property string noListsHint: qsTr("Snap and Spell cannot make a board right now. A grown-up can install the game again.")

    function allFound(count) {
        return count === 1 ? qsTr("You found my word!") : qsTr("You found all %1 words!").arg(count);
    }
    function someFound(count) {
        if (count === 0)
            return qsTr("Do you want a new board?");
        return count === 1 ? qsTr("You found 1 word!") : qsTr("You found %1 words!").arg(count);
    }

    // --- earlier boards -----------------------------------------------------
    readonly property string earlierBoards: qsTr("Earlier boards")
    readonly property string noBoards: qsTr("Your boards will be here.")

    function boardCaption(size, words) {
        return words === 1 ? qsTr("%1 × %1, 1 word").arg(size) : qsTr("%1 × %1, %2 words").arg(size).arg(words);
    }
}
