// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// What a parent sets. Every value is one the controller allows; it refuses any other, and the store
// holds the result on this device and nowhere else. The level is the first setting; the rest are the
// settings the application has, in the same groups. A reset only asks here: `asking` names which, and
// the parent area puts the sheet that confirms it over the whole screen.
Item {
    id: root

    required property var controller
    // The name of the voice that says the words, or "" where there is none.
    property string voiceName: ""
    // The voice of Pip's sentences, which are in the language of the menus.
    property string pipVoiceName: ""
    // Whether the device can vibrate. Vibration is not offered where it would do nothing.
    property bool canVibrate: false

    readonly property var s: controller.settings
    readonly property bool wide: width > height && width >= 900
    readonly property bool compact: page.compact
    readonly property alias view: page.view

    // "", or the reset that is waiting for its second press: "boards" or "stars".
    property string asking: ""
    property bool boardsCleared: false
    property bool starsCleared: false

    function ask(which) {
        if (which === "stars") {
            root.starsCleared = false;
        } else {
            root.boardsCleared = false;
        }
        root.asking = which;
    }

    function keep() {
        root.asking = "";
    }

    function confirm() {
        const which = root.asking;
        root.asking = "";
        if (which === "boards") {
            root.controller.resetBoardsAndFinds();
            root.boardsCleared = true;
        } else if (which === "stars") {
            root.controller.resetStarsAndStickers();
            root.starsCleared = true;
        }
    }

    function toEnd() {
        page.toEnd();
    }

    function onOff() {
        return [{value: true, label: ParentWording.valueOn}, {value: false, label: ParentWording.valueOff}];
    }

    // A group: its heading on the water and its rows on one panel.
    component Group: ColumnLayout {
        id: group
        property string title
        default property alias rows: card.rows
        Layout.fillWidth: true
        spacing: 10

        LagoonLabel {
            Layout.fillWidth: true
            role: "heading"
            compact: root.compact
            text: group.title
            color: LagoonTheme.groundInk
            wrapMode: Text.WordWrap
        }
        LagoonParentCard {
            id: card
            Layout.fillWidth: true
            compact: root.compact
            verticalPadding: root.compact ? 4 : 6
            spacing: 0
        }
    }

    // A setting with one choice among a few. `stacked` puts the choice under the words however
    // much room there is.
    component Setting: LagoonParentSettingRow {
        id: setting
        property alias options: choice.options
        property alias current: choice.current
        property bool stacked: false
        default property alias extra: more.data
        signal chosen(var value)

        Layout.fillWidth: true
        compact: root.compact
        controlWidth: stacked ? 0 : choice.naturalWidth

        LagoonParentChoice {
            id: choice
            Layout.fillWidth: true
            title: setting.title
            compact: root.compact
            onChosen: value => setting.chosen(value)
        }
        ColumnLayout {
            id: more
            Layout.fillWidth: true
            visible: children.length > 0
        }
    }

    LagoonParentPage {
        id: page
        anchors.fill: parent
        maximumWidth: root.wide ? 1064 : 680

        LagoonLabel {
            Layout.fillWidth: true
            size: LagoonTheme.textSize("body", false) - (root.compact ? 2 : 0)
            text: ParentWording.settingsSubtitle
            color: LagoonTheme.groundInk
            wrapMode: Text.WordWrap
        }

        GridLayout {
            Layout.fillWidth: true
            columns: root.wide ? 2 : 1
            columnSpacing: LagoonTheme.space5
            rowSpacing: page.spacing

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: root.wide ? 100 : -1
                spacing: page.spacing

                Group {
                    title: ParentWording.groupPlay

                    LagoonParentSettingRow {
                        objectName: "setting_level"
                        Layout.fillWidth: true
                        compact: root.compact
                        divider: false
                        visible: root.controller.goalsAvailable
                        title: LagoonParentWording.level
                        hint: LagoonParentWording.levelHint

                        LagoonParentLevelPicker {
                            Layout.fillWidth: true
                            compact: root.compact
                            current: root.controller.goalsAvailable ? root.controller.goalLevel : ""
                            onChosen: level => root.controller.setGoalLevel(level)
                        }
                    }

                    Setting {
                        objectName: "setting_help"
                        divider: root.controller.goalsAvailable
                        stacked: true
                        title: ParentWording.settingsHelp
                        hint: ParentWording.settingsHelpHint
                        options: [
                            {value: "off", label: ParentWording.valueOff},
                            {value: "start", label: ParentWording.valueHelpStart},
                            {value: "two", label: ParentWording.valueHelpTwo}
                        ]
                        current: root.s.help
                        onChosen: value => root.controller.setSetting("help", value)
                    }

                    Setting {
                        objectName: "setting_boardSize"
                        stacked: true
                        title: ParentWording.settingsBoardSize
                        hint: ParentWording.settingsBoardSizeHint
                        options: [3, 4, 5, 6].map(
                            size => ({value: size, label: ParentWording.boardSizeLabel(size)}))
                        current: root.s.boardSize
                        // The library lets a phonics board (free play's, which a store may still hold) be
                        // 3 or 4 each way only. Goal boards are every size, so a bigger size takes the
                        // standard board's rule with it: the one change this page makes to a value it
                        // no longer shows.
                        onChosen: value => {
                            if (value > 4 && root.s.board !== "standard")
                                root.controller.setSetting("board", "standard");
                            root.controller.setSetting("boardSize", value);
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: root.wide ? 100 : -1
                spacing: page.spacing

                Group {
                    title: ParentWording.groupSoundTouch

                    // Only whether the word is said. The saved setting has a third value, "full", which
                    // sounds the word out first; there are no recordings of the sounds yet, so it says the
                    // word and no more, and is shown as that.
                    Setting {
                        objectName: "setting_soundItOut"
                        divider: false
                        title: ParentWording.settingsSoundItOut
                        options: [
                            {value: "word", label: ParentWording.valueWordOnly},
                            {value: "off", label: ParentWording.valueOff}
                        ]
                        current: root.s.soundItOut === "full" ? "word" : root.s.soundItOut
                        onChosen: value => root.controller.setSetting("soundItOut", value)
                    }
                    Setting {
                        objectName: "setting_celebrationSounds"
                        title: ParentWording.settingsCelebration
                        options: [
                            {value: "full", label: ParentWording.valueFull},
                            {value: "quiet", label: ParentWording.valueQuiet},
                            {value: "off", label: ParentWording.valueOff}
                        ]
                        current: root.s.celebrationSounds
                        onChosen: value => root.controller.setSetting("celebrationSounds", value)
                    }
                    Setting {
                        objectName: "setting_sound"
                        title: ParentWording.settingsSound
                        options: root.onOff()
                        current: root.s.sound
                        onChosen: value => root.controller.setSetting("sound", value)
                    }
                    // Offered only where the settings have it: they say whether it is on, and it is
                    // off until a parent turns it on.
                    Setting {
                        objectName: "setting_music"
                        visible: root.s.music !== undefined
                        title: LagoonParentWording.settingsMusic
                        hint: LagoonParentWording.settingsMusicHint
                        options: root.onOff()
                        current: root.s.music
                        onChosen: value => root.controller.setSetting("music", value)
                    }
                    Setting {
                        objectName: "setting_vibration"
                        visible: root.canVibrate
                        title: ParentWording.settingsVibration
                        options: root.onOff()
                        current: root.s.vibration
                        onChosen: value => root.controller.setSetting("vibration", value)
                    }
                    Setting {
                        objectName: "setting_shake"
                        title: ParentWording.settingsShake
                        options: root.onOff()
                        current: root.s.shake
                        onChosen: value => root.controller.setSetting("shake", value)
                    }
                    // Not a setting: the device's voice, named so that one that sounds wrong can be told
                    // from the rest, and what to do about it.
                    LagoonParentSettingRow {
                        objectName: "setting_voice"
                        Layout.fillWidth: true
                        compact: root.compact
                        title: LagoonParentWording.settingsVoice
                        hint: root.voiceName.length > 0 ? LagoonParentWording.settingsVoiceHint : ""
                        LagoonLabel {
                            objectName: "setting_voice_name"
                            Layout.fillWidth: true
                            role: "caption"
                            text: root.voiceName.length > 0 ? root.voiceName : LagoonParentWording.settingsVoiceNone
                            color: LagoonTheme.textSoft
                            wrapMode: Text.WordWrap
                        }
                    }
                    // In English it is the voice above.
                    LagoonParentSettingRow {
                        objectName: "setting_pip_voice"
                        Layout.fillWidth: true
                        visible: LagoonTheme.language !== "en"
                        compact: root.compact
                        title: LagoonParentWording.settingsPipVoice
                        hint: root.pipVoiceName.length > 0 ? "" : LagoonParentWording.settingsPipVoiceHint
                        LagoonLabel {
                            objectName: "setting_pip_voice_name"
                            Layout.fillWidth: true
                            role: "caption"
                            text: root.pipVoiceName.length > 0 ? root.pipVoiceName : LagoonParentWording.settingsVoiceNone
                            color: LagoonTheme.textSoft
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                Group {
                    title: ParentWording.groupAppearance

                    Setting {
                        objectName: "setting_motion"
                        divider: false
                        title: ParentWording.settingsMotion
                        hint: ParentWording.settingsMotionHint
                        options: [
                            {value: "system", label: ParentWording.valueSystem},
                            {value: "reduced", label: ParentWording.valueReduced}
                        ]
                        current: root.s.motion
                        onChosen: value => root.controller.setSetting("motion", value)
                    }
                    Setting {
                        objectName: "setting_colourScheme"
                        title: ParentWording.settingsColour
                        hint: ParentWording.settingsColourHint
                        options: [
                            {value: "system", label: ParentWording.valueSystem},
                            {value: "light", label: ParentWording.valueLight},
                            {value: "dark", label: ParentWording.valueDark}
                        ]
                        current: root.s.colourScheme
                        onChosen: value => root.controller.setSetting("colourScheme", value)
                    }
                    Setting {
                        objectName: "setting_textSizePercent"
                        title: ParentWording.settingsTextSize
                        options: [100, 125, 150, 200].map(
                            percent => ({value: percent, label: ParentWording.textSizeLabel(percent)}))
                        current: root.s.textSizePercent
                        onChosen: value => root.controller.setSetting("textSizePercent", value)
                    }
                    // Offered only if a font whose licence lets it be bundled exists.
                    Setting {
                        objectName: "setting_schoolFont"
                        visible: root.controller.schoolFonts.length > 0
                        title: ParentWording.settingsSchoolFont
                        options: [{value: "", label: ParentWording.valueOff}].concat(
                            root.controller.schoolFonts.map(name => ({value: name, label: name})))
                        current: root.s.schoolFont
                        onChosen: value => root.controller.setSetting("schoolFont", value)
                    }
                }

                Group {
                    title: ParentWording.groupLanguage

                    // The interface's language. The board and the words on it are the same English
                    // board in every language.
                    Setting {
                        objectName: "setting_language"
                        divider: false
                        stacked: true
                        title: ParentWording.settingsLanguage
                        hint: ParentWording.settingsLanguageHint
                        options: [{value: "", label: ParentWording.valueSystem}].concat(
                            ParentWording.languageChoices.map(
                                language => ({value: language.code, label: language.label})))
                        current: root.s.language
                        onChosen: value => root.controller.setSetting("language", value)
                    }
                }

                // The two resets, each its own confirmed step.
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    LagoonLabel {
                        Layout.fillWidth: true
                        role: "heading"
                        compact: root.compact
                        text: ParentWording.resetHeading
                        color: LagoonTheme.groundInk
                        wrapMode: Text.WordWrap
                    }
                    LagoonParentCard {
                        Layout.fillWidth: true
                        compact: root.compact
                        verticalPadding: root.compact ? 14 : 16

                        Flow {
                            Layout.fillWidth: true
                            Layout.bottomMargin: LagoonTheme.space1
                            spacing: LagoonTheme.space3

                            LagoonButton {
                                objectName: "resetBoards"
                                kind: "danger"
                                target: "grownUp"
                                onLight: true
                                iconName: "trash"
                                width: root.compact ? parent.width : Math.min(implicitWidth, parent.width)
                                text: ParentWording.resetBoards
                                onClicked: root.ask("boards")
                            }
                            LagoonButton {
                                objectName: "resetStars"
                                kind: "danger"
                                target: "grownUp"
                                onLight: true
                                iconName: "trash"
                                width: root.compact ? parent.width : Math.min(implicitWidth, parent.width)
                                text: ParentWording.resetStars
                                onClicked: root.ask("stars")
                            }
                        }
                        LagoonLabel {
                            objectName: "resetDone"
                            Layout.fillWidth: true
                            visible: root.boardsCleared || root.starsCleared
                            role: "caption"
                            text: ParentWording.resetDone
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }
    }
}
