// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell.Lagoon

// The parent area in Lagoon (docs/design/lagoon/DESIGN.md): the gate, then the dashboard, settings, about
// and licences. It takes ParentArea.qml's place.
//
// Every way out of this screen shuts the gate, the dashboard's "Play with a real board" included: the
// device is often handed to the child at the scanner or the real board, and Back from there must land
// on the gate, not in the grown-ups' pages.
//
// The look follows LagoonTheme (reducedMotion, textScale, colourScheme, rightToLeft, language), which
// whoever shows the screen binds to the parent's settings.
FocusScope {
    id: root

    required property var controller
    property var scanModel: null
    property var assistModel: null
    // The application's feedback engine, which tells the settings page the name of the voice that says
    // the words and whether the device can vibrate. Null in a stub shell, where there is neither.
    property var feedback: null

    property string page: "dashboard"
    property bool rightToLeft: false
    // False where the window draws the water itself, behind the safe area too.
    property bool showBackground: true

    signal closed
    signal scanRequested

    readonly property real backButtonX: root.rightToLeft
                                          ? root.width - bar.edge - bar.backItem.width / 2
                                          : bar.edge + bar.backItem.width / 2
    readonly property bool mirrored: LayoutMirroring.enabled
    // The page on show: the gate, or one of the four.
    readonly property Item current: screen.item as Item

    LayoutMirroring.enabled: root.rightToLeft
    LayoutMirroring.childrenInherit: true

    // The visible way back, Escape and the system back. A reset that is asking closes first, as
    // Keep does.
    function back() {
        if (sheet.active) {
            sheet.keep();
            return;
        }
        root.controller.lock();
        root.page = "dashboard";
        root.closed();
    }

    function show(id) {
        root.page = id;
        if (id === "dashboard") {
            root.controller.refresh();
        }
    }

    focus: true

    LagoonBackground {
        anchors.fill: parent
        visible: root.showBackground
    }

    LagoonParentBar {
        id: bar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        title: ParentWording.parentArea
        upright: root.height > root.width
        current: root.page
        tabs: root.controller.unlocked
            ? [{id: "dashboard", label: ParentWording.tabDashboard},
               {id: "settings", label: ParentWording.tabSettings},
               {id: "about", label: ParentWording.tabAbout},
               {id: "licences", label: ParentWording.tabLicences}]
            : []
        onBack: root.back()
        onTabSelected: id => root.show(id)
    }

    Loader {
        id: screen
        anchors.top: bar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        focus: true

        sourceComponent: {
            if (!root.controller.unlocked) {
                return gate;
            }
            switch (root.page) {
            case "settings":
                return settings;
            case "about":
                return about;
            case "licences":
                return licences;
            default:
                return dashboard;
            }
        }

        onLoaded: (item as Item).forceActiveFocus()
    }

    Component {
        id: gate
        LagoonParentGate {
            controller: root.controller
        }
    }
    Component {
        id: dashboard
        LagoonParentDashboard {
            controller: root.controller
            onScanRequested: {
                root.scanRequested();
                root.controller.lock();
            }
            onPlayRequested: root.back()
            onLevelRequested: root.show("settings")
        }
    }
    Component {
        id: settings
        LagoonParentSettings {
            controller: root.controller
            // Asked when the page is made, not before: naming the voice makes the engine.
            voiceName: root.feedback ? root.feedback.voiceName : ""
            pipVoiceName: root.feedback ? root.feedback.lineVoiceName ?? "" : ""
            canVibrate: root.feedback ? root.feedback.canVibrate : false
        }
    }
    Component {
        id: about
        LagoonParentAbout {
            controller: root.controller
        }
    }
    Component {
        id: licences
        LagoonParentLicences {
            controller: root.controller
        }
    }

    // The second step of a reset, over the whole area, bar and all.
    Loader {
        id: sheet
        anchors.fill: parent
        z: 10
        readonly property var settingsPage: screen.item as LagoonParentSettings
        active: settingsPage !== null && settingsPage.asking !== ""

        function keep() {
            (screen.item as Item).forceActiveFocus();
            sheet.settingsPage.keep();
        }

        sourceComponent: LagoonParentResetSheet {
            label: sheet.settingsPage && sheet.settingsPage.asking === "stars" ? ParentWording.resetStars
                                                                               : ParentWording.resetBoards
            says: {
                const stars = sheet.settingsPage && sheet.settingsPage.asking === "stars";
                if (root.controller.goalsAvailable) {
                    return stars ? LagoonParentWording.resetStarsSaysGoals : LagoonParentWording.resetBoardsSaysGoals;
                }
                return stars ? ParentWording.resetStarsSays : ParentWording.resetBoardsSays;
            }
            onKept: sheet.keep()
            onCleared: {
                (screen.item as Item).forceActiveFocus();
                sheet.settingsPage.confirm();
            }
        }
        onLoaded: (item as Item).forceActiveFocus()
    }

    Keys.onEscapePressed: event => {
        root.back();
        event.accepted = true;
    }

    onVisibleChanged: {
        if (!root.visible && root.controller) {
            root.controller.lock();
        }
    }
    Component.onDestruction: {
        if (root.controller) {
            root.controller.lock();
        }
    }
}
