// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import SnapAndSpell.Lagoon

// The letter picker in Lagoon (LetterPicker.qml's behaviour): a sheet with the reader's other
// thoughts first, then A to Z with the tile's letter marked, "Qu", and a field for a tile of two or
// three letters. It holds no state about the tile: `picked` is the check screen's, `scan` is the
// model the letter is written to, and `chosen` and `dismissed` tell the owner what happened. A
// letter the model refuses leaves the picker open.
ScanLagoonSheet {
    id: root

    required property ScanModel scan
    // The tile being corrected, or -1 when the picker is closed.
    property int picked: -1

    signal chosen
    signal dismissed

    readonly property var alphabet: "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("")
    readonly property string current: root.picked >= 0 && root.picked < root.scan.letters.length
                                      ? root.scan.letters[root.picked] : ""
    readonly property real gap: compact ? 6 : LagoonTheme.space2
    readonly property real inner: Math.max(0, bodyWidth - 14)
    // Seven across on a tablet and six on a phone; a short wide window takes as many as fit, so
    // that the alphabet is in view.
    readonly property int most: height < 500 && width > height ? 13 : compact ? 6 : 7
    readonly property int columns: Math.max(4, Math.min(most, Math.floor((inner + gap) / (LagoonTheme.targetMin + gap))))
    readonly property real keyWidth: Math.floor((inner - (columns - 1) * gap) / columns)
    readonly property real keyHeight: Math.max(LagoonTheme.targetMin, compact || height < 500 ? 48 : 60,
                                               LagoonTheme.textSize("word", compact) * 1.5)

    open: root.picked >= 0
    title: ScanWording.pickerTitle
    onClose: root.dismissed()
    // Letters typed for one tile and not used are not offered to the next.
    onPickedChanged: otherLetters.text = ""

    function choose(letters) {
        if (root.picked < 0) {
            return;
        }
        if (root.scan.setTile(root.picked, letters)) {
            root.chosen();
        }
    }

    component Key: T.AbstractButton {
        id: key

        property string label: ""
        property string accessibleName: label
        property bool on: false
        property real textSize: LagoonTheme.textSize("word", false)

        implicitWidth: Math.max(LagoonTheme.targetMin, keyText.implicitWidth + 24)
        implicitHeight: LagoonTheme.targetMin
        focusPolicy: Qt.StrongFocus
        activeFocusOnTab: true

        Accessible.role: Accessible.Button
        Accessible.name: key.accessibleName
        Accessible.checked: key.on
        Accessible.onPressAction: key.clicked()
        Keys.onReturnPressed: key.clicked()
        Keys.onEnterPressed: key.clicked()

        background: Item {
            Rectangle {
                y: 3
                width: parent.width
                height: parent.height
                radius: LagoonTheme.radiusS
                color: LagoonTheme.edge
            }
            Rectangle {
                y: key.down ? 2 : 0
                width: parent.width
                height: parent.height
                radius: LagoonTheme.radiusS
                color: key.on ? LagoonTheme.selected : LagoonTheme.paper
                border.width: key.on ? LagoonTheme.edgeSelected : LagoonTheme.edgeControl
                border.color: key.on ? LagoonTheme.text : LagoonTheme.edge

                LagoonIcon {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 4
                    visible: key.on
                    name: "check"
                    size: 14
                    color: LagoonTheme.selectedInk
                }
            }
            Rectangle {
                anchors.fill: parent
                anchors.margins: -(LagoonTheme.focusWidth + 1)
                radius: LagoonTheme.radiusS + LagoonTheme.focusWidth
                color: "transparent"
                border.width: LagoonTheme.focusWidth
                border.color: LagoonTheme.focus
                visible: key.visualFocus
            }
        }
        contentItem: Item {
            LagoonLabel {
                id: keyText
                anchors.centerIn: parent
                anchors.verticalCenterOffset: key.down ? 2 : 0
                decorative: true
                role: "word"
                size: key.textSize
                lineRatio: 1.2
                text: key.label
                color: key.on ? LagoonTheme.selectedInk : LagoonTheme.text
            }
        }
    }

    // The reader's other thoughts, best first.
    ColumnLayout {
        visible: suggestions.count > 0
        Layout.fillWidth: true
        spacing: LagoonTheme.space2

        LagoonLabel {
            Layout.fillWidth: true
            role: "label"
            text: ScanWording.pickerSuggestions
            wrapMode: Text.WordWrap
        }
        Flow {
            Layout.fillWidth: true
            spacing: LagoonTheme.space3

            Repeater {
                id: suggestions
                model: root.picked >= 0 ? root.scan.alternatives(root.picked) : []

                Key {
                    id: suggestion
                    required property string modelData
                    width: Math.max(root.compact ? 80 : 96, implicitWidth)
                    height: root.keyHeight + (root.height < 500 ? 0 : 8)
                    label: suggestion.modelData
                    textSize: LagoonTheme.textSize("word", root.compact) * 1.15
                    onClicked: root.choose(suggestion.modelData)
                }
            }
        }
    }

    Grid {
        Layout.fillWidth: true
        columns: root.columns
        spacing: root.gap

        Repeater {
            model: root.alphabet

            Key {
                id: letterKey
                required property string modelData
                width: root.keyWidth
                height: root.keyHeight
                label: letterKey.modelData
                on: root.current === letterKey.modelData
                onClicked: root.choose(letterKey.modelData)
            }
        }
    }

    // "Qu" is one die face; the field is for anything else the die says. In a row where the field
    // then has room, one above the other where it has not.
    GridLayout {
        id: otherRow
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        columnSpacing: root.gap + 2
        rowSpacing: root.gap + 4
        readonly property bool stacked: root.inner - quKey.implicitWidth - useKey.implicitWidth - 2 * columnSpacing < 120
        columns: stacked ? 1 : 3

        Key {
            id: quKey
            Layout.fillWidth: otherRow.stacked
            Layout.preferredHeight: root.keyHeight
            label: ScanWording.pickerQu
            on: root.current === "QU"
            onClicked: root.choose("QU")
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(root.keyHeight, otherLetters.implicitHeight + 12)
            radius: LagoonTheme.radiusS
            color: LagoonTheme.paper
            border.width: otherLetters.activeFocus ? LagoonTheme.focusWidth : LagoonTheme.edgeControl
            border.color: otherLetters.activeFocus ? LagoonTheme.focus : LagoonTheme.edge

            TextInput {
                id: otherLetters
                anchors.fill: parent
                anchors.leftMargin: LagoonTheme.space3
                anchors.rightMargin: LagoonTheme.space3
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment: TextInput.AlignHCenter
                font.family: LagoonTheme.readingFont
                font.pixelSize: Math.round(LagoonTheme.textSize("word", root.compact))
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
                color: LagoonTheme.text
                maximumLength: 3
                // The letters as they are typed: no keyboard's own idea of the word, and nothing
                // that a tile cannot hold.
                inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhUppercaseOnly | Qt.ImhLatinOnly
                validator: RegularExpressionValidator { regularExpression: /[A-Za-z]{1,3}/ }
                selectByMouse: true
                clip: true
                activeFocusOnTab: true
                Accessible.role: Accessible.EditableText
                Accessible.name: ScanWording.pickerOther
                onAccepted: root.choose(otherLetters.text)

                // The field says what it is for while it is empty.
                LagoonLabel {
                    anchors.fill: parent
                    visible: otherLetters.text.length === 0 && !otherLetters.preeditText
                    decorative: true
                    role: "caption"
                    color: LagoonTheme.textSoft
                    text: ScanWording.pickerOther
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: LagoonTheme.minTextSize
                }
            }
        }

        ScanLagoonButton {
            id: useKey
            Layout.fillWidth: otherRow.stacked
            target: "grownUp"
            kind: "primary"
            onLight: true
            enabled: otherLetters.text.length > 0
            text: ScanWording.useLetters
            onClicked: root.choose(otherLetters.text)
        }
    }
}
