// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import SnapAndSpell.Lagoon

// One choice among a few, in a row that wraps. Each option is {value, label} and may carry
// `enabled: false`. To assistive technology the whole is a group named `title`, and each option a radio
// button named "<title>: <label>".
Flow {
    id: root

    property var options: []
    property var current
    property string title
    property bool compact: false
    // The width the options would take on one line, for the row that decides where to put them.
    property real naturalWidth: 0

    signal chosen(var value)

    spacing: compact ? 6 : LagoonTheme.space2

    Accessible.role: Accessible.Grouping
    Accessible.name: root.title

    function measure() {
        let total = 0;
        for (let i = 0; i < repeater.count; ++i) {
            const option = repeater.itemAt(i);
            if (option) {
                total += option.implicitWidth + (i > 0 ? root.spacing : 0);
            }
        }
        root.naturalWidth = Math.ceil(total);
    }

    // By index, so that a setting that changes the labels or the values does not make new buttons and
    // take the keyboard's place away with the old ones.
    Repeater {
        id: repeater
        model: root.options.length
        onItemAdded: root.measure()
        onItemRemoved: root.measure()

        LagoonParentOption {
            required property int index
            readonly property var option: root.options[index] ?? ({label: ""})
            compact: root.compact
            label: option.label
            chosen: root.current === option.value
            enabled: option.enabled === undefined || option.enabled
            accessibleName: root.title.length > 0 ? root.title + ": " + option.label : option.label
            width: root.width > 0 ? Math.min(implicitWidth, root.width) : implicitWidth
            onClicked: root.chosen(option.value)
            onImplicitWidthChanged: root.measure()
        }
    }
}
