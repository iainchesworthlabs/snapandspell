# SPDX-License-Identifier: GPL-3.0-or-later
# ---------------------------------------------------------------------------
# check_cli.cmake
#
# The command-line solver as a program: its options, its exit codes and what it
# prints. This is the system tier's window on sns-cli - nothing else in the tree
# runs the executable - and it uses a twelve-word word list written here, so the
# expected words and points are the README's and do not move with the shipped
# dictionary.
#
# Invoked once per case by ctest (`system.cli.<case>`):
#   -DCLI=<sns-cli> -DDICTIONARY=<data/dictionaries/en.txt>
#   -DWORK_DIR=<build>/system/cli -DCASE=<case>
#
# The cases run in parallel under `ctest -j`, so each writes under
# <WORK_DIR>/<case>: they would otherwise rewrite one word list under each other.
#
# The exit codes are the program's contract: 0 solved, 1 usage, 2 dictionary,
# 3 board.
# ---------------------------------------------------------------------------

cmake_minimum_required(VERSION 3.28)

foreach(_required IN ITEMS CLI DICTIONARY WORK_DIR CASE)
    if(NOT DEFINED ${_required} OR "${${_required}}" STREQUAL "")
        message(FATAL_ERROR "check_cli.cmake: ${_required} is required")
    endif()
endforeach()

if(NOT EXISTS "${CLI}")
    message(FATAL_ERROR "check_cli.cmake: the program '${CLI}' was not built")
endif()

set(_work "${WORK_DIR}/${CASE}")
file(MAKE_DIRECTORY "${_work}")
set(_words "${_work}/words.txt")
file(WRITE "${_words}" "CAT\nCAR\nCARE\nARE\nTAR\nTEA\nDOG\nCOD\nROD\nCATS\nREST\nAT\nQUIT\n")

# The README example, from the words above: exactly these nine are traceable and
# at least three letters long, and each scores one under Boggle rules.
set(_board CAT ORE DGS)

function(run_cli)
    execute_process(
        COMMAND "${CLI}" ${ARGN}
        RESULT_VARIABLE _code
        OUTPUT_VARIABLE _out
        ERROR_VARIABLE _err)
    set(RUN_CODE "${_code}" PARENT_SCOPE)
    set(RUN_OUT "${_out}" PARENT_SCOPE)
    set(RUN_ERR "${_err}" PARENT_SCOPE)
endfunction()

function(fail message)
    message(FATAL_ERROR
        "sns-cli ${CASE}: ${message}\n"
        "  exit: ${RUN_CODE}\n"
        "  stdout:\n${RUN_OUT}\n"
        "  stderr:\n${RUN_ERR}")
endfunction()

function(expect_code expected)
    if(NOT RUN_CODE STREQUAL "${expected}")
        fail("exit code ${RUN_CODE}, expected ${expected}")
    endif()
endfunction()

function(expect_in text haystack)
    string(FIND "${haystack}" "${text}" _at)
    if(_at EQUAL -1)
        fail("'${text}' is missing")
    endif()
endfunction()

function(expect_not_in text haystack)
    string(FIND "${haystack}" "${text}" _at)
    if(NOT _at EQUAL -1)
        fail("'${text}' should not be there")
    endif()
endfunction()

function(expect_match pattern haystack)
    if(NOT "${haystack}" MATCHES "${pattern}")
        fail("'${pattern}' does not match")
    endif()
endfunction()

function(expect_count text haystack expected)
    string(REGEX MATCHALL "${text}" _matches "${haystack}")
    list(LENGTH _matches _count)
    if(NOT _count EQUAL expected)
        fail("'${text}' occurs ${_count} time(s), expected ${expected}")
    endif()
endfunction()

if(CASE STREQUAL "help")
    run_cli(--help)
    expect_code(0)
    expect_in("Usage: sns-cli" "${RUN_OUT}")
    expect_in("--dictionary" "${RUN_OUT}")
    expect_in("--scoring" "${RUN_OUT}")
    expect_in("--repeat" "${RUN_OUT}")
    expect_in("--goal" "${RUN_OUT}")
elseif(CASE MATCHES "^output-every-time-[1-4]$")
    # The program's whole output reaches the caller on every run, not on most. In the
    # Debug build (AddressSanitizer and the profiler's client) the flush at exit was
    # lost about one run in ten, so --version and --help sometimes left 0 with nothing
    # printed; one run proves nothing, so each is run 60 times, which a loss of
    # one in ten does not survive. The program flushes its output itself now (apps/cli/src/main.cpp).
    # The 60 runs are four cases of 15 (output-every-time-1 to -4), so that ctest runs the
    # four at once: a run starts the program, and under the sanitizers that is the cost.
    foreach(_run RANGE 1 15)
        run_cli(--version)
        expect_code(0)
        expect_match("sns-cli [0-9]+\\.[0-9]+\\.[0-9]+" "${RUN_OUT}")
        run_cli(--help)
        expect_code(0)
        expect_in("Usage: sns-cli" "${RUN_OUT}")
    endforeach()
elseif(CASE STREQUAL "version")
    run_cli(--version)
    expect_code(0)
    expect_match("sns-cli [0-9]+\\.[0-9]+\\.[0-9]+" "${RUN_OUT}")
elseif(CASE STREQUAL "solve")
    run_cli(--dictionary "${_words}" ${_board})
    expect_code(0)
    expect_in("9 words, 9 points" "${RUN_OUT}")
    expect_in("CARE" "${RUN_OUT}")
    expect_in("TEA" "${RUN_OUT}")
    expect_not_in("CATS" "${RUN_OUT}")
    # One result line a word, each with its path.
    expect_count("[A-Z]+[ \t]+[0-9]+[ \t]+r[0-9]c[0-9]" "${RUN_OUT}" 9)
elseif(CASE STREQUAL "min-length")
    # Four letters or more: CARE is the only one of the nine the board can spell.
    run_cli(--dictionary "${_words}" --min-length 4 ${_board})
    expect_code(0)
    expect_in("CARE" "${RUN_OUT}")
    expect_in("1 words, 1 points" "${RUN_OUT}")
    expect_not_in("CAT " "${RUN_OUT}")
elseif(CASE STREQUAL "rarity")
    run_cli(--dictionary "${_words}" --scoring rarity ${_board})
    expect_code(0)
    expect_in("CARE" "${RUN_OUT}")
    expect_in("9 words," "${RUN_OUT}")
    expect_not_in("9 points" "${RUN_OUT}")
elseif(CASE STREQUAL "repeat")
    run_cli(--dictionary "${_words}" --repeat 3 ${_board})
    expect_code(0)
    # The repeats are for a clock or a profiler: one result is printed.
    expect_count("9 words, 9 points" "${RUN_OUT}" 1)
elseif(CASE STREQUAL "qu")
    # A Qu tile is two letters: QUIT is four letters over three tiles.
    run_cli(--dictionary "${_words}" "Qu I T")
    expect_code(0)
    expect_in("QUIT" "${RUN_OUT}")
    expect_in("1 words, 1 points" "${RUN_OUT}")
elseif(CASE STREQUAL "unknown-option")
    run_cli(--bogus ${_board})
    expect_code(1)
    expect_in("unknown option '--bogus'" "${RUN_ERR}")
    expect_in("Usage: sns-cli" "${RUN_ERR}")
elseif(CASE STREQUAL "missing-option-value")
    run_cli(--dictionary)
    expect_code(1)
    expect_in("--dictionary needs a value" "${RUN_ERR}")
elseif(CASE STREQUAL "bad-min-length")
    run_cli(--min-length nope ${_board})
    expect_code(1)
    expect_in("'nope' is not a length" "${RUN_ERR}")
elseif(CASE STREQUAL "bad-repeat")
    run_cli(--repeat 0 ${_board})
    expect_code(1)
    expect_in("not a count of one or more" "${RUN_ERR}")
elseif(CASE STREQUAL "bad-scoring")
    run_cli(--scoring nope ${_board})
    expect_code(1)
    expect_in("'nope' is not a scoring scheme" "${RUN_ERR}")
elseif(CASE STREQUAL "no-board")
    run_cli()
    expect_code(1)
    expect_in("Usage: sns-cli" "${RUN_ERR}")
elseif(CASE STREQUAL "board-error")
    run_cli(--dictionary "${_words}" CAT OR)
    expect_code(3)
    expect_in("not all the same length" "${RUN_ERR}")
elseif(CASE STREQUAL "goal")
    # The lists and the dice are the shipped ones beside the program; the dictionary is a
    # few of their words, which a Debug build loads at once. A Starter 3x3 asks for three
    # words of three letters, and the same seed prints the same board.
    set(_goal_words "${_work}/goal-words.txt")
    file(WRITE "${_goal_words}" "big\ncan\nday\nfun\nget\nhot\nrun\nsat\nten\n")
    run_cli(--dictionary "${_goal_words}" --goal starter --size 3 --seed 7)
    expect_code(0)
    expect_in("starter 3x3, seed 7" "${RUN_OUT}")
    expect_in("3 targets, " "${RUN_OUT}")
    expect_count("[A-Z][A-Z][A-Z] +[a-z-]+ +r[0-9]c[0-9]" "${RUN_OUT}" 3)
    set(_first "${RUN_OUT}")
    run_cli(--dictionary "${_goal_words}" --goal starter --seed 7)
    expect_code(0)
    if(NOT RUN_OUT STREQUAL _first)
        fail("the same seed printed another board")
    endif()
elseif(CASE STREQUAL "goal-open")
    run_cli(--dictionary "${_words}" --goal open --size 4 --seed 7)
    expect_code(0)
    expect_in("open 4x4, seed 7" "${RUN_OUT}")
    expect_in("0 targets, " "${RUN_OUT}")
elseif(CASE STREQUAL "goal-bad-arguments")
    run_cli(--goal expert)
    expect_code(1)
    expect_in("'expert' is not a level" "${RUN_ERR}")
    run_cli(--goal starter --size 7)
    expect_code(1)
    expect_in("'7' is not a board size" "${RUN_ERR}")
    run_cli(--seed 3 ${_board})
    expect_code(1)
    expect_in("--seed goes with --goal" "${RUN_ERR}")
elseif(CASE STREQUAL "goal-categories")
    # A target's line names its category, or a dash for a word of the early-reader tier that
    # is in none. With only these two words each is the one target there can be.
    file(WRITE "${_work}/tiger.txt" "tiger
")
    run_cli(--dictionary "${_work}/tiger.txt" --goal explorer)
    expect_code(0)
    expect_match("TIGER +animals +r[0-9]c[0-9]" "${RUN_OUT}")
    file(WRITE "${_work}/big.txt" "big
")
    run_cli(--dictionary "${_work}/big.txt" --goal starter)
    expect_code(0)
    expect_match("BIG +- +r[0-9]c[0-9]" "${RUN_OUT}")
elseif(CASE STREQUAL "goal-errors")
    run_cli(--dictionary "${_work}/no-such-dictionary.txt" --goal starter)
    expect_code(2)
    expect_in("no-such-dictionary.txt" "${RUN_ERR}")
    # A dictionary with no word a Starter board may ask for.
    file(WRITE "${_work}/jump.txt" "jump
")
    run_cli(--dictionary "${_work}/jump.txt" --goal starter)
    expect_code(3)
    expect_in("no word of the lists can be a target" "${RUN_ERR}")
    # A copy of the program with nothing beside it but what it needs to start, then with the
    # lists and no dice: each says which it could not read.
    get_filename_component(_bin "${CLI}" DIRECTORY)
    get_filename_component(_name "${CLI}" NAME)
    set(_bare "${_work}/bare")
    file(REMOVE_RECURSE "${_bare}")
    file(GLOB _libraries "${_bin}/*.dll")
    file(COPY "${CLI}" ${_libraries} DESTINATION "${_bare}")
    set(CLI "${_bare}/${_name}")
    run_cli(--dictionary "${_work}/jump.txt" --goal starter)
    expect_code(2)
    expect_in("lexicon" "${RUN_ERR}")
    file(COPY "${_bin}/lexicon" DESTINATION "${_bare}")
    run_cli(--dictionary "${_work}/jump.txt" --goal starter)
    expect_code(2)
    expect_in("dice" "${RUN_ERR}")
elseif(CASE STREQUAL "dictionary-error")
    run_cli(--dictionary "${_work}/no-such-dictionary.txt" ${_board})
    expect_code(2)
    expect_in("no-such-dictionary.txt" "${RUN_ERR}")
elseif(CASE STREQUAL "output-unwritable")
    # A result that cannot be written is exit 5, not 0 (apps/cli/src/main.cpp,
    # finish_output). /dev/full accepts a write and then fails it, which is a full disk;
    # where there is no such device (Windows) there is nothing to point the output at.
    if(NOT EXISTS "/dev/full")
        message(STATUS "sns-cli ${CASE}: no /dev/full here; nothing to check")
        return()
    endif()
    execute_process(
        COMMAND "${CLI}" --version
        OUTPUT_FILE "/dev/full"
        RESULT_VARIABLE RUN_CODE
        ERROR_VARIABLE RUN_ERR)
    set(RUN_OUT "")
    expect_code(5)
    expect_in("could not be written" "${RUN_ERR}")
else()
    message(FATAL_ERROR "check_cli.cmake: unknown CASE '${CASE}'")
endif()
