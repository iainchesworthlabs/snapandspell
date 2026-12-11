// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon
import SnapAndSpell.LagoonGallery

// The gallery's window (gallery/main.cpp).
Window {
    id: window

    property bool phone: false
    property bool night: false
    property bool reducedMotion: false
    property bool demo: false
    property string page: "board"

    signal demoFinished()

    width: phone ? 393 : 834
    // A tablet is taller than many desktop screens; the pages scroll.
    height: phone ? 852 : Math.min(1112, Screen.desktopAvailableHeight - 60)
    visible: true
    title: "Lagoon gallery"
    color: LagoonTheme.groundBottom

    Component.onCompleted: {
        LagoonTheme.colourScheme = window.night ? "dark" : "light";
        LagoonTheme.reducedMotion = window.reducedMotion;
    }

    LagoonGallery {
        id: gallery
        anchors.fill: parent
        page: window.page
        onDemoFinished: window.demoFinished()
    }

    // While the demo is timed a frame is asked for every time, also where nothing moves, so that a gap
    // between two frames is how long a frame took.
    FrameAnimation {
        running: window.demo
        onTriggered: window.requestUpdate()
    }

    Timer {
        // The window has to be on the screen before there is anything to time.
        interval: 800
        running: window.demo
        onTriggered: gallery.runDemo()
    }
}
