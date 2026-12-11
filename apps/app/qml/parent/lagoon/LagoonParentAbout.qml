// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// About: the name and what it is, the version as the build stamped it, the licence and where the source
// is, and privacy, with where the privacy policy and the help page are (App Review 5.1.1(i) asks for
// the policy inside the app). Plain text: no link to anywhere, because the application has nowhere to
// go and a link out of a children's app would need more than the gate in front of it.
Item {
    id: root

    required property var controller

    readonly property bool wide: width > height && width >= 900
    readonly property bool compact: page.compact
    readonly property alias view: page.view

    component Paragraph: LagoonLabel {
        Layout.fillWidth: true
        size: LagoonTheme.textSize("body", false) - (root.compact ? 2 : 0)
        wrapMode: Text.WordWrap
    }
    // A technical label, in a fixed-width face, not a sentence to translate.
    component Technical: LagoonLabel {
        Layout.fillWidth: true
        role: "caption"
        size: LagoonTheme.minTextSize * LagoonTheme.textScale
        font.family: "Courier New"
        wrapMode: Text.WrapAnywhere
        horizontalAlignment: Text.AlignLeft
    }

    // A web address someone will type: in the reading face, which is narrow enough to keep it on a
    // line or two, and broken after a slash or a hyphen rather than inside a word.
    component Address: LagoonLabel {
        Layout.fillWidth: true
        role: "caption"
        size: LagoonTheme.minTextSize * LagoonTheme.textScale
        font.family: LagoonTheme.readingFont
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignLeft
    }

    LagoonParentPage {
        id: page
        anchors.fill: parent
        maximumWidth: root.wide ? 1000 : 680

        ColumnLayout {
            Layout.fillWidth: true
            spacing: LagoonTheme.space1
            LagoonLabel {
                Layout.fillWidth: true
                role: "title"
                compact: root.compact
                text: ParentWording.appName
                color: LagoonTheme.groundInk
                wrapMode: Text.WordWrap
            }
            Paragraph {
                text: ParentWording.tagline
                color: LagoonTheme.groundInk
            }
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

                LagoonParentCard {
                    Layout.fillWidth: true
                    compact: root.compact

                    Paragraph {
                        text: ParentWording.version(root.controller.version)
                        font.weight: Font.Bold
                    }
                    Technical {
                        objectName: "versionDetails"
                        text: root.controller.versionDetails
                        color: LagoonTheme.textSoft
                    }
                    // Which language is in force, what chose it and what the device offered, for a
                    // report of the wrong language to be answered from a screenshot.
                    Technical {
                        objectName: "languageDetails"
                        text: root.controller.languageDetails
                        color: LagoonTheme.textSoft
                        visible: text.length > 0
                    }
                }

                LagoonParentCard {
                    Layout.fillWidth: true
                    compact: root.compact
                    title: ParentWording.licenceAndSourceHeading

                    Paragraph {
                        text: ParentWording.licenceNotice
                    }
                    Paragraph {
                        text: ParentWording.sourceSays
                    }
                    Technical {
                        objectName: "sourceAddress"
                        text: "github.com/iainchesworthlabs/snapandspell"
                    }
                }
            }

            LagoonParentCard {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: root.wide ? 100 : -1
                compact: root.compact

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    LagoonParentIcon {
                        name: "lock"
                        size: 24
                    }
                    LagoonLabel {
                        Layout.fillWidth: true
                        role: "heading"
                        compact: root.compact
                        text: ParentWording.privacyHeading
                        wrapMode: Text.WordWrap
                    }
                }
                Paragraph {
                    text: ParentWording.privacySummary
                    font.weight: Font.Bold
                }
                Paragraph {
                    text: root.controller.goalsAvailable ? LagoonParentWording.privacyKeptGoals
                                                         : ParentWording.privacyKept
                }
                Paragraph {
                    text: ParentWording.privacyNever
                }
                Paragraph {
                    text: ParentWording.privacyDevice
                }
                Paragraph {
                    text: LagoonParentWording.privacyPolicyAt
                }
                Address {
                    objectName: "privacyAddress"
                    text: "iainchesworthlabs.com/snap-and-spell/privacy/"
                }
                Paragraph {
                    text: LagoonParentWording.supportAt
                }
                Address {
                    objectName: "supportAddress"
                    text: "iainchesworthlabs.com/snap-and-spell/support/"
                }
            }
        }
    }
}
