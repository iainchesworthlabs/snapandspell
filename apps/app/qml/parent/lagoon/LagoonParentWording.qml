// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

// The sentences the Lagoon parent area adds to ParentWording.qml: the level, the goal words by family and
// what their week says. Everything the old screens already said is still said from ParentWording.qml. The
// same rules hold (parent.wording): observations, never assessments, and nothing about a gap.
QtObject {
    //: The heading of the question after the hold, which only a grown-up can answer.
    readonly property string gateQuestionTitle: qsTr("A question for grown-ups")
    //: The question; %1 and %2 are numbers from 6 to 9, for example "What is 7 × 8?".
    function gateQuestion(left, right) {
        return qsTr("What is %1 × %2?").arg(left).arg(right);
    }

    //: Under the gate's button while it is held.
    readonly property string gateHoldingNote: qsTr("Hold until the ring is full")

    //: How hard the words are that the game asks for: a setting, and a heading on the dashboard.
    readonly property string level: qsTr("Level")
    readonly property string levelHint: qsTr("The game starts with these words. Your child can change the level before each board.")
    //: The button on the dashboard that goes to the level setting.
    readonly property string change: qsTr("Change")

    readonly property var levels: ["starter", "explorer", "open"]

    function levelName(key) {
        switch (key) {
        case "starter":
            //: The first level.
            return qsTr("Starter");
        case "explorer":
            //: The second level.
            return qsTr("Explorer");
        default:
            //: The third level: any word, nothing asked for.
            return qsTr("Open");
        }
    }

    function levelSays(key) {
        switch (key) {
        case "starter":
            return qsTr("Words of 3 letters (3 and 4 on big boards). Each word has a slot to fill.");
        case "explorer":
            return qsTr("Words of 4 and 5 letters (4 to 6 on big boards). Each word has a slot to fill.");
        default:
            return qsTr("Any word in the dictionary. No slots to fill.");
        }
    }

    readonly property string familiesHeading: qsTr("Goal words found, by family")

    // The word families, by the keys of data/lexicon/categories. "" is the goal words in none.
    function familyName(key) {
        switch (key) {
        case "animals":
            return qsTr("Animals");
        case "body":
            return qsTr("Body");
        case "clothes":
            return qsTr("Clothes");
        case "colors":
            return qsTr("Colours");
        case "family":
            return qsTr("Family");
        case "food":
            return qsTr("Food");
        case "home":
            return qsTr("Home");
        case "nature":
            return qsTr("Nature");
        case "shapes":
            return qsTr("Shapes");
        case "transport":
            return qsTr("Transport");
        default:
            //: Words the game asked for that belong to no family.
            return qsTr("Other words");
        }
    }

    // The week on goal-word boards. A part that is nothing is left out. `also` says it follows the
    // sentence about the other boards.
    function goalWeekSentence(cleared, jewels, stars, newWords, also) {
        const parts = [];
        if (cleared > 0) {
            parts.push(cleared === 1 ? qsTr("1 board cleared") : qsTr("%1 boards cleared").arg(cleared));
        }
        if (jewels > 0) {
            parts.push(jewels === 1 ? qsTr("1 jewel") : qsTr("%1 jewels").arg(jewels));
        }
        if (stars > 0) {
            parts.push(ParentWording.stars(stars));
        }
        if (newWords > 0) {
            parts.push(newWords === 1 ? qsTr("1 new word") : qsTr("%1 new words").arg(newWords));
        }
        const said = parts.join(", ");
        return also ? qsTr("Also on goal boards: %1.").arg(said) : qsTr("This week: %1.").arg(said);
    }

    // "Help was shown for 3 of 12 goal words." Never who asked for it.
    function goalHelpShown(shown, found) {
        return qsTr("The game gave help for %1 of %2 goal words.").arg(shown).arg(found);
    }

    //: The heading over the firsts of this week, for example the first word with 5 letters.
    readonly property string firstsHeading: qsTr("New this week")

    // "First word with 5 letters: train."
    function firstOfLength(letters, word) {
        //: %1 is a number, 4 or more; %2 is the English word that was found.
        return qsTr("First word with %1 letters: %2.").arg(letters).arg(word);
    }

    // "First word in Animals: cat."
    function firstInFamily(key, word) {
        //: %1 is the name of a word family, for example "Animals"; %2 is the English word that was found.
        return qsTr("First word in %1: %2.").arg(familyName(key)).arg(word);
    }

    //: The heading over the ideas for a grown-up and a child, away from the game.
    readonly property string ideasHeading: qsTr("Ideas to try together")

    // Something to do away from the game, for a word family. The rules of the other sentences hold: it is
    // a suggestion to look for things together, and says nothing of what was not found.
    function familyIdea(key) {
        switch (key) {
        case "animals":
            return qsTr("Name the animals you see outside or in a book.");
        case "body":
            return qsTr("Point to parts of the body and name them.");
        case "clothes":
            return qsTr("Name the clothes as your child gets dressed.");
        case "colors":
            return qsTr("Choose a colour and look for things that have it.");
        case "family":
            return qsTr("Look at family photos and name the people in them.");
        case "food":
            return qsTr("Name the foods at your next meal.");
        case "home":
            return qsTr("Choose a room and name the things in it.");
        case "nature":
            return qsTr("Go outside and name the things you see in nature.");
        case "shapes":
            return qsTr("Look for shapes in your home and name them.");
        case "transport":
            return qsTr("Name the vehicles you see on the street.");
        default:
            return "";
        }
    }

    function lettersIdea(letters) {
        //: %1 is two English letters, for example "sh".
        return qsTr("Look for more words that start with %1.").arg(letters);
    }

    function spellIdea(word) {
        //: %1 is an English word found this week.
        return qsTr("Say the word %1, then spell it.").arg(word);
    }

    // Under an idea, the word it comes from.
    function ideaFrom(word) {
        //: %1 is an English word found this week.
        return qsTr("This week's words include %1.").arg(word);
    }

    // The heading of the sheet that asks before a reset: the button's own words, as a question.
    function question(label) {
        //: %1 is the name of a reset button, for example "Clear boards and finds".
        return qsTr("%1?").arg(label);
    }

    //: In About, before the web address of the privacy policy.
    readonly property string privacyPolicyAt: qsTr("The privacy policy is at:")
    //: In About, before the web address of the help page.
    readonly property string supportAt: qsTr("Help and contact:")

    // What ParentWording says of the two resets and of what is kept was written before the game had
    // jewels. These are said instead where goal words are played.
    //: Under the question that asks before "Clear boards and finds".
    readonly property string resetBoardsSaysGoals: qsTr("This clears the board in play, the count of boards played and the figures for this week. Jewels, stars, My jewels and the earlier boards stay.")
    //: Under the question that asks before "Clear stars and stickers".
    readonly property string resetStarsSaysGoals: qsTr("This clears the jewels, the stars, the stickers, the earlier boards and every word in My jewels. The count of boards played stays.")
    //: In About, under Privacy.
    readonly property string privacyKeptGoals: qsTr("This app keeps data only on this device. It keeps the words found and their dates, the jewels, the stars, the board in play and the earlier boards. It also keeps the number of boards played, how often the game gave help, and your settings.")

    readonly property string settingsMusic: qsTr("Music")
    readonly property string settingsMusicHint: qsTr("A calm tune on the home screen.")

    readonly property string settingsVoice: qsTr("Voice for words")
    readonly property string settingsVoiceHint: qsTr("For a clearer voice, add an Enhanced or Premium English voice in the accessibility settings of the device. Then open the game again.")
    readonly property string settingsPipVoice: qsTr("Voice for Pip")
    readonly property string settingsPipVoiceHint: qsTr("Pip speaks the language of the menus. To hear Pip, add a voice for that language in the settings of the device. Then open the game again.")
    readonly property string settingsVoiceNone: qsTr("No voice on this device")
}
