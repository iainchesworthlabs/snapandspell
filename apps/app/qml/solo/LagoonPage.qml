// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell

// One page of a Lagoon screen: it arrives when `shown` turns true and fades out when it turns false
// (LagoonEntrance). A page that is not shown takes no input and, once gone, is not drawn.
Item {
    id: root

    property bool shown: false
    // How it arrives: "forward", "back" or "sheet".
    property string arrives: "forward"
    default property alias content: holder.data

    readonly property bool moving: entrance.running

    enabled: root.shown
    visible: body.opacity > 0

    onShownChanged: {
        if (root.shown)
            entrance.enter(root.arrives);
        else
            entrance.leave();
    }
    Component.onCompleted: entrance.rest(root.shown)

    Item {
        id: body
        width: root.width
        height: root.height
        opacity: 0

        Item {
            id: holder
            anchors.fill: parent
        }
    }

    LagoonEntrance {
        id: entrance
        target: body
    }
}
