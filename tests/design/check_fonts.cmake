# SPDX-License-Identifier: GPL-3.0-or-later
# The font files are one list in four places: the files in assets/fonts, the application's resource list,
# the application's loader and the test programs' loader. A face added or removed in one place and not the
# others fails here and names both. (The design's tokens are held to the Lagoon theme by quick.lagoon.tokens,
# apps/app/ui-tests/check_lagoon_tokens.cmake.)
#
# Run as:
#   cmake -DREPO_ROOT=<checkout> -P tests/design/check_fonts.cmake

if(NOT DEFINED REPO_ROOT)
    message(FATAL_ERROR "check_fonts.cmake: pass -DREPO_ROOT=<checkout>")
endif()

set(_failures "")
function(_fail message_text)
    set(_failures "${_failures}
  ${message_text}" PARENT_SCOPE)
endfunction()

# --- the font files: one list in four places --------------------------------------------------------
file(GLOB _disk RELATIVE "${REPO_ROOT}/assets/fonts" "${REPO_ROOT}/assets/fonts/*.ttf")
list(SORT _disk)

function(_listed file regex out_var)
    file(READ "${REPO_ROOT}/${file}" _text)
    string(REGEX MATCHALL "${regex}" _all "${_text}")
    set(_names "")
    foreach(_one IN LISTS _all)
        string(REGEX REPLACE ".*[/\"]([A-Za-z0-9-]+[.]ttf).*" "\\1" _name "${_one}")
        list(APPEND _names "${_name}")
    endforeach()
    list(SORT _names)
    list(REMOVE_DUPLICATES _names)
    set(${out_var} "${_names}" PARENT_SCOPE)
endfunction()

_listed("apps/app/CMakeLists.txt" "assets/fonts/[A-Za-z0-9-]+[.]ttf" _cmake)
_listed("apps/app/src/main.cpp" ":/fonts/[A-Za-z0-9-]+[.]ttf" _loader)
_listed("apps/app/tests/fonts/test_fonts.cpp" "\"[A-Za-z0-9-]+[.]ttf\"" _tests)

foreach(_pair "apps/app/CMakeLists.txt|_cmake" "apps/app/src/main.cpp|_loader" "apps/app/tests/fonts/test_fonts.cpp|_tests")
    string(REPLACE "|" ";" _pair "${_pair}")
    list(GET _pair 0 _where)
    list(GET _pair 1 _variable)
    if(NOT "${${_variable}}" STREQUAL "${_disk}")
        string(REPLACE ";" ", " _have "${${_variable}}")
        string(REPLACE ";" ", " _expect "${_disk}")
        _fail("${_where} lists the fonts [${_have}], assets/fonts holds [${_expect}]")
    endif()
endforeach()

if(_failures)
    message(FATAL_ERROR "The font lists disagree:${_failures}")
endif()
message(STATUS "design: the fonts are one list")
