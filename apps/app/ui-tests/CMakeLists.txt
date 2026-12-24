# ---------------------------------------------------------------------------
# The interactive QML at run time: Qt Quick Test suites, one ctest entry each,
# under the offscreen platform (docs/testing.md, "The interactive QML"). What
# qmllint cannot say - that a press releases inside, that the gate opens on two
# spots held, that the board's split mirrors while its tiles do not - a suite
# says by driving the application's own screens.
#
# A directory of its own rather than a section of tests/CMakeLists.txt: a QML
# module's generated qrc is named after its URI ("qmake_SnapAndSpell.qrc") and
# written to the directory scope's build directory.
#
# The QML under test is the application's own files, not a copy: the same
# QT_RESOURCE_ALIAS approach, because the application's QML module is compiled into
# its executable and cannot be linked. Home, Solo Play's and My jewels' screens are
# embedded here, with the Lagoon kit, the parent area's and the Family Assistant's
# static modules linked as the application links them. Main.qml itself is not here:
# it imports the parent, scan and scene modules and makes the window, and the suites
# test the screens it would show.
#
# What is test support rather than the application is the Scene module.
# SnapAndSpell.Scene is the profiling seam, a C++ singleton, so a static QML module
# of the same URI is built here from scene_stub (a Profiler that does nothing).
#
# QT_QPA_PLATFORM is set in the harness's main() before the application is
# created as well as on every ctest entry, so running the binary by hand behaves
# headlessly too.
# ---------------------------------------------------------------------------
find_package(Qt6 6.12 REQUIRED COMPONENTS QuickTest)

qt_policy(SET QTP0001 NEW)

set(SNS_QUICK_TEST_SCENE_IMPORT "${CMAKE_CURRENT_BINARY_DIR}/quick-scene")
set_source_files_properties(
    "${CMAKE_CURRENT_SOURCE_DIR}/scene_stub/Profiler.qml"
    PROPERTIES QT_RESOURCE_ALIAS "Profiler.qml" QT_QML_SINGLETON_TYPE TRUE)
# The library is made first so that AUTOMOC is on it before the QML module is:
# the module's type registration extracts metatypes at once, and without AUTOMOC
# the configure stops there.
qt_add_library(sns_quick_test_scene STATIC)
set_target_properties(sns_quick_test_scene PROPERTIES AUTOMOC ON)
qt_add_qml_module(sns_quick_test_scene
    URI SnapAndSpell.Scene
    VERSION 1.0
    OUTPUT_DIRECTORY "${SNS_QUICK_TEST_SCENE_IMPORT}/SnapAndSpell/Scene"
    QML_FILES
        "${CMAKE_CURRENT_SOURCE_DIR}/scene_stub/Profiler.qml")

# GCC rejects qmlcachegen's output under -Werror, so generated files are built without it.
icl_relax_generated_warnings(sns_quick_test_scene)
target_link_libraries(sns_quick_test_scene PUBLIC Qt6::Qml Qt6::Quick)

# The models the screens bind to, and the fixture that hands them to a suite, in
# a library of its own rather than in the QML module's target. The Family
# Assistant's own models and their games come from its module (sns_scan_uiplugin,
# linked by the test executable below): compiling them here as well put two
# copies of their moc in the program once the fixture also used the module's
# CameraSource. The parent area's controller and the goal-word models are
# compiled here.
add_library(sns_quick_tests_support STATIC
    "${PROJECT_SOURCE_DIR}/apps/app/tests/unit/parent_ui/demo_data.cpp"
    quick_fixture.cpp
    quick_fixture.hpp
    "${PROJECT_SOURCE_DIR}/apps/app/src/parent/parent_controller.cpp"
    # Goal-word play.
    quick_goals.cpp
    quick_goals.hpp
    "${PROJECT_SOURCE_DIR}/apps/app/src/goal/goal_context.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/goal/goal_model.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/goal/goal_slot_model.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/goal/sliced_goal_board_job.cpp"
    "${SNS_BOARD_MAKER_VARIANT_DIR}/sns/app/board_maker.cpp")
set_target_properties(sns_quick_tests_support PROPERTIES AUTOMOC ON)
target_compile_definitions(sns_quick_tests_support PRIVATE
    SNS_QUICK_DATA_DIRECTORY="${PROJECT_SOURCE_DIR}/data")
target_include_directories(sns_quick_tests_support
    PUBLIC
        "${CMAKE_CURRENT_SOURCE_DIR}"
        "${PROJECT_SOURCE_DIR}/apps/app/src"
        "${PROJECT_SOURCE_DIR}/apps/app/src/camera"
        "${PROJECT_SOURCE_DIR}/apps/app/src/goal"
        "${PROJECT_SOURCE_DIR}/apps/app/src/parent"
        "${PROJECT_SOURCE_DIR}/apps/app/src/scan"
        "${PROJECT_SOURCE_DIR}/apps/app/src/solo"
        "${PROJECT_SOURCE_DIR}/apps/app/tests/unit/parent_ui")
target_link_libraries(sns_quick_tests_support
    PUBLIC
        sns_media_probe
        sns_test_fonts
        sns_i18n
        sns_trace
        sns::lib
        sns::platform
        Qt6::Core
        Qt6::Gui
        Qt6::Qml
        Qt6::Quick
    PRIVATE
        sns::warnings
        sns::sanitizers
        sns::coverage)

qt_add_executable(sns_quick_tests quicktest_main.cpp)
# A console program, so that the suites' output reaches ctest's log.
set_target_properties(sns_quick_tests PROPERTIES AUTOMOC ON WIN32_EXECUTABLE OFF)
target_compile_definitions(sns_quick_tests PRIVATE
    QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}")

# The QML the modules above import from the application, each aliased to its own name
# in the module. The aliases are flat (LagoonHome.qml, not qml/home/LagoonHome.qml) so
# no extra directory needs a qmldir; a type is named by its file's basename either way.
set(SNS_QUICK_TEST_QML_DIR "${PROJECT_SOURCE_DIR}/apps/app/qml")
set(SNS_QUICK_TEST_QML_SOURCES "")

# Solo Play in Lagoon, from the one list the application uses.
include("${SNS_QUICK_TEST_QML_DIR}/solo/lagoon_play_files.cmake")
foreach(_file IN LISTS SNS_LAGOON_PLAY_QML_FILES)
    set_source_files_properties("${SNS_QUICK_TEST_QML_DIR}/solo/${_file}"
        PROPERTIES QT_RESOURCE_ALIAS "${_file}")
    list(APPEND SNS_QUICK_TEST_QML_SOURCES "${SNS_QUICK_TEST_QML_DIR}/solo/${_file}")
endforeach()
foreach(_file IN LISTS SNS_LAGOON_PLAY_QML_SINGLETONS)
    set_source_files_properties("${SNS_QUICK_TEST_QML_DIR}/solo/${_file}"
        PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
endforeach()

foreach(_file IN ITEMS Feedback.qml Navigation.qml SafeStage.qml)
    set_source_files_properties("${SNS_QUICK_TEST_QML_DIR}/${_file}"
        PROPERTIES QT_RESOURCE_ALIAS "${_file}")
    list(APPEND SNS_QUICK_TEST_QML_SOURCES "${SNS_QUICK_TEST_QML_DIR}/${_file}")
endforeach()

# My jewels in Lagoon. LagoonJewelsScreen.qml is not here: it makes a GoalModel,
# which this program does not carry, and the suites give CollectionView their own data.
foreach(_file IN ITEMS
        CollectionEmpty.qml
        CollectionJewel.qml
        CollectionMemory.qml
        CollectionPlace.qml
        CollectionShelf.qml
        CollectionView.qml
        CollectionWording.qml)
    set_source_files_properties("${SNS_QUICK_TEST_QML_DIR}/solo/${_file}"
        PROPERTIES QT_RESOURCE_ALIAS "${_file}")
    list(APPEND SNS_QUICK_TEST_QML_SOURCES "${SNS_QUICK_TEST_QML_DIR}/solo/${_file}")
endforeach()
set_source_files_properties(
    "${SNS_QUICK_TEST_QML_DIR}/solo/CollectionMemory.qml"
    "${SNS_QUICK_TEST_QML_DIR}/solo/CollectionWording.qml"
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

# The window's singletons are singletons in this module too: a pragma Singleton file is
# not one without this.
set_source_files_properties(
    "${SNS_QUICK_TEST_QML_DIR}/Feedback.qml"
    "${SNS_QUICK_TEST_QML_DIR}/Navigation.qml"
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(sns_quick_tests
    URI SnapAndSpell
    VERSION 1.0
    # A directory of this target's own.
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/quick-qml/SnapAndSpell"
    # Where qmlcachegen finds SnapAndSpell.Scene while compiling the
    # screens: the stub module's output above, not the application's 3D one.
    IMPORT_PATH "${SNS_QUICK_TEST_SCENE_IMPORT}"
    QML_FILES ${SNS_QUICK_TEST_QML_SOURCES}
    SOURCES
        "${PROJECT_SOURCE_DIR}/apps/app/src/system_colour_scheme.cpp")

# Lagoon's Home and its picture, flat in the module like the rest.
include("${SNS_QUICK_TEST_QML_DIR}/home/home_files.cmake")
set(SNS_QUICK_TEST_HOME_SOURCES "")
foreach(_file IN LISTS SNS_HOME_QML_FILES ITEMS home-chest.png)
    set_source_files_properties("${SNS_QUICK_TEST_QML_DIR}/home/${_file}"
        PROPERTIES QT_RESOURCE_ALIAS "${_file}")
    if(_file MATCHES "[.]qml$")
        list(APPEND SNS_QUICK_TEST_HOME_SOURCES "${SNS_QUICK_TEST_QML_DIR}/home/${_file}")
    endif()
endforeach()
set_source_files_properties("${SNS_QUICK_TEST_QML_DIR}/home/LagoonHomeWording.qml"
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
qt_target_qml_sources(sns_quick_tests
    QML_FILES ${SNS_QUICK_TEST_HOME_SOURCES}
    RESOURCES "${SNS_QUICK_TEST_QML_DIR}/home/home-chest.png")

# GCC rejects qmlcachegen's output under -Werror, so generated files are built without it.
icl_relax_generated_warnings(sns_quick_tests)

target_link_libraries(sns_quick_tests
    PRIVATE
        sns_quick_tests_support
        sns_parentplugin
        sns_scan_uiplugin
        sns_quick_test_sceneplugin
        sns_lagoonplugin
        sns_lagoon_gallery_moduleplugin
        Qt6::Core
        Qt6::Gui
        Qt6::Qml
        Qt6::Quick
        Qt6::QuickTest
        sns::warnings
        sns::sanitizers
        sns::coverage)

# The QML compiler's generated C++ and MSVC's C4702, as for the application's
# own QML target.
get_target_property(_sns_quick_tests_sources sns_quick_tests SOURCES)
foreach(_sns_source IN LISTS _sns_quick_tests_sources)
    if(_sns_source MATCHES "/[.]rcc/qmlcache/")
        set_source_files_properties("${_sns_source}" PROPERTIES
            COMPILE_OPTIONS "$<$<CXX_COMPILER_ID:MSVC>:/wd4702>")
    endif()
endforeach()

sns_deploy_sanitizer_runtime(sns_quick_tests)
# The scan screen's live view imports QtMultimedia from the camera variant; the
# suites' own qml directory is not where that file is.
set(SNS_QUICK_TESTS_DEPLOY_QML_DIRS "${CMAKE_CURRENT_SOURCE_DIR}")
if(SNS_QT_HAS_MULTIMEDIA)
    list(APPEND SNS_QUICK_TESTS_DEPLOY_QML_DIRS "${SNS_CAMERA_VARIANT_DIR}")
endif()
sns_platform_deploy_qt_runtime(sns_quick_tests ${SNS_QUICK_TESTS_DEPLOY_QML_DIRS})

# One ctest entry per tst_*.qml file, as the house pattern has it: a failure
# names the suite, each suite gets its own process and its own models, and
# `ctest -R quick` is the whole tier. The label is `gui` for the house's sake;
# the platform plugin is offscreen and the environment carries what Qt's
# offscreen plugin needs on this platform (the font directory on Windows).
# QT_FORCE_STDERR_LOGGING makes QtTest's own output and every qWarning reach
# ctest's log rather than OutputDebugString.
file(GLOB SNS_QUICK_TEST_FILES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/tst_*.qml")
foreach(SNS_QUICK_TEST_FILE IN LISTS SNS_QUICK_TEST_FILES)
    get_filename_component(SNS_QUICK_TEST_NAME "${SNS_QUICK_TEST_FILE}" NAME_WE)
    string(REGEX REPLACE "^tst_" "" SNS_QUICK_TEST_SUITE "${SNS_QUICK_TEST_NAME}")
    add_test(NAME "quick.${SNS_QUICK_TEST_SUITE}"
        COMMAND sns_quick_tests -input "${SNS_QUICK_TEST_FILE}" -platform offscreen)
    # A size matrix makes every screen at every shape, and the accessibility sweep walks the reader's whole tree
    # of each: on a hosted Windows runner that is minutes, not seconds. The two screens-in-play suites take
    # 140-220 s there on an ordinary run, and the same run on a busy runner took twice as long (merge queue,
    # 2026-12-16: both timed out at 300 s with nothing changed in them), so they have the same headroom (the name `lagoon_play` takes
    # `lagoon_play_fit` too).
    # `lagoon_scan` and `parent_lagoon` have grown to 110-250 s and 90-160 s there, and `lagoon_scan` ran out of 300 s
    # on a busy runner with 95 cases passed and none failed (merge queue, 2026-12-24).
    set(SNS_QUICK_TEST_TIMEOUT 300)
    if(SNS_QUICK_TEST_SUITE MATCHES "^(sizematrix|accessibility$|lagoon_play|lagoon_real_board$|lagoon_scan$|parent_lagoon$)")
        set(SNS_QUICK_TEST_TIMEOUT 900)
    endif()
    set_tests_properties("quick.${SNS_QUICK_TEST_SUITE}" PROPERTIES
        ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_FORCE_STDERR_LOGGING=1;${SNS_PLATFORM_QT_HEADLESS_ENVIRONMENT}"
        TIMEOUT ${SNS_QUICK_TEST_TIMEOUT}
        LABELS "system;ui;gui")
endforeach()

# A picture of every screen and dialog (capture_screens.qml): the QML the suites test, drawn by the
# offscreen platform and written as PNG files into <build>/screenshots (or SNS_SHOTS_DIR). Not a test and
# not part of `all`: `cmake --build --preset <preset> --target sns_screenshots` (docs/testing.md,
# "Screenshots").
add_custom_target(sns_screenshots
    COMMAND "${CMAKE_COMMAND}" -E env
        QT_QPA_PLATFORM=offscreen
        QT_FORCE_STDERR_LOGGING=1
        ${SNS_PLATFORM_QT_HEADLESS_ENVIRONMENT}
        "SNS_SHOTS_DIR=${PROJECT_BINARY_DIR}/screenshots"
        $<TARGET_FILE:sns_quick_tests>
        -input "${CMAKE_CURRENT_SOURCE_DIR}/capture_screens.qml" -platform offscreen
    DEPENDS sns_quick_tests
    USES_TERMINAL
    COMMENT "Taking a picture of every screen")

# The app stores' screenshots (store_screens.qml), at each store's pixel sizes, into
# <build>/store-screenshots (docs/store/screenshots.md). Not a test and not part of `all`. Needs Python with
# Pillow; without Python there is no target.
find_package(Python3 COMPONENTS Interpreter QUIET)
if(Python3_Interpreter_FOUND)
    add_custom_target(sns_store_screenshots
        COMMAND "${CMAKE_COMMAND}" -E env ${SNS_PLATFORM_QT_HEADLESS_ENVIRONMENT}
            "${Python3_EXECUTABLE}" "${PROJECT_SOURCE_DIR}/tools/store/screenshots.py"
            --runner $<TARGET_FILE:sns_quick_tests>
            --out "${PROJECT_BINARY_DIR}/store-screenshots"
        # The application too: its deploy step is what puts every QML module the screens import beside the
        # runner (the runner's own scans the suites' directory only).
        DEPENDS sns_quick_tests SnapAndSpell
        USES_TERMINAL
        COMMENT "Taking the app stores' screenshots")
endif()

# The design system's guard rail over the QML sources: no pixel size, colour or
# bare Text in a screen, no deleted names (apps/app/ui-tests/check_qml_literals.cmake),
# with an allow-list of the offences still in the tree that the screen streams
# shrink (apps/app/ui-tests/qml_lint_allowlist.cmake), and the check held to cases of its
# own. They read sources only and need no display, so they could run on a leg
# that does not build the application; they are here because the QML tier is.
add_test(NAME quick.lint
    COMMAND "${CMAKE_COMMAND}"
        "-DREPO_ROOT=${PROJECT_SOURCE_DIR}"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/check_qml_literals.cmake")
add_test(NAME quick.lint.selftest
    COMMAND "${CMAKE_COMMAND}"
        "-DREPO_ROOT=${PROJECT_SOURCE_DIR}"
        "-DWORK_DIR=${CMAKE_CURRENT_BINARY_DIR}/lint-selftest"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/test_check_qml_literals.cmake")
set_tests_properties(quick.lint quick.lint.selftest PROPERTIES LABELS "quality;ui")

# A screen is made before it is shown: an asynchronous Loader in the window left bare water for
# seconds in a Debug build (apps/app/ui-tests/check_screens_arrive_whole.cmake).
add_test(NAME screens.arrive_whole
    COMMAND "${CMAKE_COMMAND}"
        "-DREPO_ROOT=${PROJECT_SOURCE_DIR}"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/check_screens_arrive_whole.cmake")
set_tests_properties(screens.arrive_whole PROPERTIES LABELS "quality;ui")

# The Lagoon theme says what the design's token file says (apps/app/qml/lagoon/LagoonTheme.qml
# against docs/design/lagoon/lagoon-tokens.json).
add_test(NAME quick.lagoon.tokens
    COMMAND "${CMAKE_COMMAND}"
        "-DREPO_ROOT=${PROJECT_SOURCE_DIR}"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/check_lagoon_tokens.cmake")
set_tests_properties(quick.lagoon.tokens PROPERTIES LABELS "quality;ui")
