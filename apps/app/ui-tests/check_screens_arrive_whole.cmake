# SPDX-License-Identifier: GPL-3.0-or-later
# The window shows a screen whole. No Loader in Main.qml may make one asynchronously:
# it leaves bare water for twice as long as making the screen takes, which in a Debug
# build was over three seconds for a board. The test program does not carry Main.qml,
# so the source is what is checked.
#
#   cmake -DREPO_ROOT=<repository> -P check_screens_arrive_whole.cmake

if(NOT DEFINED REPO_ROOT)
    message(FATAL_ERROR "REPO_ROOT is not set")
endif()

file(READ "${REPO_ROOT}/apps/app/qml/Main.qml" main)
if(main MATCHES "\n[ \t]*asynchronous:[ \t]*true")
    message(FATAL_ERROR
        "apps/app/qml/Main.qml makes something asynchronously: a screen would arrive late and in "
        "pieces. Leave its Loader synchronous.")
endif()
