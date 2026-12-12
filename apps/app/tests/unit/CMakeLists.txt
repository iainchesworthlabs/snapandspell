# The application's model, built from its source so the test does not need the
# QML module (QML_ELEMENT registration is inert without it). Qt is only here
# when the application is.
add_executable(sns_app_tests
    assist_game_test.cpp
    assist_model_test.cpp
    camera_test.cpp
    feedback_engine_test.cpp
    goal_model_test.cpp
    language_test.cpp
    motion_source_test.cpp
    parent_controller_test.cpp
    parent_ui/demo_data.cpp
    path_tracer_test.cpp
    scan_model_test.cpp
    solo_game_setup_test.cpp
    sound_sequence_player_test.cpp
    qt_text_test.cpp
    startup_failure_test.cpp
    system_colour_scheme_test.cpp
    system_motion_test.cpp
    voice_choice_test.cpp
    "${PROJECT_SOURCE_DIR}/apps/app/src/camera/camera_source.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/camera/frame_conversion.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/goal/goal_context.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/goal/goal_model.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/goal/goal_slot_model.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/goal/sliced_goal_board_job.cpp"
    "${SNS_BOARD_MAKER_VARIANT_DIR}/sns/app/board_maker.cpp"
    "${SNS_CAMERA_VARIANT_DIR}/sns/app/camera_backend.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/parent/parent_controller.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/scan/assist_game.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/scan/assist_game_factory.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/scan/assist_model.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/scan/scan_model.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/solo/solo_game_setup.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/startup_failure.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/system_colour_scheme.cpp"
    "${PROJECT_SOURCE_DIR}/apps/app/src/system_motion.cpp")
set_target_properties(sns_app_tests PROPERTIES AUTOMOC ON)
target_include_directories(sns_app_tests PRIVATE
    "${PROJECT_SOURCE_DIR}/apps/app/src"
    "${PROJECT_SOURCE_DIR}/apps/app/src/camera"
    "${PROJECT_SOURCE_DIR}/apps/app/src/goal"
    "${PROJECT_SOURCE_DIR}/apps/app/src/parent"
    "${PROJECT_SOURCE_DIR}/apps/app/src/scan"
    "${PROJECT_SOURCE_DIR}/apps/app/src/solo"
    "${CMAKE_CURRENT_SOURCE_DIR}/parent_ui"
    "${PROJECT_SOURCE_DIR}/libs/scan/tests/synth"
    "${SNS_CAMERA_VARIANT_DIR}")
# The shipped data, by its path in this checkout, for the case that loads the
# real dice and dictionary (solo_game_setup_test.cpp),
# and the catalogues the interface's languages are read from
# (language_test.cpp).
target_compile_definitions(sns_app_tests PRIVATE
    "SNS_DATA_DIRECTORY=\"${PROJECT_SOURCE_DIR}/data\""
    "SNS_I18N_DIRECTORY=\"${PROJECT_SOURCE_DIR}/apps/app/translations\""
    "SNS_FONTS_DIRECTORY=\"${PROJECT_SOURCE_DIR}/assets/fonts\"")
target_link_libraries(sns_app_tests
    PRIVATE
        sns_feedback
        sns_scan_synth
        sns_trace
        sns_i18n
        sns::lib
        sns::platform
        Qt6::Core
        Qt6::Gui
        Qt6::Qml
        sns::warnings
        sns::sanitizers
        sns::coverage
        Catch2::Catch2WithMain)
# The multimedia backend's header is the only file that needs the module;
# the tests that hand in a fake backend do not. A kit without Qt Multimedia
# builds the none backend and this block is skipped.
if(SNS_QT_HAS_MULTIMEDIA)
    target_sources(sns_app_tests PRIVATE
        camera_backend_test.cpp
        camera_video_frame_test.cpp)
    target_link_libraries(sns_app_tests PRIVATE Qt6::Multimedia)
endif()
sns_deploy_sanitizer_runtime(sns_app_tests)
# Qt's DLLs have to be beside the binary before catch_discover_tests runs it.
sns_platform_deploy_qt_runtime(sns_app_tests "")
# The tags are CTest labels too, so the camera's cases are `ctest -L camera`
# as well as part of every run.
# The window's model tier: the application's own classes, over the real
# library and with Qt. Named `integration.<sentence>`; the tier is selected
# by `ctest -R "^integration\\."` because Catch2's tags are this suite's
# CTest labels (`-L camera`, `-L app`, `-L parent`, ...).
#
# A case that makes a GUI application draws on the offscreen platform, chosen
# here, in the entry's environment, and not from inside the process: a case
# run by hand needs the same (docs/testing.md). The fonts directory is the one
# the platform's fragment names, for the cases that ask the font database. The
# discovery passes a property's value on as one list element, so the platform's
# NAME=value entry goes in the second property, the environment modification
# (NAME=set:value), and not in a ';'-separated list of the first.
list(LENGTH SNS_PLATFORM_QT_HEADLESS_ENVIRONMENT _sns_headless_entries)
if(_sns_headless_entries GREATER 1)
    message(FATAL_ERROR
        "SNS_PLATFORM_QT_HEADLESS_ENVIRONMENT has ${_sns_headless_entries} entries; the "
        "app tests' discovery takes one. Extend apps/app/tests/unit/CMakeLists.txt before adding a second.")
endif()
set(_sns_app_test_properties ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
if(_sns_headless_entries EQUAL 1)
    string(REGEX REPLACE "^([^=]+)=(.*)$" "\\1=set:\\2" _sns_headless_modification
        "${SNS_PLATFORM_QT_HEADLESS_ENVIRONMENT}")
    list(APPEND _sns_app_test_properties ENVIRONMENT_MODIFICATION "${_sns_headless_modification}")
endif()
catch_discover_tests(sns_app_tests
    TEST_PREFIX "integration."
    ADD_TAGS_AS_LABELS
    PROPERTIES ${_sns_app_test_properties})

# The profiler seam (profiler_test.cpp), the QML object that opens and closes a Tracy zone.
add_executable(sns_profiler_tests
    profiler_test.cpp
    "${PROJECT_SOURCE_DIR}/apps/app/src/scene/profiler.cpp")
set_target_properties(sns_profiler_tests PROPERTIES AUTOMOC ON)
target_include_directories(sns_profiler_tests PRIVATE
    "${PROJECT_SOURCE_DIR}/apps/app/src/scene")
target_link_libraries(sns_profiler_tests
    PRIVATE
        Qt6::Core
        Qt6::Qml
        sns::profiling
        sns::warnings
        sns::sanitizers
        sns::coverage
        Catch2::Catch2WithMain)
sns_deploy_sanitizer_runtime(sns_profiler_tests)
sns_platform_deploy_qt_runtime(sns_profiler_tests "")
catch_discover_tests(sns_profiler_tests
    TEST_PREFIX "integration."
    ADD_TAGS_AS_LABELS
    PROPERTIES COST 4)

# The window's frame budget (apps/app/tests/unit/frame_timing_test.cpp): the
# application's own smoke run in a child process, and the report it prints.
# Its own binary because it makes a QCoreApplication for QProcess and must
# not share one with the model tests. It skips itself unless a clock reading
# is about this build (an optimised, uninstrumented one) and somebody asked
# for it with SNS_PERF_FRAME_TIMING=1: a shared runner has no display and
# never sets it. RUN_SERIAL, because a frame budget is a stopwatch.
add_executable(sns_frame_timing_tests frame_timing_test.cpp)
target_include_directories(sns_frame_timing_tests PRIVATE "${PROJECT_SOURCE_DIR}/libs/core/bench")
target_compile_definitions(sns_frame_timing_tests PRIVATE
    "SNS_APP_PATH=\"$<TARGET_FILE:SnapAndSpell>\""
    "SNS_TEST_OPTIMISED=$<IF:$<CONFIG:Release,RelWithDebInfo,MinSizeRel>,1,0>"
    "SNS_TEST_INSTRUMENTED=$<IF:$<OR:$<BOOL:${SNS_ENABLE_COVERAGE}>,$<BOOL:${SNS_ENABLE_TRACY}>>,1,0>")
target_link_libraries(sns_frame_timing_tests
    PRIVATE
        Qt6::Core
        sns::warnings
        sns::sanitizers
        sns::coverage
        Catch2::Catch2WithMain)
sns_deploy_sanitizer_runtime(sns_frame_timing_tests)
sns_platform_deploy_qt_runtime(sns_frame_timing_tests "")
catch_discover_tests(sns_frame_timing_tests DISCOVERY_MODE PRE_TEST
    TEST_PREFIX "system.frame."
    PROPERTIES RUN_SERIAL TRUE TIMEOUT 240 LABELS "system;perf;gui")

# The window's frame clock (apps/app/src/frame_profiler.cpp) on a window that is
# never shown: the signals it listens to are emitted by the test, from a
# thread of its own for the render thread's. Its own binary because it needs
# Qt Quick and a GUI application on the offscreen platform.
add_executable(sns_frame_profiler_tests
    frame_profiler_test.cpp
    "${PROJECT_SOURCE_DIR}/apps/app/src/frame_profiler.cpp")
set_target_properties(sns_frame_profiler_tests PROPERTIES AUTOMOC ON)
target_include_directories(sns_frame_profiler_tests PRIVATE "${PROJECT_SOURCE_DIR}/apps/app/src")
target_link_libraries(sns_frame_profiler_tests
    PRIVATE
        Qt6::Core
        Qt6::Gui
        Qt6::Quick
        sns::profiling
        sns::warnings
        sns::sanitizers
        sns::coverage
        Catch2::Catch2WithMain)
sns_deploy_sanitizer_runtime(sns_frame_profiler_tests)
sns_platform_deploy_qt_runtime(sns_frame_profiler_tests "")
catch_discover_tests(sns_frame_profiler_tests
    TEST_PREFIX "integration."
    ADD_TAGS_AS_LABELS)

# No warning from qmllint over the application's QML. It needs the
# types the build generates, so it skips itself (exit 4) when the application is not built.
if(TARGET Qt6::qmllint)
    add_test(NAME app.qml_lint
        COMMAND "${CMAKE_COMMAND}"
            "-DQMLLINT=$<TARGET_FILE:Qt6::qmllint>"
            "-DRESPONSE=${PROJECT_BINARY_DIR}/apps/app/.rcc/qmllint/SnapAndSpell.rsp"
            "-DTYPES=${PROJECT_BINARY_DIR}/apps/app/SnapAndSpell/SnapAndSpell.qmltypes"
            "-DSCAN_RESPONSE=${PROJECT_BINARY_DIR}/apps/app/src/scan/.rcc/qmllint/sns_scan_ui.rsp"
            "-DSCAN_TYPES=${PROJECT_BINARY_DIR}/apps/app/src/scan/SnapAndSpell/Scan/sns_scan_ui.qmltypes"
            -P "${CMAKE_CURRENT_SOURCE_DIR}/run_qmllint.cmake")
    set_tests_properties(app.qml_lint PROPERTIES SKIP_RETURN_CODE 4 LABELS "quality")
endif()
