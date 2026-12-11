// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// The kit's button, with two things the scanner needs and the kit's does not do: an icon from
// ScanLagoonIcon (`glyph`), and a label that wraps onto a second line makes the button taller
// instead of running out of it (a long word at 150% text on a phone).
LagoonButton {
    id: root

    property string glyph: ""
    // The kit makes a button with an icon and no text round.
    iconName: glyph
    readonly property real glyphSize: round ? Math.round(targetHeight * 0.45)
                                            : target === "main" ? (compact ? 28 : 34)
                                            : target === "child" ? (compact ? 22 : 26) : 20
    readonly property real glyphRoom: glyph === "" ? 0 : glyphSize + (text === "" ? 0 : gap)
    readonly property real tight: !compact ? sidePadding
                                  : target === "grownUp" ? LagoonTheme.space2 + 2 : LagoonTheme.space3

    implicitWidth: round ? targetHeight
                         : Math.max(targetHeight, Math.ceil(glyphRoom + words.implicitWidth) + 2 * tight)
    implicitHeight: Math.max(targetHeight, (words.visible ? words.implicitHeight : 0) + 2 * LagoonTheme.space2)

    contentItem: Item {
        Row {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: root.sink
            spacing: root.gap
            LayoutMirroring.enabled: LagoonTheme.rightToLeft

            ScanLagoonIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.glyph !== ""
                name: root.glyph
                size: root.glyphSize
                color: root.ink
            }
            LagoonLabel {
                id: words
                anchors.verticalCenter: parent.verticalCenter
                visible: root.text !== ""
                role: root.textRole
                compact: root.compact
                text: root.text
                color: root.ink
                decorative: true
                readonly property real room: root.width - 2 * LagoonTheme.space2 - root.glyphRoom
                width: room > 0 ? Math.min(implicitWidth, Math.ceil(room)) : implicitWidth
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
