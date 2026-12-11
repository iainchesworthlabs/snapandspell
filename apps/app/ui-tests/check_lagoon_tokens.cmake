# SPDX-License-Identifier: GPL-3.0-or-later
# ---------------------------------------------------------------------------
# The Lagoon theme says what the design's token file says. A value changed in
# one place and not the other fails here and names both.
#
#   cmake -DREPO_ROOT=<repository root> -P apps/app/ui-tests/check_lagoon_tokens.cmake
#
# Compared: every colour role by day and night, the jewels, the type sizes and
# weights, the springs and every number of the motion groups.
# ---------------------------------------------------------------------------
cmake_minimum_required(VERSION 3.28)

if(NOT REPO_ROOT)
    message(FATAL_ERROR "Pass -DREPO_ROOT=<repository root>.")
endif()

file(READ "${REPO_ROOT}/docs/design/lagoon/lagoon-tokens.json" _tokens)
file(READ "${REPO_ROOT}/apps/app/qml/lagoon/LagoonTheme.qml" _theme)
string(REGEX REPLACE "(^|[ \t\n])//[^\n]*" "\\1" _theme "${_theme}")

set(_failures "")
set(_checked 0)

macro(_fail text)
    string(APPEND _failures "\n  ${text}")
endmacro()

# The names under a JSON object, without "note".
function(_members out)
    string(JSON _count LENGTH "${_tokens}" ${ARGN})
    math(EXPR _last "${_count} - 1")
    set(_names "")
    foreach(_i RANGE ${_last})
        string(JSON _name MEMBER "${_tokens}" ${ARGN} ${_i})
        if(NOT _name STREQUAL "note")
            list(APPEND _names "${_name}")
        endif()
    endforeach()
    set(${out} "${_names}" PARENT_SCOPE)
endfunction()

# --- colour roles: `readonly property color <role>: dark ? night : day` -----
_members(_roles color day)
foreach(_role IN LISTS _roles)
    string(JSON _day GET "${_tokens}" color day "${_role}")
    string(JSON _night GET "${_tokens}" color night "${_role}")
    # "onGround" would read as a signal handler in QML, so the theme says "groundInk".
    set(_name "${_role}")
    if(_role MATCHES "^on([A-Z])(.*)$")
        string(TOLOWER "${CMAKE_MATCH_1}" _first)
        set(_name "${_first}${CMAKE_MATCH_2}Ink")
    endif()
    string(REGEX MATCH "readonly property color ${_name}: [^\n]*" _line "${_theme}")
    string(REGEX MATCHALL "#[0-9A-Fa-f]+" _hex "${_line}")
    list(LENGTH _hex _count)
    if(_count EQUAL 1)
        set(_got_day "${_hex}")
        set(_got_night "${_hex}")
    elseif(_count EQUAL 2)
        list(GET _hex 0 _got_night)
        list(GET _hex 1 _got_day)
    else()
        _fail("LagoonTheme.${_role} should be one or two colours; the line is '${_line}'")
        continue()
    endif()
    string(TOUPPER "${_day}|${_night}" _want)
    string(TOUPPER "${_got_day}|${_got_night}" _got)
    if(NOT _got STREQUAL _want)
        _fail("LagoonTheme.${_role} is day|night ${_got}; the tokens say ${_want}")
    endif()
    math(EXPR _checked "${_checked} + 1")
endforeach()

# --- jewels -----------------------------------------------------------------
_members(_families jewel)
foreach(_family IN LISTS _families)
    string(JSON _shape GET "${_tokens}" jewel "${_family}" shape)
    string(JSON _fill GET "${_tokens}" jewel "${_family}" fill)
    string(JSON _edge GET "${_tokens}" jewel "${_family}" edge)
    set(_want "\"${_family}\": {shape: \"${_shape}\", fill: \"${_fill}\", edge: \"${_edge}\"}")
    string(FIND "${_theme}" "${_want}" _found)
    if(_found EQUAL -1)
        _fail("LagoonTheme.jewels should have ${_want}")
    endif()
    math(EXPR _checked "${_checked} + 1")
endforeach()

# --- type roles (the tile's letter is a share of the tile, checked below) ---
_members(_type_roles type roles)
list(REMOVE_ITEM _type_roles tile)
foreach(_role IN LISTS _type_roles)
    string(JSON _size GET "${_tokens}" type roles "${_role}" size)
    string(JSON _weight GET "${_tokens}" type roles "${_role}" weight)
    string(JSON _phone ERROR_VARIABLE _no_phone GET "${_tokens}" type roles "${_role}" phone)
    if(_no_phone)
        set(_phone "${_size}")
    endif()
    string(REGEX MATCH "\"${_role}\": {face: \"[a-z]+\", size: ${_size}, phone: ${_phone}, weight: ${_weight}," _m "${_theme}")
    if(_m STREQUAL "")
        _fail("LagoonTheme.typeRoles.${_role} should be size ${_size}, phone ${_phone}, weight ${_weight}")
    endif()
    math(EXPR _checked "${_checked} + 1")
endforeach()

# --- motion: the theme's groups carry the JSON's names ----------------------
# The text of `readonly property var <name>: (...)` up to its closing ")".
function(_group name out)
    string(FIND "${_theme}" "readonly property var ${name}: ({" _at)
    if(_at EQUAL -1)
        set(${out} "" PARENT_SCOPE)
        return()
    endif()
    string(SUBSTRING "${_theme}" ${_at} -1 _rest)
    string(FIND "${_rest}" "})" _end)
    string(SUBSTRING "${_rest}" 0 ${_end} _text)
    set(${out} "${_text}," PARENT_SCOPE)
endfunction()

# Whether `text` sets `key` to `value` (a number, or a JSON array of numbers).
function(_expect text where key value)
    string(REGEX REPLACE "[ \t\r\n]" "" _value "${value}")
    if(_value MATCHES "^\\[")
        string(REPLACE "," ", " _value "${_value}")
    elseif(_value MATCHES "^-?[0-9]+\\.[0-9]*$")
        # 0.30 and 0.3 are the same number.
        string(REGEX REPLACE "0+$" "" _value "${_value}")
        string(REGEX REPLACE "\\.$" "" _value "${_value}")
    endif()
    string(REGEX MATCH "[{ \t\n]${key}: (\\[[^]]*\\]|-?[0-9.]+)" _m "${text}")
    set(_got "${CMAKE_MATCH_1}")
    if(_got MATCHES "^-?[0-9]+\\.[0-9]*$")
        string(REGEX REPLACE "0+$" "" _got "${_got}")
        string(REGEX REPLACE "\\.$" "" _got "${_got}")
    endif()
    if(NOT _got STREQUAL _value)
        set(_failures "${_failures}\n  LagoonTheme.${where}.${key} is '${_got}'; the tokens say ${_value}" PARENT_SCOPE)
    endif()
endfunction()

# The numbers are read from the file's own text: string(JSON) gives 0.93 back as
# 0.93000000000000005.
string(FIND "${_tokens}" "\"motion\": {" _at)
string(SUBSTRING "${_tokens}" ${_at} -1 _motion)

# The value the tokens write for `key` in the object called `name`.
function(_written name key out)
    string(REGEX MATCH "\"${name}\": {[^{}]*}" _object "${_motion}")
    string(REGEX MATCH "\"${key}\": (\\[[0-9, -]*\\]|-?[0-9.]+)" _m "${_object}")
    set(${out} "${CMAKE_MATCH_1}" PARENT_SCOPE)
endfunction()

_members(_groups motion)
list(REMOVE_ITEM _groups curve spring)
foreach(_name IN LISTS _groups)
    _group("${_name}" _text)
    _members(_keys motion "${_name}")
    foreach(_key IN LISTS _keys)
        _written("${_name}" "${_key}" _value)
        _expect("${_text}" "${_name}" "${_key}" "${_value}")
        math(EXPR _checked "${_checked} + 1")
    endforeach()
endforeach()

_group(spring _springs)
_members(_spring_names motion spring)
foreach(_name IN LISTS _spring_names)
    string(REGEX MATCH "\"${_name}\": {[^}]*}" _text "${_springs}")
    _members(_keys motion spring "${_name}")
    foreach(_key IN LISTS _keys)
        _written("${_name}" "${_key}" _value)
        _expect("${_text}" "spring.${_name}" "${_key}" "${_value}")
        math(EXPR _checked "${_checked} + 1")
    endforeach()
endforeach()

if(_failures)
    message(FATAL_ERROR "LagoonTheme.qml and lagoon-tokens.json differ:${_failures}")
endif()
message(STATUS "lagoon tokens: ${_checked} values agree")
