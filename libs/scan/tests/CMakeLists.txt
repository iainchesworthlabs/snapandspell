# The scanner's tests: its own binary, so that the synthetic corpus and its
# renderer stay out of sns_unit_tests, and the scanner can be built and run alone.
# docs/design/scanner.md and docs/testing.md ("The scanner").

# The corpus: frames of a board of dice drawn from numbers and a seed, and the
# counting that holds the reader to its target. A test tool, never linked into
# the application.
add_library(sns_scan_synth STATIC
    synth/bench.cpp
    synth/evaluate.cpp
    synth/faces/face_andika.cpp
    synth/faces/face_lato.cpp
    synth/png.cpp
    synth/scene.cpp
    synth/tray_scene.cpp)
# The benchmark's trays are shaken from the project's own dice.
target_compile_definitions(sns_scan_synth PRIVATE
    "SNS_DICE_DIR=\"${PROJECT_SOURCE_DIR}/data/dice\"")
target_include_directories(sns_scan_synth PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/synth")
target_link_libraries(sns_scan_synth
    PUBLIC
        sns::scan
    PRIVATE
        sns::warnings
        sns::sanitizers
        sns::coverage)

add_executable(sns_scan_tests
    scan_bench_test.cpp
    scan_confirmation_test.cpp
    scan_corpus_test.cpp
    scan_face_test.cpp
    scan_finder_test.cpp
    scan_geometry_test.cpp
    scan_glyph_test.cpp
    scan_image_test.cpp
    scan_platform_test.cpp
    scan_reader_test.cpp)

target_link_libraries(sns_scan_tests
    PRIVATE
        sns_scan_synth
        sns::scan
        sns::lib
        sns::platform
        sns::warnings
        sns::sanitizers
        sns::coverage
        Catch2::Catch2WithMain)

# Whether this build is optimised, as a value CMake passes in (the corpus is under
# a few seconds in an optimised build and much longer in Debug with the
# sanitizers, so the target is held there and a smoke subset runs everywhere).
target_compile_definitions(sns_scan_tests PRIVATE
    "SNS_SCAN_OPTIMISED=$<IF:$<CONFIG:Release,RelWithDebInfo,MinSizeRel>,1,0>"
    "SNS_SCAN_BUILD_TYPE=\"$<CONFIG>\"")

# The recorded-frames case reads one environment variable at start with
# std::getenv, which MSVC's runtime deprecates in favour of a call only it has (the
# performance tier does the same, tests/CMakeLists.txt).
target_compile_definitions(sns_scan_tests PRIVATE _CRT_SECURE_NO_WARNINGS)

sns_deploy_sanitizer_runtime(sns_scan_tests)

catch_discover_tests(sns_scan_tests
    TEST_PREFIX "integration."
    ADD_TAGS_AS_LABELS)

# Writes the corpus to a directory, to look at (tools/scan/render_corpus.cpp).
# A tool rather than a test, so it is not part of the default build: ask for it
# with `cmake --build <build> --target sns_scan_render` when its pictures are
# wanted (docs/testing.md, "The scanner").
add_executable(sns_scan_render "${PROJECT_SOURCE_DIR}/tools/scan/render_corpus.cpp")
set_target_properties(sns_scan_render PROPERTIES EXCLUDE_FROM_ALL ON)
target_link_libraries(sns_scan_render
    PRIVATE
        sns_scan_synth
        sns::warnings
        sns::sanitizers
        sns::coverage)
sns_deploy_sanitizer_runtime(sns_scan_render)

# The benchmark (tools/scan/bench.cpp): how well the reader reads drawn trays, or
# photographs with their truth beside them. A tool like the one above; the floors
# it is held to in CI are in scan_bench_test.cpp.
find_package(Threads REQUIRED)
target_link_libraries(sns_scan_synth PRIVATE Threads::Threads)
add_executable(sns_scan_bench "${PROJECT_SOURCE_DIR}/tools/scan/bench.cpp")
set_target_properties(sns_scan_bench PROPERTIES EXCLUDE_FROM_ALL ON)
target_link_libraries(sns_scan_bench
    PRIVATE
        sns_scan_synth
        sns::warnings
        sns::sanitizers
        sns::coverage)
sns_deploy_sanitizer_runtime(sns_scan_bench)

# The scanner does not write a frame to disk, capture audio or use the network: a
# scan of its sources and of the camera and board_reader files, and a test that the
# scan catches a file that does (libs/scan/tests/check_privacy.cmake). Both only read
# source, so they run on every host and in every CI leg.
add_test(NAME scan.privacy
    COMMAND "${CMAKE_COMMAND}"
        "-DREPO_ROOT=${PROJECT_SOURCE_DIR}"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/check_privacy.cmake")
# The check's own test: it has to fail each fixture for the rule that fixture breaks, and
# for no other, pass the clean one, and refuse a root with nothing in it. A single
# WILL_FAIL on the check would pass on any failure, a syntax error in the script included.
add_test(NAME scan.privacy.catches_a_leak
    COMMAND "${CMAKE_COMMAND}"
        "-DCHECK=${CMAKE_CURRENT_SOURCE_DIR}/check_privacy.cmake"
        "-DFIXTURES=${CMAKE_CURRENT_SOURCE_DIR}/privacy_fixture"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/check_privacy_selftest.cmake")
set_tests_properties(scan.privacy scan.privacy.catches_a_leak
    PROPERTIES LABELS "quality")
