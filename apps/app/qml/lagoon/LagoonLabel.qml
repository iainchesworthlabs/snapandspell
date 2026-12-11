// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// The one text of Lagoon. It says what the text is (`role`, one of LagoonTheme.typeRoles) and the theme
// decides the face, size, weight and line height. `compact` takes the phone size.
Text {
    id: root

    property string role: "body"
    property bool compact: false
    // The size in px; set this rather than font.pixelSize to override the role's.
    property real size: LagoonTheme.textSize(root.role, root.compact)
    property real lineRatio: LagoonTheme.typeRoles[root.role].line
    property bool decorative: false

    readonly property bool isHeading: root.role === "display" || root.role === "title" || root.role === "heading"

    color: LagoonTheme.text
    font.family: LagoonTheme.textFace(root.role)
    font.pixelSize: Math.max(1, Math.round(root.size))
    font.weight: LagoonTheme.typeRoles[root.role].weight
    // No ligatures: a child learning to read should see each letter on its own.
    font.features: root.role === "numeral" ? {"tnum": 1, "liga": 0, "clig": 0} : ({"liga": 0, "clig": 0})
    lineHeight: Math.round(root.lineRatio * root.size)
    lineHeightMode: Text.FixedHeight

    Accessible.ignored: root.decorative
    Accessible.role: root.isHeading ? Accessible.Heading : Accessible.StaticText
    Accessible.name: root.text
}
