// SPDX-License-Identifier: GPL-3.0-or-later
#include <algorithm>
#include <array>
#include <catch2/catch_test_macros.hpp>
#include <cstdint>
#include <filesystem>
#include <string>
#include <vector>

#include "sns/game_rules.hpp"
#include "sns/lexicon.hpp"
#include "sns/solver.hpp"

namespace {

sns::FoundWord viable(const std::string& word) {
    return sns::FoundWord{.word = word, .path = {sns::Position{0, 0}}, .score = 1};
}

sns::Lexicon small() {
    sns::Lexicon lexicon;
    REQUIRE(lexicon.add(sns::Category::animals, "cat"));
    REQUIRE(lexicon.add(sns::Category::animals, "COW"));
    REQUIRE(lexicon.add(sns::Category::colors, "red"));
    // In two categories: the first of the list names it.
    REQUIRE(lexicon.add(sns::Category::nature, "star"));
    REQUIRE(lexicon.add(sns::Category::shapes, "star"));
    REQUIRE(lexicon.add_core("sat"));
    return lexicon;
}

}  // namespace

TEST_CASE("a lexicon keeps words in lower case, once, with their categories", "[lexicon]") {
    const sns::Lexicon lexicon = small();
    CHECK(lexicon.size() == 5);
    CHECK(lexicon.size(sns::Category::animals) == 2);
    CHECK(lexicon.size(sns::Category::shapes) == 1);
    CHECK(lexicon.core_size() == 1);
    CHECK(lexicon.contains("CAT"));
    CHECK(lexicon.contains("cow"));
    CHECK_FALSE(lexicon.contains("dog"));
    CHECK(lexicon.is_core("SAT"));
    CHECK_FALSE(lexicon.is_core("cat"));
    CHECK(lexicon.categories_of("sat").empty());
    // The order of `categories`, not the order added: nature was added first.
    CHECK(lexicon.categories_of("star") ==
          std::vector<sns::Category>{sns::Category::shapes, sns::Category::nature});
}

TEST_CASE("a lexicon refuses what is not a word and counts a repeat once", "[lexicon]") {
    sns::Lexicon lexicon;
    CHECK_FALSE(lexicon.add(sns::Category::animals, ""));
    CHECK_FALSE(lexicon.add(sns::Category::animals, "ice-cream"));
    CHECK_FALSE(lexicon.add_core("it's"));
    CHECK(lexicon.add(sns::Category::animals, "cat"));
    CHECK(lexicon.add(sns::Category::animals, "Cat"));
    CHECK(lexicon.size() == 1);
    CHECK(lexicon.size(sns::Category::animals) == 1);
}

TEST_CASE("a category hint names the kind, the length and the first letter, never the word",
          "[lexicon][hint]") {
    const sns::Lexicon lexicon = small();
    const std::vector<sns::FoundWord> words = {viable("RED"), viable("CAT"), viable("SAT"),
                                               viable("COW"), viable("STAR")};
    sns::FoundWords found;

    // The shortest of the words in the lexicon, the first alphabetically of those: CAT before COW
    // and RED; SAT is in the tier alone and has no category to name.
    auto hint = sns::category_hint(words, found, lexicon);
    REQUIRE(hint.has_value());
    CHECK(hint->category == sns::Category::animals);
    CHECK(hint->letters == 3);
    CHECK(hint->first_letter == 'C');

    // The same again, and a find of another word does not move it.
    CHECK(sns::category_hint(words, found, lexicon)->first_letter == 'C');
    REQUIRE(found.insert("RED"));
    CHECK(sns::category_hint(words, found, lexicon)->first_letter == 'C');

    // When it is found the next is named.
    REQUIRE(found.insert("CAT"));
    hint = sns::category_hint(words, found, lexicon);
    REQUIRE(hint.has_value());
    CHECK(hint->category == sns::Category::animals);
    CHECK(hint->first_letter == 'C');
    REQUIRE(found.insert("COW"));
    hint = sns::category_hint(words, found, lexicon);
    REQUIRE(hint.has_value());
    CHECK(hint->category == sns::Category::shapes);
    CHECK(hint->letters == 4);
    CHECK(hint->first_letter == 'S');

    // Nothing left in the lexicon, no hint.
    REQUIRE(found.insert("STAR"));
    CHECK_FALSE(sns::category_hint(words, found, lexicon).has_value());
    CHECK_FALSE(sns::category_hint({}, sns::FoundWords{}, lexicon).has_value());
}

TEST_CASE("a lexicon lists each word once, alphabetically, with its tier and categories",
          "[lexicon]") {
    const std::vector<sns::LexiconWord> words = small().words();
    REQUIRE(words.size() == 5);
    CHECK(words[0].word == "cat");
    CHECK(words[1].word == "cow");
    CHECK(words[2].word == "red");
    CHECK(words[3].word == "sat");
    CHECK(words[3].core);
    CHECK(words[3].categories.empty());
    CHECK(words[4].word == "star");
    CHECK_FALSE(words[4].core);
    CHECK(words[4].categories ==
          std::vector<sns::Category>{sns::Category::shapes, sns::Category::nature});
}

TEST_CASE("blocked and excluded words are not words of the lexicon", "[lexicon]") {
    sns::Lexicon lexicon;
    REQUIRE(lexicon.add_core("the"));
    REQUIRE(lexicon.add_starter_excluded("THE"));
    REQUIRE(lexicon.add_blocked("Darn"));
    CHECK_FALSE(lexicon.add_blocked("d-n"));
    CHECK_FALSE(lexicon.add_starter_excluded(""));

    CHECK(lexicon.is_blocked("DARN"));
    CHECK_FALSE(lexicon.is_blocked("the"));
    CHECK_FALSE(lexicon.contains("darn"));
    CHECK(lexicon.size() == 1);
    REQUIRE(lexicon.words().size() == 1);
    CHECK(lexicon.words().front().starter_excluded);
}

TEST_CASE("the shipped lists block no word they teach and exclude only words of the tier",
          "[lexicon][data]") {
    const auto lexicon =
        sns::Lexicon::load_directory(std::filesystem::path(SNS_DATA_DIRECTORY) / "lexicon");
    REQUIRE(lexicon.has_value());
    CHECK(lexicon->blocked().size() > 50);
    std::size_t excluded = 0;
    for (const sns::LexiconWord& entry : lexicon->words()) {
        CAPTURE(entry.word);
        CHECK_FALSE(lexicon->is_blocked(entry.word));
        if (entry.starter_excluded) {
            ++excluded;
            CHECK(entry.core);
            CHECK(entry.categories.empty());
        }
    }
    CHECK(excluded == 32);
    // The examples of the decision stay out, and ordinary words of the tier stay in.
    for (const sns::LexiconWord& entry : lexicon->words()) {
        if (entry.word == "any" || entry.word == "but" || entry.word == "the") {
            CHECK(entry.starter_excluded);
        }
        if (entry.word == "sit" || entry.word == "run") {
            CHECK_FALSE(entry.starter_excluded);
        }
    }
}

TEST_CASE("the shipped block list holds the words a child must never meet", "[lexicon][data]") {
    // The first eight are the hashes game_rules_test.cpp knows them by (FNV-1a, 64 bit), so that
    // this file does not spell them out.
    constexpr std::array<std::uint64_t, 16> never_meet = {
        0x46f05e18e29ecd13ULL, 0x86585b78dafe862aULL, 0x4c6d7290acc036bfULL, 0x6f0b9ec3c2bac013ULL,
        0xe0f0c58862cd1066ULL, 0x751c24ef5fd23b69ULL, 0x6acf1218f748a0dbULL, 0xbed4cc0dc4e48700ULL,
        // Of the words added on 2026-12-24.
        0xe71f9e190541507fULL, 0x622a45762504d12eULL, 0xd5c2c895d63e7948ULL, 0xe095b59b0d068099ULL,
        0x8fc7b5e8e955a6d0ULL, 0x3afe1415d7ed871aULL, 0x28637b22319f7326ULL, 0x8aeafd3d2d6ddf09ULL};
    const auto lexicon =
        sns::Lexicon::load_directory(std::filesystem::path(SNS_DATA_DIRECTORY) / "lexicon");
    REQUIRE(lexicon.has_value());
    std::size_t covered = 0;
    for (const std::string& word : lexicon->blocked()) {
        std::uint64_t hash = 0xcbf29ce484222325ULL;
        for (const char c : word) {
            hash = (hash ^ static_cast<unsigned char>(c)) * 0x100000001b3ULL;
        }
        covered += std::ranges::count(never_meet, hash) > 0 ? 1U : 0U;
    }
    CHECK(covered == never_meet.size());
}

TEST_CASE("the category of a found word is the first it is in", "[lexicon]") {
    const sns::Lexicon lexicon = small();
    CHECK(sns::category_of("cat", lexicon) == sns::Category::animals);
    CHECK(sns::category_of("STAR", lexicon) == sns::Category::shapes);
    CHECK_FALSE(sns::category_of("sat", lexicon).has_value());
    CHECK_FALSE(sns::category_of("dog", lexicon).has_value());
}

TEST_CASE("the shipped lexicon loads, with its tier and its ten categories", "[lexicon][data]") {
    const std::filesystem::path data = SNS_DATA_DIRECTORY;
    const auto lexicon = sns::Lexicon::load_directory(data / "lexicon");
    REQUIRE(lexicon.has_value());
    CHECK(lexicon->core_size() > 100);
    for (const sns::Category category : sns::categories) {
        CAPTURE(sns::to_string(category));
        CHECK(lexicon->size(category) > 10);
    }
    CHECK(lexicon->categories_of("cat") == std::vector<sns::Category>{sns::Category::animals});
    CHECK(lexicon->is_core("about"));
    CHECK_FALSE(lexicon->is_core("cat"));
}

TEST_CASE("a lexicon directory that is not there is an error that says so", "[lexicon]") {
    const auto lexicon = sns::Lexicon::load_directory("no-such-directory-for-the-lexicon");
    REQUIRE_FALSE(lexicon.has_value());
    CHECK(lexicon.error() == sns::LexiconError::cannot_open);
    CHECK_FALSE(sns::to_string(lexicon.error()).empty());
}
