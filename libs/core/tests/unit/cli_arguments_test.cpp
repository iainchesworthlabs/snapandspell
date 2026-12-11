// SPDX-License-Identifier: GPL-3.0-or-later
#include <catch2/catch_test_macros.hpp>
#include <string>
#include <vector>

#include "sns/cli_arguments.hpp"
#include "sns/scoring.hpp"

namespace {

using Args = std::vector<std::string>;

}  // namespace

TEST_CASE("a board row is a board, and the defaults are the program's", "[cli]") {
    const auto parsed = sns::parse_cli_arguments(Args{"TAPE", "SORT"});
    REQUIRE(parsed.has_value());
    CHECK(parsed->board_text == "TAPE\nSORT\n");
    CHECK_FALSE(parsed->dictionary.has_value());
    CHECK(parsed->repeat == 1);
    CHECK_FALSE(parsed->help);
    CHECK_FALSE(parsed->version);
}

TEST_CASE("every option takes its value, in its short or its long form", "[cli]") {
    const auto parsed = sns::parse_cli_arguments(
        Args{"-d", "words.txt", "--min-length", "4", "-s", "rarity", "--repeat", "3", "Qu I T"});
    REQUIRE(parsed.has_value());
    CHECK(parsed->dictionary == std::filesystem::path{"words.txt"});
    CHECK(parsed->options.min_length == 4);
    CHECK(parsed->options.scoring == sns::ScoringScheme::letter_rarity);
    CHECK(parsed->repeat == 3);
    CHECK(parsed->board_text == "Qu I T\n");
}

TEST_CASE("help and version are flags, and the board may be missing", "[cli]") {
    const auto help = sns::parse_cli_arguments(Args{"-h"});
    REQUIRE(help.has_value());
    CHECK(help->help);
    CHECK(help->board_text.empty());
    const auto version = sns::parse_cli_arguments(Args{"--version"});
    REQUIRE(version.has_value());
    CHECK(version->version);
}

TEST_CASE("a lone dash is a board row, not an option", "[cli]") {
    const auto parsed = sns::parse_cli_arguments(Args{"-"});
    REQUIRE(parsed.has_value());
    CHECK(parsed->board_text == "-\n");
}

TEST_CASE("a mistake is an error that names it", "[cli]") {
    SECTION("an option with no value") {
        const auto parsed = sns::parse_cli_arguments(Args{"TAPE", "-m"});
        REQUIRE_FALSE(parsed.has_value());
        CHECK(parsed.error() == "-m needs a value");
    }
    SECTION("a length that is not a number") {
        const auto parsed = sns::parse_cli_arguments(Args{"-m", "three"});
        REQUIRE_FALSE(parsed.has_value());
        CHECK(parsed.error() == "'three' is not a length");
    }
    SECTION("a length with something after the number") {
        const auto parsed = sns::parse_cli_arguments(Args{"-m", "3x"});
        REQUIRE_FALSE(parsed.has_value());
        CHECK(parsed.error() == "'3x' is not a length");
    }
    SECTION("a length too big for its type") {
        const auto parsed = sns::parse_cli_arguments(Args{"-m", "99999999999999999999"});
        REQUIRE_FALSE(parsed.has_value());
    }
    SECTION("a repeat of nothing") {
        const auto parsed = sns::parse_cli_arguments(Args{"-r", "0"});
        REQUIRE_FALSE(parsed.has_value());
        CHECK(parsed.error() == "'0' is not a count of one or more");
    }
    SECTION("a scoring scheme that is not one") {
        const auto parsed = sns::parse_cli_arguments(Args{"-s", "bogus"});
        REQUIRE_FALSE(parsed.has_value());
        CHECK(parsed.error() == "'bogus' is not a scoring scheme (boggle or rarity)");
    }
    SECTION("an option that is not one") {
        const auto parsed = sns::parse_cli_arguments(Args{"--nope"});
        REQUIRE_FALSE(parsed.has_value());
        CHECK(parsed.error() == "unknown option '--nope'");
    }
}

TEST_CASE("an option's value is its value even when it looks like an option", "[cli]") {
    const auto parsed = sns::parse_cli_arguments(Args{"-d", "--help", "TAPE"});
    REQUIRE(parsed.has_value());
    CHECK(parsed->dictionary == std::filesystem::path{"--help"});
    CHECK_FALSE(parsed->help);
}

TEST_CASE("a goal level asks for a board, with its size and its seed", "[cli][goal]") {
    const auto parsed =
        sns::parse_cli_arguments(Args{"--goal", "explorer", "--size", "4", "--seed", "42"});
    REQUIRE(parsed.has_value());
    CHECK(parsed->goal == sns::Level::explorer);
    CHECK(parsed->size == 4);
    CHECK(parsed->seed == 42);

    const auto defaults = sns::parse_cli_arguments(Args{"-g", "starter"});
    REQUIRE(defaults.has_value());
    CHECK(defaults->goal == sns::Level::starter);
    CHECK(defaults->size == 3);
    CHECK(defaults->seed == 1);
}

TEST_CASE("a mistake with --goal is an error that names it", "[cli][goal]") {
    const auto error_of = [](const Args& args) {
        const auto parsed = sns::parse_cli_arguments(args);
        REQUIRE_FALSE(parsed.has_value());
        return parsed.error();
    };
    CHECK(error_of({"--goal"}) == "--goal needs a value");
    CHECK(error_of({"--goal", "expert"}) == "'expert' is not a level (starter, explorer or open)");
    CHECK(error_of({"--goal", "open", "--size"}) == "--size needs a value");
    CHECK(error_of({"--goal", "open", "--size", "2"}) == "'2' is not a board size (3 to 6)");
    CHECK(error_of({"--goal", "open", "--size", "7"}) == "'7' is not a board size (3 to 6)");
    CHECK(error_of({"--goal", "open", "--size", "4x4"}) == "'4x4' is not a board size (3 to 6)");
    CHECK(error_of({"--goal", "open", "--seed"}) == "--seed needs a value");
    CHECK(error_of({"--goal", "open", "--seed", "-1"}) == "'-1' is not a seed");
    CHECK(error_of({"--size", "4", "TAPE"}) == "--size goes with --goal");
    CHECK(error_of({"--seed", "4"}) == "--seed goes with --goal");
    CHECK(error_of({"--goal", "open", "TAPE"}) == "--goal makes the board, so it takes no rows");
}
