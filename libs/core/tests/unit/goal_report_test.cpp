// SPDX-License-Identifier: GPL-3.0-or-later
//
// The firsts of the week and the ideas for a parent (sns/goal_report.hpp).
#include <catch2/catch_test_macros.hpp>
#include <cstddef>
#include <optional>
#include <string>
#include <vector>

#include "sns/calendar.hpp"
#include "sns/goal_report.hpp"

namespace {

using sns::Category;
using sns::GoalFirst;

constexpr sns::Day monday = sns::day_from_civil(2026, 10, 12);
constexpr sns::Day last_week = monday - 3;

sns::Lexicon lexicon() {
    sns::Lexicon lists;
    for (const char* word : {"cat", "chick", "sheep"}) {
        REQUIRE(lists.add(Category::animals, word));
    }
    for (const char* word : {"cheese", "jam"}) {
        REQUIRE(lists.add(Category::food, word));
    }
    REQUIRE(lists.add(Category::clothes, "hat"));
    REQUIRE(lists.add(Category::home, "shelf"));
    REQUIRE(lists.add_blocked("rudeword"));
    return lists;
}

}  // namespace

TEST_CASE("the first word of a length this week is a first", "[goal][report]") {
    sns::GoalStore store = sns::GoalStore::in_memory();
    store.record_goal("tin", false, last_week);
    store.record_goal("ship", false, last_week);
    store.record_goal("train", false, monday + 1);
    store.record_goal("bring", false, monday + 2);
    store.record_goal("lamp", false, monday + 2);

    CHECK(sns::goal_firsts(store.data(), {}, lexicon(), monday) ==
          std::vector<GoalFirst>{{.category = std::nullopt, .word = "train"}});
}

TEST_CASE("a first is said in its own week only", "[goal][report]") {
    sns::GoalStore store = sns::GoalStore::in_memory();
    store.record_goal("train", false, monday);
    CHECK(sns::goal_firsts(store.data(), {}, lexicon(), monday).size() == 1);

    // Found again the week after: it is not new then.
    store.record_goal("train", false, monday + 7);
    CHECK(sns::goal_firsts(store.data(), {}, lexicon(), monday + 7).empty());
}

TEST_CASE("three letters is never a first of its length", "[goal][report]") {
    sns::GoalStore store = sns::GoalStore::in_memory();
    store.record_goal("tin", false, monday);
    CHECK(sns::goal_firsts(store.data(), {}, lexicon(), monday).empty());
}

TEST_CASE("a length found on a real board before is not a first", "[goal][report]") {
    sns::GoalStore store = sns::GoalStore::in_memory();
    store.record_bonus("train", monday);
    const std::vector<sns::VaultWord> before{{.word = "plant", .first_day = last_week}};
    CHECK(sns::goal_firsts(store.data(), before, lexicon(), monday).empty());

    const std::vector<sns::VaultWord> now{{.word = "plants", .first_day = monday}};
    CHECK(sns::goal_firsts(store.data(), now, lexicon(), monday) ==
          std::vector<GoalFirst>{{.category = std::nullopt, .word = "plants"},
                                 {.category = std::nullopt, .word = "train"}});
}

TEST_CASE("the first goal word of a family is a first, and a bonus word is not", "[goal][report]") {
    sns::GoalStore store = sns::GoalStore::in_memory();
    store.record_goal("hat", false, last_week);
    store.record_goal("cat", false, monday);
    store.record_bonus("jam", monday);
    CHECK(sns::goal_firsts(store.data(), {}, lexicon(), monday) ==
          std::vector<GoalFirst>{{.category = Category::animals, .word = "cat"}});
}

TEST_CASE("the firsts are the longest words and then the families, three at most",
          "[goal][report]") {
    sns::GoalStore store = sns::GoalStore::in_memory();
    for (const char* word : {"cheese", "sheep", "hat", "shelf"}) {
        store.record_goal(word, false, monday);
    }
    CHECK(sns::goal_firsts(store.data(), {}, lexicon(), monday) ==
          std::vector<GoalFirst>{{.category = std::nullopt, .word = "cheese"},
                                 {.category = std::nullopt, .word = "sheep"},
                                 {.category = Category::animals, .word = "sheep"}});
}

TEST_CASE("a word on the block list is never named", "[goal][report]") {
    const std::vector<sns::VaultWord> vault{{.word = "rudeword", .first_day = monday}};
    CHECK(sns::goal_firsts({}, vault, lexicon(), monday).empty());
}

TEST_CASE("a full list of words says no firsts", "[goal][report]") {
    sns::GoalData data;
    for (std::size_t i = 0; i < sns::max_goal_words; ++i) {
        data.words.push_back({.word = "train", .first_day = monday, .as_goal = 1});
    }
    CHECK(sns::goal_firsts(data, {}, lexicon(), monday).empty());
    data.words.pop_back();
    CHECK_FALSE(sns::goal_firsts(data, {}, lexicon(), monday).empty());
}

TEST_CASE("the ideas come from this week's goal words", "[goal][report]") {
    sns::GoalStore store = sns::GoalStore::in_memory();
    CHECK(sns::goal_ideas(store.data(), lexicon(), monday) == sns::GoalIdeas{});
    store.record_goal("cat", true, last_week);
    store.record_bonus("chick", monday);
    CHECK(sns::goal_ideas(store.data(), lexicon(), monday) == sns::GoalIdeas{});

    store.record_goal("hat", false, monday);
    store.record_goal("cheese", false, monday);
    store.record_goal("jam", false, monday + 1);
    const sns::GoalIdeas ideas = sns::goal_ideas(store.data(), lexicon(), monday);
    CHECK(ideas.family == sns::FamilyIdea{.category = Category::food, .word = "jam"});
    CHECK(ideas.letters == sns::LettersIdea{.letters = "ch", .word = "cheese"});
    CHECK(ideas.spell.empty());
}

TEST_CASE("the letters are those most words start with", "[goal][report]") {
    sns::GoalStore store = sns::GoalStore::in_memory();
    for (const char* word : {"chick", "shelf", "sheep", "fish"}) {
        store.record_goal(word, false, monday);
    }
    CHECK(sns::goal_ideas(store.data(), lexicon(), monday).letters ==
          sns::LettersIdea{.letters = "sh", .word = "sheep"});
}

TEST_CASE("a word to spell has only been found with the help shown", "[goal][report]") {
    sns::GoalStore store = sns::GoalStore::in_memory();
    store.record_goal("cat", true, monday);
    store.record_goal("hat", true, monday);
    CHECK(sns::goal_ideas(store.data(), lexicon(), monday).spell == "cat");
    store.record_goal("cat", false, monday + 1);
    CHECK(sns::goal_ideas(store.data(), lexicon(), monday).spell == "hat");
    store.record_bonus("hat", monday + 1);
    CHECK(sns::goal_ideas(store.data(), lexicon(), monday).spell.empty());
}
