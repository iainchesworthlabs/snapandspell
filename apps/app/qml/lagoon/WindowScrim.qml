// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// The dimming behind a sheet: the whole window, whatever area the sheet itself was given. A screen
// is shown inside the device's safe area (SafeStage), so a scrim that merely fills its parent would
// leave the notch, the status bar and the home-indicator strips undimmed. This one measures the
// window and covers it, and the press that lands anywhere on it is the scrim's.
Rectangle {
    id: root

    color: LagoonTheme.scrim

    function cover() {
        const window = root.Window.window;
        if (!root.parent || !window) {
            return;
        }
        const origin = root.parent.mapFromItem(null, 0, 0);
        root.x = origin.x;
        root.y = origin.y;
        root.width = window.width;
        root.height = window.height;
    }

    Connections {
        target: root.parent
        function onWidthChanged() { root.cover(); }
        function onHeightChanged() { root.cover(); }
        function onXChanged() { root.cover(); }
        function onYChanged() { root.cover(); }
    }
    Connections {
        target: root.Window.window
        function onWidthChanged() { root.cover(); }
        function onHeightChanged() { root.cover(); }
    }
    Window.onWindowChanged: root.cover()
    Component.onCompleted: root.cover()
}
