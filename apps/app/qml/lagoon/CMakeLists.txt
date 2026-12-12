# SPDX-License-Identifier: GPL-3.0-or-later
# ---------------------------------------------------------------------------
# The Lagoon component kit (docs/design/lagoon/DESIGN.md): a QML module of its
# own, `SnapAndSpell.Lagoon`, beside the Toybox kit in qml/kit until every screen
# has moved over. A module rather than more files in the application's own,
# because the two kits share names, and so that the application, the Qt Quick
# Test suites and the gallery link one copy.
#
#   import SnapAndSpell.Lagoon
#
# It is QML alone, with no C++ and nothing from the rest of the application.
# ---------------------------------------------------------------------------
qt_policy(SET QTP0001 NEW)

set_source_files_properties(LagoonTheme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(sns_lagoon
    STATIC
    URI SnapAndSpell.Lagoon
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/SnapAndSpell/Lagoon"
    QML_FILES
        ConfettiBurst.qml
        GoalSlot.qml
        GoalSlotRow.qml
        LagoonBackground.qml
        LagoonButton.qml
        LagoonIcon.qml
        LagoonJewel.qml
        LagoonLabel.qml
        LagoonPanel.qml
        LagoonTheme.qml
        LagoonTray.qml
        LetterTile.qml
        MotionLayer.qml
        OutlineRing.qml
        Pip.qml
        SoftShadow.qml
        SpeechBubble.qml
        TraceRibbon.qml
        WindowScrim.qml)

# The gallery: every component in every state, for a person looking at the kit and
# for the screenshot run. A module of its own so that the application does not
# carry it.
qt_add_qml_module(sns_lagoon_gallery_module
    STATIC
    URI SnapAndSpell.LagoonGallery
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/SnapAndSpell/LagoonGallery"
    IMPORT_PATH "${CMAKE_CURRENT_BINARY_DIR}"
    RESOURCE_PREFIX /qt/qml
    QML_FILES
        gallery/LagoonGallery.qml
        gallery/LagoonGalleryWindow.qml)

foreach(_sns_module IN ITEMS sns_lagoon sns_lagoon_gallery_module)
    # GCC rejects qmlcachegen's output under -Werror, so generated files are built without it.
    icl_relax_generated_warnings(${_sns_module})
    # MSVC's C4702 from inside Qt's headers, in the generated files only (as for the
    # application's own QML).
    get_target_property(_sns_sources ${_sns_module} SOURCES)
    foreach(_sns_source IN LISTS _sns_sources)
        if(_sns_source MATCHES "/[.]rcc/qmlcache/")
            set_source_files_properties("${_sns_source}" PROPERTIES
                COMPILE_OPTIONS "$<$<CXX_COMPILER_ID:MSVC>:/wd4702>")
        endif()
    endforeach()
    target_link_libraries(${_sns_module}
        PUBLIC
            Qt6::Core
            Qt6::Gui
            Qt6::Qml
            Qt6::Quick
            Qt6::QuickControls2
            Qt6::QuickShapes
        PRIVATE
            sns::warnings
            sns::hardening
            sns::sanitizers
            sns::coverage)
endforeach()

# The gallery in a window of its own, in a debug build on a desktop:
#   build/<preset>/bin/sns_lagoon_gallery
# It starts from the application's build directory, where the application's Qt
# runtime has already been deployed, so it deploys nothing of its own.
if(CMAKE_BUILD_TYPE STREQUAL "Debug" AND SNS_PLATFORM_DESKTOP)
    qt_add_executable(sns_lagoon_gallery gallery/main.cpp)
    set_target_properties(sns_lagoon_gallery PROPERTIES WIN32_EXECUTABLE OFF MACOSX_BUNDLE OFF)
    set(_sns_gallery_fonts "")
    foreach(_sns_font IN ITEMS
            Andika-Regular Andika-Bold Fredoka-Medium Fredoka-SemiBold Fredoka-Bold)
        list(APPEND _sns_gallery_fonts "${PROJECT_SOURCE_DIR}/assets/fonts/${_sns_font}.ttf")
    endforeach()
    qt_add_resources(sns_lagoon_gallery sns_gallery_fonts
        PREFIX "/fonts"
        BASE "${PROJECT_SOURCE_DIR}/assets/fonts"
        FILES ${_sns_gallery_fonts})
    target_link_libraries(sns_lagoon_gallery
        PRIVATE
            sns_lagoonplugin
            sns_lagoon_gallery_moduleplugin
            Qt6::Core
            Qt6::Gui
            Qt6::Qml
            Qt6::Quick
            sns::warnings
            sns::sanitizers
            sns::coverage)
    add_dependencies(sns_lagoon_gallery SnapAndSpell)
    sns_deploy_sanitizer_runtime(sns_lagoon_gallery)
endif()
