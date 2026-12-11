# SPDX-License-Identifier: GPL-3.0-or-later
# ---------------------------------------------------------------------------
# tracy-capture with its output thrown away, for check_trace.cmake.
#
#   cmake -DCAPTURE=<tracy-capture> -DTRACE=<file> -DPORT=<n> -DSECONDS=<n>
#         -P tests/profiling/run_capture.cmake
#
# check_trace runs the program and the capture side by side, joined by a pipe
# (execute_process's way of running two commands at once). A capture that writes its
# progress into that pipe is killed by SIGPIPE (macOS) when the program at the other
# end has gone, before it saves the trace; this one writes nothing to it. It also
# stops after SECONDS whether or not the program is done, so a program that was over
# before the capture found it (Tracy is on-demand and a capture takes about 0.7 s to
# attach) costs that long and not for ever. A capture that gives up before the
# program is listening is started again (below).
# ---------------------------------------------------------------------------
cmake_minimum_required(VERSION 3.28)

foreach(_required IN ITEMS CAPTURE TRACE PORT SECONDS)
    if(NOT DEFINED ${_required} OR "${${_required}}" STREQUAL "")
        message(FATAL_ERROR "run_capture.cmake: ${_required} is required")
    endif()
endforeach()

# Exit 3 is "the program disconnected during the handshake", and the capture gives up
# on it. On macOS 26.7 that is what a capture started before the program is listening
# gets, at once, where it should have gone on waiting: so try again. The tries are
# bounded (30 s of pauses and more), which is longer than any program takes to listen.
set(_tries_left 300)
while(TRUE)
    execute_process(
        COMMAND "${CAPTURE}" -o "${TRACE}" -a 127.0.0.1 -p "${PORT}" -f -s "${SECONDS}"
        OUTPUT_QUIET
        ERROR_QUIET
        RESULT_VARIABLE _code)
    math(EXPR _tries_left "${_tries_left} - 1")
    if(NOT _code EQUAL 3 OR _tries_left EQUAL 0)
        break()
    endif()
    execute_process(COMMAND "${CMAKE_COMMAND}" -E sleep 0.1)
endwhile()
if(NOT _code EQUAL 0)
    message(FATAL_ERROR "tracy-capture exited with ${_code}")
endif()
