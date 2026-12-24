// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import SnapAndSpell.Lagoon

// What Pip says: one sentence on paper with a tail toward Pip (docs/design/lagoon/DESIGN.md, section 7).
// It is the live region: a new sentence is announced politely to a screen reader. For a child who cannot
// read it yet it is also said aloud: `voiced` says each sentence as it is shown, say() says one when the
// owner knows the moment, and a press on the bubble (or on Pip, whose owner calls again()) says it once
// more. Whether anything is heard is the parent's Sound setting. The tail and the lip are drawn outside
// the item's size.
Item {
    id: root

    property string text
    // "start": toward Pip on the leading side. "down": at the bottom.
    property string tail: "start"
    property bool compact: false
    property real maximumWidth: 400
    // Where there is a height it may not pass, the sentence is drawn smaller until it fits. 0 is
    // no limit.
    property real maximumHeight: 0
    // Says `aloud` by itself, whenever the bubble comes into view and whenever the sentence changes.
    property bool voiced: false
    // What is heard, where that is not what is written: the letters of a trace are not said, for a voice
    // gives their names and not their sounds.
    property string aloud: root.text
    // From showing a sentence to saying it: the screen has arrived, the word just found has begun (it
    // goes first), and of sentences that follow at once only the last is said.
    property int sayAfter: 350

    readonly property real paddingX: root.compact ? 14 : 20
    readonly property real paddingY: root.maximumHeight > 0 ? 4 : root.compact ? 10 : 14
    readonly property real radius: root.compact ? LagoonTheme.radiusM : LagoonTheme.radiusL
    readonly property real lip: 5
    readonly property real tailSide: 20

    function say(line) {
        sayTimer.line = line;
        if (line === "")
            sayTimer.stop();
        else
            sayTimer.restart();
    }
    // The child asked to hear it once more.
    function again() {
        sayTimer.stop();
        if (root.aloud !== "")
            LagoonTheme.cue("line-now", root.aloud);
    }

    implicitWidth: label.width + 2 * root.paddingX
    implicitHeight: label.height + 2 * root.paddingY

    Accessible.role: Accessible.StaticText
    Accessible.name: root.text

    onTextChanged: {
        if (root.text !== "")
            root.Accessible.announce(root.text, Accessible.Polite);
    }
    onAloudChanged: {
        if (root.voiced && root.visible)
            root.say(root.aloud);
    }
    onVisibleChanged: {
        if (!root.visible)
            sayTimer.stop();
        else if (root.voiced)
            root.say(root.aloud);
    }
    Component.onCompleted: {
        if (root.voiced && root.visible)
            root.say(root.aloud);
    }

    Timer {
        id: sayTimer
        property string line: ""
        interval: root.sayAfter
        onTriggered: LagoonTheme.cue("line", sayTimer.line)
    }

    TapHandler {
        onTapped: root.again()
    }

    // The width the sentence would take on one line. Measured apart from the label, whose own width
    // depends on it.
    LagoonLabel {
        id: measure
        visible: false
        decorative: true
        role: "speech"
        compact: root.compact
        text: root.text
    }

    // The height the sentence takes at its full size, wrapped.
    LagoonLabel {
        id: wrapped
        visible: false
        decorative: true
        role: "speech"
        compact: root.compact
        text: root.text
        width: label.width
        wrapMode: Text.Wrap
    }

    Rectangle {
        y: root.lip
        width: root.width
        height: root.height
        radius: root.radius
        color: LagoonTheme.alpha(LagoonTheme.shadow, LagoonTheme.panelLipOpacity)
    }

    // A square on its corner, half under the paper.
    Rectangle {
        readonly property bool down: root.tail === "down"

        x: down ? (root.width - width) / 2
                : LagoonTheme.rightToLeft ? root.width - 11 : -9
        y: down ? root.height - 12 : (root.height - height) / 2
        width: root.tailSide
        height: root.tailSide
        radius: 4
        rotation: 45
        antialiasing: true
        color: LagoonTheme.paper
    }

    Rectangle {
        width: root.width
        height: root.height
        radius: root.radius
        color: LagoonTheme.paper
    }

    LagoonLabel {
        id: label
        x: root.paddingX
        y: root.paddingY
        width: Math.max(0, Math.min(Math.ceil(measure.implicitWidth), root.maximumWidth - 2 * root.paddingX))
        height: root.maximumHeight > 0 ? Math.min(wrapped.implicitHeight, root.maximumHeight - 2 * root.paddingY)
                                       : implicitHeight
        fontSizeMode: root.maximumHeight > 0 ? Text.Fit : Text.FixedSize
        minimumPixelSize: LagoonTheme.minTextSize
        role: "speech"
        compact: root.compact
        text: root.text
        wrapMode: Text.Wrap
        decorative: true
    }
}
