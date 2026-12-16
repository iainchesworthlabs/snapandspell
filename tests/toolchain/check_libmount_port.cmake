# SPDX-License-Identifier: GPL-3.0-or-later
# ---------------------------------------------------------------------------
# libmount is downloaded from kernel.org's own hosts, not from the edge mirror.
#
#   cmake -DREPO_ROOT=<repository root> -P tests/toolchain/check_libmount_port.cmake
#
# The Linux legs build libmount (util-linux) through the host tools of Tracy. The port in
# the pinned vcpkg baseline downloads util-linux only from mirrors.edge.kernel.org, which
# stopped serving the release (404, and vcpkg does not retry a 404), so a Linux leg that
# missed the vcpkg binary cache failed at Configure with no change of ours to blame. The
# repository carries the port as an overlay (cmake/vcpkg-ports/libmount, found through
# vcpkg-configuration.json) that tries cdn.kernel.org and www.kernel.org first. The SHA-512
# is the baseline's, since it is the same archive.
#
# This check holds that the overlay is configured, that its first source is kernel.org's own
# and that it still names a SHA-512. When the baseline's port has hosts that work, the overlay
# and this check go: an overlay is a port the baseline cannot move.
# ---------------------------------------------------------------------------
cmake_minimum_required(VERSION 3.28)

if(NOT REPO_ROOT)
    message(FATAL_ERROR "Pass -DREPO_ROOT=<repository root>.")
endif()

set(_failures "")
function(_fail)
    string(JOIN "" _text ${ARGV})
    set(_failures "${_failures}\n  ${_text}" PARENT_SCOPE)
endfunction()

set(_overlay "cmake/vcpkg-ports")

# 1. The overlay directory is configured.
file(READ "${REPO_ROOT}/vcpkg-configuration.json" _configuration)
string(JSON _count LENGTH "${_configuration}" "overlay-ports")
set(_listed FALSE)
math(EXPR _last "${_count} - 1")
foreach(_index RANGE ${_last})
    string(JSON _path GET "${_configuration}" "overlay-ports" ${_index})
    if(_path STREQUAL "${_overlay}")
        set(_listed TRUE)
    endif()
endforeach()
if(NOT _listed)
    _fail("vcpkg-configuration.json does not list '${_overlay}' under overlay-ports")
endif()

# 2. The port downloads from kernel.org's own hosts first, and checks what it gets.
set(_portfile "${REPO_ROOT}/${_overlay}/libmount/portfile.cmake")
if(NOT EXISTS "${_portfile}")
    _fail("${_overlay}/libmount/portfile.cmake is missing")
else()
    file(STRINGS "${_portfile}" _urls REGEX "https://[a-z.]*kernel[.]org/")
    list(GET _urls 0 _first)
    if(NOT _first MATCHES "https://(cdn|www)[.]kernel[.]org/")
        _fail("${_overlay}/libmount/portfile.cmake tries '${_first}' before cdn.kernel.org: "
              "mirrors.edge.kernel.org returns 404 for the util-linux releases")
    endif()
    file(STRINGS "${_portfile}" _hash REGEX "^[ \t]*SHA512 [0-9a-f]+$")
    if(NOT _hash)
        _fail("${_overlay}/libmount/portfile.cmake names no SHA512 for the archive")
    endif()
endif()

# 3. The overlay's bytes are kept as they are, since vcpkg applies the patch from it.
file(READ "${REPO_ROOT}/.gitattributes" _attributes)
if(NOT _attributes MATCHES "cmake/vcpkg-ports/[*][*] -text")
    _fail(".gitattributes does not say '${_overlay}/** -text': a checkout that changes line "
          "endings breaks the patch in the overlay")
endif()

if(_failures)
    message(FATAL_ERROR "libmount's port:${_failures}")
endif()
message(STATUS "OK: libmount is downloaded from kernel.org's own hosts first")
