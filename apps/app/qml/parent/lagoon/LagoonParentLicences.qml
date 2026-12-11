// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import SnapAndSpell.Lagoon

// The licences: a short summary, then the full third-party notices of this build in a box with a scroll
// of its own. Beside each other in a wide window, one above the other in an upright one; a window too
// low for both (a small phone at a large text size) scrolls the page, and the box keeps a useful height.
Flickable {
    id: root

    required property var controller

    readonly property bool wide: width > height && width >= 900
    readonly property bool compact: LagoonTheme.isCompact(width)
    readonly property real edge: compact ? LagoonTheme.screenEdgeCompact : LagoonTheme.screenEdge
    readonly property real gap: compact ? LagoonTheme.space3 : 20
    readonly property real boxLeast: 240

    contentWidth: width
    contentHeight: wide ? Math.max(height, summary.height + 2 * edge)
                        : Math.max(height, summary.height + gap + boxLeast + edge + LagoonTheme.space2)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height + 1

    component Paragraph: LagoonLabel {
        Layout.fillWidth: true
        size: LagoonTheme.textSize("body", false) - (root.compact ? 2 : 0)
        wrapMode: Text.WordWrap
    }

    LagoonParentCard {
        id: summary
        x: root.wide ? (root.LayoutMirroring.enabled ? root.width - root.edge - width : root.edge)
                     : (root.width - width) / 2
        y: LagoonTheme.space2
        width: root.wide ? 370 : Math.min(root.width - 2 * root.edge, 720)
        height: implicitHeight
        compact: root.compact
        title: ParentWording.licencesHeading

        Paragraph {
            text: ParentWording.licenceNotice
        }
        Paragraph {
            text: ParentWording.licenceParts
        }
        Paragraph {
            text: ParentWording.licencesFull
        }
    }

    // The full notices: the same text as NOTICES.txt beside the programs, embedded as
    // :/notices/NOTICES.txt (cmake/Notices.cmake).
    Rectangle {
        id: box
        objectName: "licencesBox"
        x: root.wide ? (root.LayoutMirroring.enabled ? root.edge : summary.width + root.edge + LagoonTheme.space5)
                     : summary.x
        y: root.wide ? summary.y : summary.y + summary.height + root.gap
        width: root.wide ? root.width - summary.width - 2 * root.edge - LagoonTheme.space5 : summary.width
        height: root.contentHeight - y - root.edge
        radius: LagoonTheme.radiusM
        color: LagoonTheme.paper
        border.width: LagoonTheme.edgeControl
        border.color: LagoonTheme.edge

        Flickable {
            id: notices
            objectName: "licencesView"
            anchors.fill: parent
            anchors.margins: root.compact ? LagoonTheme.space3 : LagoonTheme.space4
            anchors.rightMargin: LagoonTheme.space5
            contentWidth: width
            contentHeight: noticeText.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            activeFocusOnTab: true
            Keys.onUpPressed: notices.contentY = Math.max(0, notices.contentY - 60)
            Keys.onDownPressed: notices.contentY = Math.max(0, Math.min(notices.contentHeight - notices.height,
                                                                         notices.contentY + 60))

            LagoonLabel {
                id: noticeText
                // The wording check leaves this one text alone: it is quoted legal text.
                objectName: "licenceNotices"
                width: notices.width
                text: root.controller.licenceNotices
                textFormat: Text.PlainText
                role: "caption"
                size: LagoonTheme.minTextSize * LagoonTheme.textScale
                font.family: "Courier New"
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignLeft
                LayoutMirroring.enabled: false
            }
        }

        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: LagoonTheme.space2
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: 10
            anchors.bottomMargin: 10
            width: 8
            radius: 4
            color: LagoonTheme.alpha(LagoonTheme.edge, 0.20)
            visible: notices.contentHeight > notices.height

            Rectangle {
                y: notices.visibleArea.yPosition * parent.height
                width: parent.width
                height: Math.max(24, notices.visibleArea.heightRatio * parent.height)
                radius: 4
                color: LagoonTheme.edge
            }
        }
    }
}
