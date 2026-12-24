// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// Mode A's way in, in Lagoon (docs/design/lagoon/DESIGN.md, section 10: scan-camera,
// scan-no-camera, scan-check, scan-letter-picker). It takes the place of ScanScreen.qml: the same
// models, the same two signals and the same back(), and the same behaviour.
//
//   scan.ready    with a camera, its picture in the viewfinder, Capture and "Type in your board".
//                 With no camera (or one that is refused or broken), a picture that says so, the
//                 sentence that says why, "Type in your board" and "Try camera again", and for a refused
//                 camera "Open settings". A read that failed is said above the buttons.
//   scan.reading  the viewfinder with a notice over it; one frame is read on the device.
//   scan.check    LagoonCheckScreen, with the letter picker and the question about ringed tiles as
//                 sheets over the whole screen.
//
// The camera is on only in scan.ready: the screen starts it when it opens and stops it when it goes.
FocusScope {
    id: root

    required property ScanModel scan
    required property AssistModel assist

    // Back from scan.ready: out of Mode A.
    signal closed
    // "Start playing" has confirmed a board and the assistant has it.
    signal playRequested

    property bool rightToLeft: LagoonTheme.rightToLeft
    // False where the window draws the water itself, behind the safe area too.
    property bool showBackground: true
    // True while a grown-up who passed the parental gate is here. "Open settings" leaves the app, so
    // it is offered only then (docs/store/kids-category.md).
    property bool behindGate: false

    readonly property string scanState: root.scan.state
    readonly property bool cameraShown: root.scan.cameraAvailable
    readonly property bool cameraRunning: root.scan.cameraCapturing
    readonly property bool previewShown: cameraPreview.active
    readonly property string cameraMessage: ScanWording.cameraProblem(root.scan.cameraProblem)
    // The camera's absence is already in cameraMessage.
    readonly property string readMessage: root.scan.readProblem === "no_camera"
                                              ? "" : ScanWording.readProblem(root.scan.readProblem)
    readonly property int step: root.scanState === "check" ? 2 : 1
    readonly property bool mirrored: LayoutMirroring.enabled
    readonly property real checkYesPlayX: check.yesPlayX

    readonly property bool wide: width > height
    readonly property bool shortWindow: wide && height < 500
    readonly property bool compact: LagoonTheme.isCompact(Math.min(width, height))
    readonly property real edge: compact || shortWindow ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property bool bigText: LagoonTheme.textScale >= 1.3
    // The steps stand in the bar where it is wide enough for them and the title. A phone on its
    // side puts them there at big text too, naming only the current step: it has no height to spare.
    readonly property bool stepsInBar: wide && width >= 640 && (!bigText || shortWindow)
    // The frame, or the picture that says there is no camera to fill it.
    readonly property bool noCameraShown: root.scanState === "ready" && !root.cameraRunning
                                          && root.cameraMessage !== ""
    readonly property bool capturing: root.cameraShown && root.scanState === "ready"

    LayoutMirroring.enabled: root.rightToLeft
    LayoutMirroring.childrenInherit: true

    activeFocusOnTab: true

    Component.onCompleted: {
        // A screen that opens on `check` is one the person came back to; the camera stays off.
        if (root.scan.state === "ready") {
            root.scan.open();
        }
    }
    Component.onDestruction: root.scan.close()

    // A sheet closes first; then from the check screen, back to the frame; from the frame, out of
    // Mode A.
    function back() {
        if (check.askingRinged) {
            check.askingRinged = false;
            return;
        }
        if (check.picked >= 0) {
            check.picked = -1;
            return;
        }
        if (root.scanState === "check" || root.scanState === "reading") {
            root.scan.readAgain();
        } else {
            root.scan.close();
            root.closed();
        }
    }

    LagoonBackground {
        anchors.fill: parent
        visible: root.showBackground
    }

    ScanLagoonTopBar {
        id: bar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        compact: root.compact || root.shortWindow
        edge: root.edge
        title: root.scanState === "check" ? ScanWording.checkTitle
             : root.scanState === "reading" ? ScanWording.reading : LagoonScanWording.setUpTitle
        onBackRequested: root.back()

        Item {
            id: barSteps
            width: root.stepsInBar ? stepper.implicitWidth : 0
            height: root.stepsInBar ? stepper.implicitHeight : 0
        }
    }

    ScanLagoonStepper {
        id: stepper
        step: root.step
        compact: root.compact || root.shortWindow || (root.stepsInBar && root.width < 900)
        room: !root.stepsInBar ? root.width - 2 * root.edge : root.width * (root.bigText ? 0.3 : 0.5)
        x: root.stepsInBar ? (root.mirrored ? root.edge : root.width - width - root.edge)
                           : (root.width - width) / 2
        y: root.stepsInBar ? (bar.height - height) / 2 + 3 : bar.height + 2
        width: implicitWidth
        height: implicitHeight
    }

    // Everything under the bar and the steps.
    readonly property real stageTop: root.stepsInBar ? bar.height : stepper.y + stepper.height + (root.compact || root.shortWindow ? 6 : 12)

    // --- scan.ready and scan.reading, with the viewfinder ----------------------------
    Item {
        id: finderStage
        objectName: "finderStage"
        y: root.stageTop
        width: root.width
        height: root.height - y
        visible: root.scanState !== "check" && !root.noCameraShown

        readonly property real bottomGap: root.compact || root.shortWindow ? LagoonTheme.space3 : LagoonTheme.space4
        readonly property real sideWidth: Math.round(Math.min(420, Math.max(260, width * (root.shortWindow ? 0.46 : 0.34))))

        LagoonLabel {
            id: prompt
            role: "heading"
            compact: root.compact || root.shortWindow
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: LagoonTheme.groundInk
            text: ScanWording.readyTitle
            // While reading, the title and the notice over the frame say so.
            opacity: root.scanState === "reading" ? 0 : 1
            // Over the frame upright; with the buttons beside it.
            x: root.wide ? finderSide.x : root.edge
            y: root.wide ? Math.max(0, finderSide.y - height - LagoonTheme.space4) : 0
            width: root.wide ? finderStage.sideWidth : finderStage.width - 2 * root.edge
        }

        ScanLagoonViewfinder {
            id: finder
            compact: root.compact || root.shortWindow
            readonly property real areaWidth: root.wide ? finderStage.width - finderStage.sideWidth - 3 * root.edge
                                                        : finderStage.width - 2 * root.edge
            readonly property real areaTop: root.wide ? 4 : prompt.height + (root.compact ? 10 : 16)
            readonly property real areaHeight: Math.max(96, (root.wide ? finderStage.height - finderStage.bottomGap
                                                                       : finderSide.y - 20) - areaTop)
            // 4:3 where there is room for it, squarer where the window is tall.
            readonly property real aspect: Math.max(root.wide ? 0.9 : 0.75, Math.min(4 / 3, areaWidth / areaHeight))

            width: Math.min(areaWidth, areaHeight * aspect)
            height: root.wide ? Math.min(areaHeight, width / aspect)
                              : Math.min(areaHeight, width / Math.min(aspect, 1))
            x: root.wide ? (root.mirrored ? finderStage.width - root.edge - areaWidth : root.edge) + (areaWidth - width) / 2
                         : (finderStage.width - width) / 2
            y: areaTop + (areaHeight - height) / 2

            // The camera's picture: a VideoOutput where the kit has Qt Multimedia. Nothing is
            // recorded.
            Loader {
                id: cameraPreview
                anchors.fill: parent
                active: root.cameraRunning && root.scan.cameraSource !== null
                sourceComponent: Component {
                    CameraPreview {
                        camera: root.scan.cameraSource
                    }
                }
            }

            // With no picture yet, a board in the frame's place, so it says what goes there.
            Grid {
                objectName: "placeholderBoard"
                anchors.centerIn: parent
                visible: !root.cameraRunning
                columns: 4
                spacing: Math.max(4, finder.width * 0.014)
                rotation: -6
                LayoutMirroring.enabled: false

                Repeater {
                    model: 16

                    Rectangle {
                        width: Math.min(finder.width, finder.height) * 0.1
                        height: width
                        radius: width * LagoonTheme.tileRadiusShare
                        color: LagoonTheme.alpha(LagoonTheme.tile, 0.6)
                    }
                }
            }

            // While the frame is read.
            Rectangle {
                objectName: "readingNotice"
                anchors.fill: parent
                visible: root.scanState === "reading"
                color: LagoonTheme.alpha(LagoonTheme.scrim, 0.45)

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 2 * LagoonTheme.space4, readingText.implicitWidth + 48)
                    height: readingText.height + 28
                    radius: height / 2
                    color: LagoonTheme.paper

                    LagoonLabel {
                        id: readingText
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.parent.width - 2 * LagoonTheme.space6)
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        role: "buttonM"
                        compact: root.compact
                        text: ScanWording.reading
                    }
                }
            }
        }

        // A read that failed, and Capture with the typed board. With no way to capture (the
        // camera has not answered yet) the typed board takes the first place.
        ColumnLayout {
            id: finderSide
            width: root.wide ? finderStage.sideWidth : Math.min(560, finderStage.width - 2 * root.edge)
            x: root.wide ? (root.mirrored ? root.edge : finderStage.width - width - root.edge)
                         : (finderStage.width - width) / 2
            y: root.wide ? Math.max(prompt.height + LagoonTheme.space4,
                                    (finderStage.height - height) / 2 + (root.shortWindow ? 12 : 0))
                         : finderStage.height - height - finderStage.bottomGap - 6
            // Big text in a window that is not tall (900 x 620 at 150%) has the frame's hint and two
            // buttons that are 92 high to fit beside the title: the closer spacing is what keeps the
            // last button inside the window whatever a platform's font makes of the title.
            spacing: root.compact || root.shortWindow || (root.bigText && root.height < 700)
                     ? LagoonTheme.space3 : LagoonTheme.space4

            // How to hold the board for the best reading; the window that is short of room, or has large text, goes without.
            LagoonLabel {
                objectName: "framingHint"
                Layout.fillWidth: true
                visible: root.scanState === "ready" && !root.shortWindow && !root.bigText
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                role: "caption"
                color: LagoonTheme.groundInk
                text: ScanWording.readyHint
            }
            LagoonPanel {
                id: readNotice
                objectName: "readProblemNotice"
                Layout.fillWidth: true
                // Not the panel's own implicit width, which follows the text's.
                Layout.preferredWidth: 1
                Layout.preferredHeight: readText.implicitHeight + 2 * padding
                visible: root.readMessage !== ""
                kind: "card"
                padding: LagoonTheme.space3

                LagoonLabel {
                    id: readText
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    role: root.compact || root.shortWindow ? "caption" : "body"
                    text: root.readMessage
                }
            }
            // Kept in place while the frame is read, so that the frame does not jump.
            ScanLagoonButton {
                Layout.fillWidth: true
                visible: root.capturing || root.scanState === "reading"
                opacity: root.capturing ? 1 : 0
                enabled: root.capturing
                kind: "primary"
                target: "main"
                compact: root.compact || root.shortWindow || root.bigText
                glyph: "camera"
                text: ScanWording.capture
                onClicked: root.scan.capture()
            }
            ScanLagoonButton {
                Layout.fillWidth: true
                opacity: root.scanState === "ready" ? 1 : 0
                enabled: root.scanState === "ready"
                visible: root.scanState !== "check"
                kind: root.capturing || root.scanState === "reading" ? "secondary" : "primary"
                target: root.capturing || root.scanState === "reading" ? "child" : "main"
                compact: root.compact || root.shortWindow || root.bigText
                glyph: "keyboard"
                text: ScanWording.typeBoard
                onClicked: root.scan.typeBoard()
            }
        }
    }

    // --- scan.ready with no camera --------------------------------------------------
    Item {
        id: noCameraStage
        objectName: "noCameraStage"
        y: root.stageTop
        width: root.width
        height: root.height - y
        visible: root.noCameraShown

        readonly property real bottomGap: root.compact || root.shortWindow ? LagoonTheme.space3 : LagoonTheme.space5
        readonly property real cardWidth: Math.round(Math.min(498, Math.max(300, width * (root.shortWindow ? 0.58 : 0.46))))
        // The words on a card beside the picture; on the water under it.
        readonly property bool carded: root.wide

        ScanLagoonNoCameraArt {
            objectName: "noCameraPicture"
            readonly property real areaWidth: root.wide ? noCameraStage.width - noCameraStage.cardWidth - 3 * root.edge
                                                        : noCameraStage.width - 2 * root.edge
            readonly property real areaHeight: root.wide ? noCameraStage.height - noCameraStage.bottomGap : words.y - 8
            width: Math.min(areaWidth, 480)
            height: Math.max(0, Math.min(areaHeight, width * 220 / 340))
            visible: height >= 80
            x: root.wide ? (root.mirrored ? noCameraStage.width - root.edge - areaWidth : root.edge) + (areaWidth - width) / 2
                         : (noCameraStage.width - width) / 2
            y: (areaHeight - height) / 2
        }

        LagoonPanel {
            visible: noCameraStage.carded
            x: words.x - padding
            y: words.y - padding
            width: words.width + 2 * padding
            height: words.height + choices.height + words.gap + 2 * padding + 6
            compact: root.compact || root.shortWindow
            padding: root.shortWindow ? LagoonTheme.space3 : LagoonTheme.space6
        }

        // The headline and the sentence scroll where the window is too short for them; the
        // buttons under them do not.
        Flickable {
            id: words
            objectName: "noCameraWords"
            readonly property real gap: root.compact || root.shortWindow ? LagoonTheme.space3 : LagoonTheme.space5
            readonly property real inset: noCameraStage.carded ? (root.shortWindow ? LagoonTheme.space3 : LagoonTheme.space6) : 0
            // What the window leaves above the buttons.
            readonly property real most: noCameraStage.height - choices.height - gap - noCameraStage.bottomGap - 2 * inset - 12

            width: noCameraStage.carded ? noCameraStage.cardWidth - 2 * inset
                                        : Math.min(560, noCameraStage.width - 2 * root.edge)
            height: Math.max(0, Math.min(wordsColumn.implicitHeight, most))
            x: noCameraStage.carded
               ? (root.mirrored ? root.edge + inset : noCameraStage.width - root.edge - inset - width)
               : (noCameraStage.width - width) / 2
            y: noCameraStage.carded
               ? Math.max(inset, (noCameraStage.height - noCameraStage.bottomGap - height - gap - choices.height) / 2)
               : choices.y - gap - height
            contentWidth: width
            contentHeight: wordsColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            interactive: contentHeight > height + 0.5

            ColumnLayout {
                id: wordsColumn
                width: words.width
                spacing: root.compact || root.shortWindow ? LagoonTheme.space2 : LagoonTheme.space4

                LagoonLabel {
                    objectName: "noCameraHeadline"
                    Layout.fillWidth: true
                    role: "title"
                    compact: root.compact || root.shortWindow
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: noCameraStage.carded ? LagoonTheme.text : LagoonTheme.groundInk
                    text: LagoonScanWording.cameraHeadline(root.scan.cameraProblem)
                }
                LagoonLabel {
                    Layout.fillWidth: true
                    role: root.shortWindow ? "caption" : "body"
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: noCameraStage.carded ? LagoonTheme.text : LagoonTheme.groundInk
                    text: root.cameraMessage
                }
                LagoonLabel {
                    Layout.fillWidth: true
                    visible: text !== ""
                    role: root.shortWindow ? "caption" : "body"
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: noCameraStage.carded ? LagoonTheme.text : LagoonTheme.groundInk
                    text: root.readMessage
                }
            }
        }

        // The typed board is the way on; the camera can be looked for again.
        GridLayout {
            id: choices
            // A phone on its side has no height for a third row, and at big text no width for two
            // buttons in one: there "Try camera again" goes, as coming back from the settings
            // tries the camera anyway.
            readonly property bool settingsOffered: root.behindGate && root.scan.canOpenCameraSettings
            readonly property bool settingsAlone: settingsOffered && root.shortWindow && root.bigText
            readonly property bool paired: settingsOffered && root.shortWindow && !root.bigText
            width: words.width
            x: words.x
            y: noCameraStage.carded ? words.y + words.height + words.gap
                                    : noCameraStage.height - height - noCameraStage.bottomGap - 6
            columns: paired ? 2 : 1
            columnSpacing: LagoonTheme.space2
            rowSpacing: root.shortWindow ? LagoonTheme.space2 : LagoonTheme.space4

            ScanLagoonButton {
                Layout.fillWidth: true
                Layout.columnSpan: choices.columns
                kind: "primary"
                target: root.shortWindow && root.bigText ? "child" : "main"
                compact: root.compact || root.shortWindow
                onLight: noCameraStage.carded
                glyph: "keyboard"
                text: ScanWording.typeBoard
                onClicked: root.scan.typeBoard()
            }
            ScanLagoonButton {
                id: settingsButton
                objectName: "openSettings"
                Layout.fillWidth: true
                Layout.fillHeight: choices.paired
                Layout.preferredWidth: 1
                visible: choices.settingsOffered
                target: root.shortWindow ? "grownUp" : "child"
                compact: root.compact || root.shortWindow
                onLight: noCameraStage.carded
                glyph: "settings"
                text: LagoonScanWording.openSettings
                onClicked: root.scan.openCameraSettings()
            }
            ScanLagoonButton {
                Layout.fillWidth: true
                Layout.fillHeight: choices.paired
                Layout.preferredWidth: 1
                visible: !choices.settingsAlone
                target: root.shortWindow ? "grownUp" : "child"
                compact: root.compact || root.shortWindow
                onLight: noCameraStage.carded
                glyph: "retry"
                text: ScanWording.tryCameraAgain
                onClicked: root.scan.retryCamera()
            }
        }
    }

    // --- scan.check ------------------------------------------------------------------
    LagoonCheckScreen {
        id: check
        y: root.stageTop
        width: root.width
        height: root.height - y
        visible: root.scanState === "check"
        scan: root.scan
        assist: root.assist
        onPlayRequested: root.playRequested()
    }

    // --- the sheets ------------------------------------------------------------------
    LagoonLetterPicker {
        anchors.fill: parent
        scan: root.scan
        picked: check.picked
        onChosen: check.picked = -1
        onDismissed: check.picked = -1
    }

    LagoonRingedQuestion {
        anchors.fill: parent
        open: check.askingRinged
        onCheckThem: check.askingRinged = false
        onPlayAnyway: {
            check.askingRinged = false;
            check.play();
        }
    }
}
