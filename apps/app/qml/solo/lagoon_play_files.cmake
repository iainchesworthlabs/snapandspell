# SPDX-License-Identifier: GPL-3.0-or-later
# The files of Solo Play in Lagoon (goal-word boards), listed once: the
# application and the Qt Quick Test module embed the same set. They stand beside
# Toybox's Solo Play files in this directory until those are removed.
set(SNS_LAGOON_PLAY_QML_FILES
    LagoonBoxView.qml
    LagoonChest.qml
    LagoonEntrance.qml
    LagoonHistorySheet.qml
    LagoonLevelChip.qml
    LagoonLevelChoice.qml
    LagoonLevelPebbles.qml
    LagoonPage.qml
    LagoonPlayBar.qml
    LagoonPlayBoard.qml
    LagoonPlayButton.qml
    LagoonPlayGoals.qml
    LagoonPlayJewel.qml
    LagoonPlaySlot.qml
    LagoonPlayView.qml
    LagoonPlayWording.qml
    LagoonSizeChoice.qml
    LagoonSoloScreen.qml
    LagoonSummaryView.qml)

# The wording carries qsTr(), so it is read at run time (see apps/app/CMakeLists.txt).
set(SNS_LAGOON_PLAY_QML_SINGLETONS LagoonPlayWording.qml)
