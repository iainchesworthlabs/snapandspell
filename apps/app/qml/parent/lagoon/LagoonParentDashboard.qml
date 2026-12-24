// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// What a parent sees: the one thing to do first (play with a real board), then what the play has made:
// this week and its firsts, the level, the goal words by family, ideas to try and the sounds.
// Observations and never assessments: no time on screen, no streak, no comparison, no grade.
//
// One column in an upright window; in a wide one the action, the week and the level are on the leading
// side and the families, the ideas and the sounds on the other.
Item {
    id: root

    required property var controller

    signal scanRequested
    signal playRequested
    signal levelRequested

    // The result of the parent's one retry of a failed save, if they pressed it.
    property bool retryTried: false
    property bool retrySucceeded: false

    readonly property var report: controller.dashboard
    readonly property var week: report.week
    readonly property bool goals: controller.goalsAvailable
    readonly property var goalWeek: goals ? controller.goalWeek
                                          : ({boardsCleared: 0, jewels: 0, stars: 0, helped: 0, newWords: 0})
    readonly property var families: goals ? controller.goalFamilies : []
    readonly property var firsts: goals ? controller.goalFirsts : []
    readonly property var ideas: goals ? controller.goalIdeas : []
    readonly property bool goalWeekPlayed: goalWeek.boardsCleared + goalWeek.jewels + goalWeek.stars
                                           + goalWeek.newWords > 0
    readonly property bool weekPlayed: week.played || goalWeekPlayed
    // With goal words there is always something to show: the level, and the families waiting.
    readonly property bool anything: goals || week.played || report.sounds.length > 0
    readonly property bool wide: width > height && width >= 900
    readonly property bool compact: page.compact
    readonly property alias view: page.view

    // A sentence with <i> in it, as a screen reader says it: the words, no tags.
    function plain(text) {
        return text.replace(/<[^>]*>/g, "");
    }

    component Line: LagoonLabel {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        size: LagoonTheme.textSize("body", false) - (root.compact ? 2 : 0)
    }
    component Caption: LagoonLabel {
        Layout.fillWidth: true
        role: "caption"
        color: LagoonTheme.textSoft
        wrapMode: Text.WordWrap
    }

    LagoonParentPage {
        id: page
        anchors.fill: parent
        maximumWidth: root.wide ? 1064 : 720

        GridLayout {
            Layout.fillWidth: true
            columns: root.wide ? 2 : 1
            columnSpacing: LagoonTheme.space5
            rowSpacing: page.spacing

            // --- the leading side: the action, the week and the level ------------
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: root.wide ? 100 : -1
                spacing: page.spacing

                // The adult way into the family game: the scanner is a parent's workflow, so it lives
                // behind the gate, first on the screen.
                LagoonParentCard {
                    Layout.fillWidth: true
                    compact: root.compact
                    featured: true
                    title: ParentWording.welcomeTitle

                    Line {
                        text: ParentWording.welcomeBody
                        color: LagoonTheme.textSoft
                    }
                    Flow {
                        Layout.fillWidth: true
                        Layout.topMargin: LagoonTheme.space1
                        Layout.bottomMargin: LagoonTheme.space2
                        spacing: root.compact ? LagoonTheme.space2 : LagoonTheme.space3
                        LagoonButton {
                            objectName: "setUpBoard"
                            kind: "primary"
                            target: "grownUp"
                            onLight: true
                            compact: root.compact
                            width: Math.min(implicitWidth, parent.width)
                            text: ParentWording.setUpBoard
                            onClicked: root.scanRequested()
                        }
                        LagoonButton {
                            objectName: "backToPlay"
                            kind: "secondary"
                            target: "grownUp"
                            onLight: true
                            compact: root.compact
                            width: Math.min(implicitWidth, parent.width)
                            text: ParentWording.backToPlay
                            onClicked: root.playRequested()
                        }
                    }
                }

                // A note about the saved progress, for the parent only.
                LagoonParentCard {
                    objectName: "storeNote"
                    Layout.fillWidth: true
                    compact: root.compact
                    visible: root.controller.storeNote.length > 0 || root.retryTried

                    Line {
                        visible: text.length > 0
                        text: {
                            switch (root.controller.storeNote) {
                            case "unreadable":
                                return ParentWording.noteUnreadable;
                            case "newer":
                                return ParentWording.noteNewer;
                            case "unsaved":
                                return ParentWording.noteUnsaved;
                            default:
                                return "";
                            }
                        }
                    }
                    Caption {
                        visible: root.retryTried
                        color: LagoonTheme.text
                        text: root.retrySucceeded ? ParentWording.saved : ParentWording.saveStillNotSaved
                    }
                    LagoonButton {
                        kind: "secondary"
                        target: "grownUp"
                        onLight: true
                        visible: root.controller.storeNote === "unsaved"
                        text: ParentWording.retry
                        onClicked: {
                            root.retrySucceeded = root.controller.retrySave();
                            root.retryTried = true;
                        }
                    }
                }

                // The boundary between the action above and the records below.
                LagoonLabel {
                    Layout.fillWidth: true
                    visible: root.anything
                    role: "heading"
                    compact: root.compact
                    text: ParentWording.recordsHeading
                    color: LagoonTheme.groundInk
                    wrapMode: Text.WordWrap
                }
                LagoonLabel {
                    Layout.fillWidth: true
                    visible: !root.anything
                    role: "heading"
                    compact: root.compact
                    text: ParentWording.nothingYet
                    color: LagoonTheme.groundInk
                    wrapMode: Text.WordWrap
                }

                // This week. Nothing is said of a week without play: a gap in play is not a deficit.
                LagoonParentCard {
                    objectName: "weekCard"
                    Layout.fillWidth: true
                    compact: root.compact
                    visible: root.weekPlayed

                    Line {
                        visible: root.week.played
                        font.weight: Font.Bold
                        text: ParentWording.weekSentence(root.week.boardsCleared, root.week.stars,
                                                         root.week.newWords)
                    }
                    Line {
                        visible: root.goalWeekPlayed
                        font.weight: root.week.played ? Font.Normal : Font.Bold
                        text: LagoonParentWording.goalWeekSentence(
                                  root.goalWeek.boardsCleared, root.goalWeek.jewels, root.goalWeek.stars,
                                  root.goalWeek.newWords, root.week.played)
                    }
                    Line {
                        visible: root.week.played && root.week.longestWord.length > 0
                        text: ParentWording.longestWord(root.week.longestWord)
                    }
                    Line {
                        visible: root.week.played && root.week.finds > 0
                        text: ParentWording.startTilesShown(root.week.startTilesShown, root.week.finds)
                    }
                    Line {
                        visible: root.goalWeek.jewels > 0
                        text: LagoonParentWording.goalHelpShown(root.goalWeek.helped, root.goalWeek.jewels)
                    }
                }

                // What was found for the first time ever this week.
                LagoonParentCard {
                    objectName: "firstsCard"
                    Layout.fillWidth: true
                    compact: root.compact
                    visible: root.firsts.length > 0
                    title: LagoonParentWording.firstsHeading

                    Repeater {
                        model: root.firsts

                        Line {
                            required property var modelData
                            text: modelData.family.length > 0
                                ? LagoonParentWording.firstInFamily(modelData.family, modelData.word)
                                : LagoonParentWording.firstOfLength(modelData.letters, modelData.word)
                        }
                    }
                }

                LagoonParentCard {
                    id: levelCard
                    objectName: "levelCard"
                    Layout.fillWidth: true
                    compact: root.compact
                    visible: root.goals

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: LagoonTheme.space3

                        // The heading and the chip wrap among themselves; the button keeps its side.
                        Flow {
                            Layout.fillWidth: true
                            spacing: LagoonTheme.space3

                            LagoonLabel {
                                height: Math.max(implicitHeight, chip.height)
                                verticalAlignment: Text.AlignVCenter
                                role: "heading"
                                compact: root.compact
                                text: LagoonParentWording.level
                            }
                            Rectangle {
                                id: chip
                                width: chipRow.implicitWidth + 2 * LagoonTheme.space4
                                height: Math.max(root.compact ? 32 : 40, chipRow.implicitHeight + LagoonTheme.space2)
                                radius: height / 2
                                color: LagoonTheme.tray

                                RowLayout {
                                    id: chipRow
                                    anchors.centerIn: parent
                                    spacing: LagoonTheme.space2
                                    LagoonParentPebbles {
                                        lit: LagoonParentWording.levels.indexOf(root.controller.goalLevel) + 1
                                        outline: LagoonTheme.shine
                                    }
                                    LagoonLabel {
                                        role: "buttonS"
                                        size: LagoonTheme.textSize(root.compact ? "label" : "buttonS", false)
                                        text: LagoonParentWording.levelName(root.controller.goalLevel)
                                        color: LagoonTheme.shine
                                    }
                                }
                            }
                        }
                        LagoonButton {
                            objectName: "changeLevel"
                            kind: "secondary"
                            target: "grownUp"
                            onLight: true
                            compact: root.compact
                            text: LagoonParentWording.change
                            accessibleName: LagoonParentWording.change + ": " + LagoonParentWording.level
                            onClicked: root.levelRequested()
                        }
                    }
                    Caption {
                        text: LagoonParentWording.levelSays(root.controller.goalLevel)
                    }
                }
            }

            // --- the other side: the families, the ideas and the sounds ----------
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: root.wide ? 108 : -1
                spacing: page.spacing

                LagoonParentFamilies {
                    objectName: "families"
                    Layout.fillWidth: true
                    compact: root.compact
                    visible: root.goals
                    families: root.families
                }

                // Suggestions for the two of them, each from a word found this week.
                LagoonParentCard {
                    objectName: "ideasCard"
                    Layout.fillWidth: true
                    compact: root.compact
                    visible: root.ideas.length > 0
                    title: LagoonParentWording.ideasHeading

                    Repeater {
                        model: root.ideas

                        ColumnLayout {
                            id: idea
                            required property var modelData

                            Layout.fillWidth: true
                            spacing: 0

                            Line {
                                text: {
                                    switch (idea.modelData.kind) {
                                    case "family":
                                        return LagoonParentWording.familyIdea(idea.modelData.family);
                                    case "letters":
                                        return LagoonParentWording.lettersIdea(idea.modelData.letters);
                                    default:
                                        return LagoonParentWording.spellIdea(idea.modelData.word);
                                    }
                                }
                            }
                            // The idea to spell a word has the word in it.
                            Caption {
                                visible: idea.modelData.kind !== "spell"
                                text: LagoonParentWording.ideaFrom(idea.modelData.word)
                            }
                        }
                    }
                }

                LagoonParentCard {
                    objectName: "soundsCard"
                    Layout.fillWidth: true
                    compact: root.compact
                    // The sounds are a phonics board's, which a goal board never changes: with goal progress
                    // to show the card would say "not met yet" for ever.
                    visible: !root.goals && root.report.sounds.length > 0
                    title: ParentWording.soundsHeading

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: LagoonTheme.space2
                        Accessible.role: Accessible.List
                        Accessible.name: ParentWording.soundsHeading

                        Repeater {
                            model: root.report.sounds

                            Rectangle {
                                id: sound
                                required property var modelData

                                Layout.fillWidth: true
                                implicitHeight: soundRow.implicitHeight + 2 * LagoonTheme.space2
                                radius: LagoonTheme.radiusM
                                color: LagoonTheme.paper

                                Accessible.role: Accessible.ListItem
                                Accessible.name: root.plain(sound.modelData.boardsMet > 0
                                    ? ParentWording.soundSentence(sound.modelData.letters, sound.modelData.boardsMet,
                                                                  sound.modelData.boardsFound)
                                    : sound.modelData.letters + ": " + ParentWording.notMetYet)

                                RowLayout {
                                    id: soundRow
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: LagoonTheme.space4
                                    anchors.rightMargin: LagoonTheme.space4
                                    spacing: LagoonTheme.space4

                                    LagoonLabel {
                                        Layout.minimumWidth: 48 * LagoonTheme.textScale
                                        role: "word"
                                        text: sound.modelData.letters
                                        horizontalAlignment: Text.AlignHCenter
                                        decorative: true
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Line {
                                            textFormat: Text.StyledText
                                            decorative: true
                                            text: sound.modelData.boardsMet > 0
                                                ? ParentWording.soundSentence(sound.modelData.letters,
                                                                              sound.modelData.boardsMet,
                                                                              sound.modelData.boardsFound)
                                                : ParentWording.notMetYet
                                        }
                                        Caption {
                                            visible: sound.modelData.wordsUnassisted > 0
                                            text: ParentWording.foundWithoutStartTile(sound.modelData.wordsUnassisted)
                                        }
                                        Caption {
                                            visible: sound.modelData.oftenFound
                                            font.weight: Font.Bold
                                            color: LagoonTheme.text
                                            text: ParentWording.oftenFound
                                        }
                                        Caption {
                                            visible: sound.modelData.fewWords
                                            text: ParentWording.fewWords
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // The privacy promise is a reassurance on the way out: it closes the page.
                LagoonLabel {
                    Layout.fillWidth: true
                    role: "caption"
                    text: ParentWording.privacyLine
                    color: LagoonTheme.groundInk
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
