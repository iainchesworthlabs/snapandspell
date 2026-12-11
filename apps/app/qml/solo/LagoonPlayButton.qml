// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// The kit's button with the two pictures its icon set does not have, "home" and "shake". `glyph`
// names one of them; any other button sets `iconName` as usual.
LagoonButton {
    id: root

    property string glyph: ""

    readonly property var glyphs: ({
            "home": "M3.5 11 L12 4 L20.5 11 M6 9.5 V20 H18 V9.5",
            "shake": "M9.5 5 L16 6.5 L14.5 19 L8 17.5 Z M4 8.5 V15.5 M20 8.5 V15.5"
        })
    readonly property real glyphSize: root.target === "main" ? 34 : 26

    // Beside the kit's centred label, which is moved over to make room.
    leftPadding: root.glyph !== "" && !LagoonTheme.rightToLeft ? root.glyphSize + root.gap : 0
    rightPadding: root.glyph !== "" && LagoonTheme.rightToLeft ? root.glyphSize + root.gap : 0

    readonly property Item words: root.contentItem

    Shape {
        id: picture
        // The label's width, read off the kit's own row, so the two stay centred together.
        readonly property Item label: root.words && root.words.children.length > 0 ? root.words.children[0] : null
        readonly property real labelWidth: label ? label.width : 0
        readonly property real total: root.glyphSize + root.gap + labelWidth

        visible: root.glyph !== ""
        width: 24
        height: 24
        scale: root.glyphSize / 24
        transformOrigin: Item.TopLeft
        x: LagoonTheme.rightToLeft ? (root.width + total) / 2 - root.glyphSize : (root.width - total) / 2
        y: (root.height - root.glyphSize) / 2 + root.sink
        z: 1
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.ink
            strokeWidth: 2.6
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.glyphs[root.glyph] ?? "" }
        }
    }
}
