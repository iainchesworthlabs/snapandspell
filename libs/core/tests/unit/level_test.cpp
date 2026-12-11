// SPDX-License-Identifier: GPL-3.0-or-later
#include <catch2/catch_test_macros.hpp>
#include <string>

#include "sns/level.hpp"

namespace {

sns::LexiconWord core(const std::string& word) {
    return {.word = word, .core = true, .categories = {}};
}

sns::LexiconWord animal(const std::string& word) {
    return {.word = word, .core = false, .categories = {sns::Category::animals}};
}

}  // namespace

TEST_CASE("starter targets are three letters from the early-reader tier or a category", "[level]") {
    CHECK(sns::may_be_target(sns::Level::starter, core("sun")));
    CHECK(sns::may_be_target(sns::Level::starter, animal("cat")));
    // Three letters on no list at all.
    CHECK_FALSE(
        sns::may_be_target(sns::Level::starter, {.word = "ado", .core = false, .categories = {}}));
    CHECK_FALSE(sns::may_be_target(sns::Level::starter, core("go")));
    CHECK_FALSE(sns::may_be_target(sns::Level::starter, core("jump")));
}

TEST_CASE("a starter board never asks for an excluded word", "[level]") {
    sns::LexiconWord the = core("the");
    the.starter_excluded = true;
    CHECK_FALSE(sns::may_be_target(sns::Level::starter, the));
}

TEST_CASE("explorer targets are four and five letters from any list", "[level]") {
    CHECK(sns::may_be_target(sns::Level::explorer, core("jump")));
    CHECK(sns::may_be_target(sns::Level::explorer, animal("tiger")));
    CHECK_FALSE(sns::may_be_target(sns::Level::explorer, animal("cat")));
    CHECK_FALSE(sns::may_be_target(sns::Level::explorer, animal("monkey")));
}

TEST_CASE("an open board has no targets", "[level]") {
    CHECK_FALSE(sns::may_be_target(sns::Level::open, core("sun")));
    CHECK_FALSE(sns::may_be_target(sns::Level::open, animal("tiger")));
    for (std::size_t size = 3; size <= 6; ++size) {
        CHECK(sns::target_count(sns::Level::open, size) == 0);
    }
}

TEST_CASE("a bigger board aims for more targets, from three to eight", "[level]") {
    for (const sns::Level level : {sns::Level::starter, sns::Level::explorer}) {
        CHECK(sns::target_count(level, 3) == 3);
        CHECK(sns::target_count(level, 4) == 5);
        CHECK(sns::target_count(level, 5) == 7);
        CHECK(sns::target_count(level, 6) == 8);
        CHECK(sns::target_count(level, 2) == 0);
        CHECK(sns::target_count(level, 7) == 0);
    }
}

TEST_CASE("a level has a name that reads back", "[level]") {
    for (const sns::Level level : {sns::Level::starter, sns::Level::explorer, sns::Level::open}) {
        CHECK(sns::level_from_string(sns::to_string(level)) == level);
    }
    CHECK_FALSE(sns::level_from_string("Starter").has_value());
    CHECK_FALSE(sns::level_from_string("").has_value());
}
