// SPDX-License-Identifier: GPL-3.0-or-later
#include <algorithm>
#include <catch2/catch_test_macros.hpp>
#include <cstdint>
#include <filesystem>
#include <set>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

#include "sns/deal.hpp"
#include "sns/goal_board.hpp"
#include "support/test_support.hpp"

namespace {

using sns::Position;

const sns::Lexicon& shipped_lexicon() {
    static const sns::Lexicon lexicon = [] {
        auto loaded =
            sns::Lexicon::load_directory(std::filesystem::path(SNS_DATA_DIRECTORY) / "lexicon");
        REQUIRE(loaded.has_value());
        return *std::move(loaded);
    }();
    return lexicon;
}

const sns::DiceSets& shipped_dice() {
    static const sns::DiceSets dice = [] {
        auto loaded =
            sns::DiceSets::load_directory(std::filesystem::path(SNS_DATA_DIRECTORY) / "dice");
        REQUIRE(loaded.has_value());
        return *std::move(loaded);
    }();
    return dice;
}

// The words of the shipped lists as the whole dictionary. A case about how a board is made
// does not need the 172,000 words of the English one, which a Debug build takes a while to
// load and to solve against; one case below uses it.
const sns::Dictionary& listed_words() {
    static const sns::Dictionary dictionary = [] {
        sns::Dictionary words;
        for (const sns::LexiconWord& entry : shipped_lexicon().words()) {
            REQUIRE(words.insert(entry.word));
        }
        return words;
    }();
    return dictionary;
}

sns::GoalSources listed() {
    return {listed_words(), shipped_lexicon(), shipped_dice()};
}

sns::GoalBoard made(std::size_t size, sns::Level level, std::uint32_t seed,
                    const sns::RecentTargets& recent = {}) {
    auto board = sns::make_goal_board(listed(), size, level, seed, recent);
    REQUIRE(board.has_value());
    return *std::move(board);
}

std::vector<std::string> words_of(const sns::GoalBoard& board) {
    std::vector<std::string> words;
    for (const sns::GoalTarget& target : board.targets) {
        words.push_back(target.word);
    }
    return words;
}

// What every goal board promises.
void check_goal_board(const sns::GoalBoard& board, std::size_t size, sns::Level level) {
    CHECK(board.level == level);
    CHECK(board.board.rows() == size);
    CHECK(board.board.columns() == size);
    REQUIRE_FALSE(board.targets.empty());
    CHECK(board.targets.size() <= sns::target_count(level, size));

    std::set<std::string> seen;
    std::string previous;
    std::size_t previous_length = 0;
    for (const sns::GoalTarget& target : board.targets) {
        CAPTURE(target.word);
        CHECK(seen.insert(target.word).second);

        // Traceable under the game's adjacency rules.
        const auto spelled = sns::validate_path(board.board, target.path);
        REQUIRE(spelled.has_value());
        CHECK(*spelled == target.word);

        // A word the level allows, with the category the lists give it.
        std::string lower = target.word;
        for (char& c : lower) {
            c = static_cast<char>(c - 'A' + 'a');
        }
        static const std::vector<sns::LexiconWord> all = shipped_lexicon().words();
        const auto entry = std::ranges::find(all, lower, &sns::LexiconWord::word);
        REQUIRE(entry != all.end());
        CHECK(sns::may_be_target(level, size, *entry));
        CHECK(shipped_lexicon().contains(target.word));
        CHECK(target.category == sns::category_of(target.word, shipped_lexicon()));

        // Shortest first, then alphabetically.
        const bool ordered = target.word.size() > previous_length ||
                             (target.word.size() == previous_length && target.word > previous);
        CHECK(ordered);
        previous = target.word;
        previous_length = target.word.size();
    }
}

// A board written by hand, for the rules:
//
//     C A T
//     X O W
//     S E A
sns::GoalBoard by_hand(const sns::Dictionary& dictionary) {
    sns::Board board = sns::test::board_of("CAT/XOW/SEA");
    std::vector<sns::FoundWord> words =
        sns::viable_words(board, sns::WordSets::standard(dictionary));
    std::vector<sns::GoalTarget> targets = {
        {"CAT", {{0, 0}, {0, 1}, {0, 2}}, sns::Category::animals},
        {"SEA", {{2, 0}, {2, 1}, {2, 2}}, std::nullopt},
    };
    return {std::move(board), sns::Level::starter, std::move(targets), std::move(words)};
}

sns::Dictionary hand_words() {
    return sns::test::dictionary_of({"cat", "sea", "cow", "tow", "at"});
}

const std::vector<Position> cat = {{0, 0}, {0, 1}, {0, 2}};
const std::vector<Position> sea = {{2, 0}, {2, 1}, {2, 2}};
const std::vector<Position> cow = {{0, 0}, {1, 1}, {1, 2}};

}  // namespace

TEST_CASE("every target of a goal board can be traced and suits its level", "[goal]") {
    for (const sns::Level level : {sns::Level::starter, sns::Level::explorer}) {
        for (std::size_t size = 3; size <= 6; ++size) {
            for (std::uint32_t seed = 1; seed <= 3; ++seed) {
                CAPTURE(sns::to_string(level), size, seed);
                check_goal_board(made(size, level, seed), size, level);
            }
        }
    }
}

TEST_CASE("a goal board of the shipped data has its targets among every word on it",
          "[goal][data]") {
    const auto board =
        sns::make_goal_board({sns::test::shipped_english(), shipped_lexicon(), shipped_dice()}, 3,
                             sns::Level::starter, 1);
    REQUIRE(board.has_value());
    check_goal_board(*board, 3, sns::Level::starter);
    CHECK(board->targets.size() == 3);
    // Every dictionary word on the board is there to be a bonus.
    CHECK(board->words.size() ==
          sns::viable_words(board->board, sns::WordSets::standard(sns::test::shipped_english()))
              .size());
    CHECK(board->words.size() >= board->targets.size());
}

TEST_CASE("a seed is a goal board", "[goal]") {
    const sns::GoalBoard first = made(4, sns::Level::explorer, 77);
    const sns::GoalBoard again = made(4, sns::Level::explorer, 77);
    CHECK(sns::test::text_of(first.board) == sns::test::text_of(again.board));
    CHECK(words_of(first) == words_of(again));

    const sns::GoalBoard other = made(4, sns::Level::explorer, 78);
    CHECK(sns::test::text_of(first.board) != sns::test::text_of(other.board));
}

TEST_CASE("no target is inside another, and the filler has no J, Q, X or Z", "[goal]") {
    for (std::uint32_t seed = 1; seed <= 12; ++seed) {
        CAPTURE(seed);
        const sns::GoalBoard board = made(4, sns::Level::explorer, seed);
        const std::vector<std::string> words = words_of(board);
        for (const std::string& word : words) {
            for (const std::string& other : words) {
                if (&word != &other) {
                    CAPTURE(word, other);
                    CHECK_FALSE(word.contains(other));
                }
            }
        }
        // A tile no target's path uses may still be one a target could be traced
        // through another way, so only letters no target has are looked at.
        std::string target_letters;
        for (const std::string& word : words) {
            target_letters += word;
        }
        for (std::size_t row = 0; row < 4; ++row) {
            for (std::size_t column = 0; column < 4; ++column) {
                const char letter = board.board.tile({row, column}).front();
                if (std::string_view("JQXZ").contains(letter)) {
                    CHECK(target_letters.contains(letter));
                }
            }
        }
    }
}

TEST_CASE("a seed is the same goal board on every compiler", "[goal]") {
    // Words of the case's own, so that an edit of the shipped lists does not move it.
    sns::Lexicon lexicon;
    sns::Dictionary words;
    for (const char* word :
         {"big", "can", "day", "fun", "get", "hot", "men", "net", "pit", "run", "sat", "ten"}) {
        REQUIRE(lexicon.add_core(word));
        REQUIRE(words.insert(word));
    }
    const auto board =
        sns::make_goal_board({words, lexicon, shipped_dice()}, 3, sns::Level::starter, 2026);
    REQUIRE(board.has_value());
    CHECK(sns::test::text_of(board->board, "") == "NAY/ETD/MNM");
    CHECK(words_of(*board) == std::vector<std::string>{"DAY", "MEN", "NET"});
}

TEST_CASE("the targets of recent boards are passed over", "[goal]") {
    const sns::GoalBoard first = made(3, sns::Level::starter, 5);
    sns::RecentTargets recent;
    recent.record(words_of(first));
    const sns::GoalBoard next = made(3, sns::Level::starter, 5, recent);
    for (const std::string& word : words_of(next)) {
        CAPTURE(word);
        CHECK_FALSE(recent.contains(word));
    }
}

TEST_CASE("recent targets are used again when there are no others", "[goal]") {
    sns::Lexicon lexicon;
    REQUIRE(lexicon.add_core("sun"));
    sns::RecentTargets recent;
    recent.record({"SUN"});
    const sns::Dictionary words = sns::test::dictionary_of({"sun"});
    const auto board =
        sns::make_goal_board({words, lexicon, shipped_dice()}, 3, sns::Level::starter, 1, recent);
    REQUIRE(board.has_value());
    CHECK(words_of(*board) == std::vector<std::string>{"SUN"});
}

TEST_CASE("a target with qu lies on the Qu tile", "[goal]") {
    sns::Lexicon lexicon;
    REQUIRE(lexicon.add_core("quit"));
    const sns::Dictionary words = sns::test::dictionary_of({"quit"});
    const auto board =
        sns::make_goal_board({words, lexicon, shipped_dice()}, 3, sns::Level::explorer, 1);
    REQUIRE(board.has_value());
    REQUIRE(board->targets.size() == 1);
    const sns::GoalTarget& target = board->targets.front();
    CHECK(target.word == "QUIT");
    CHECK(target.path.size() == 3);
    CHECK(board->board.tile(target.path.front()) == "QU");
}

TEST_CASE("an open board is the standard board of the seed, with no targets", "[goal]") {
    for (std::uint32_t seed = 1; seed <= 20; ++seed) {
        CAPTURE(seed);
        const sns::GoalBoard open = made(4, sns::Level::open, seed);
        const auto standard = sns::deal_standard_board(
            *shipped_dice().find(4), sns::WordSets::standard(listed_words()), seed);
        REQUIRE(standard.has_value());
        CHECK(sns::test::text_of(open.board) == sns::test::text_of(standard->board));
        CHECK(open.targets.empty());
        CHECK(open.words.size() == standard->viable.size());
    }
}

TEST_CASE("a goal board that cannot be made is an error that says why", "[goal]") {
    for (const std::size_t size : {std::size_t{2}, std::size_t{7}}) {
        const auto board = sns::make_goal_board(listed(), size, sns::Level::starter, 1);
        REQUIRE_FALSE(board.has_value());
        CHECK(board.error() == sns::GoalError::bad_size);
    }

    // No word of the lists suits the level: a word of six letters, and a Q with no U,
    // which no tile spells.
    sns::Lexicon lexicon;
    REQUIRE(lexicon.add(sns::Category::animals, "monkey"));
    REQUIRE(lexicon.add(sns::Category::animals, "qoph"));
    const sns::Dictionary words = sns::test::dictionary_of({"monkey", "qoph"});
    const sns::GoalSources sources{words, lexicon, shipped_dice()};
    for (const sns::Level level : {sns::Level::starter, sns::Level::explorer}) {
        const auto board = sns::make_goal_board(sources, 3, level, 1);
        REQUIRE_FALSE(board.has_value());
        CHECK(board.error() == sns::GoalError::no_target_words);
    }

    for (const sns::GoalError error : {sns::GoalError::bad_size, sns::GoalError::no_target_words,
                                       sns::GoalError::bad_board, sns::GoalError::no_clean_board}) {
        CHECK_FALSE(sns::to_string(error).empty());
    }
}

TEST_CASE("no starter or explorer board holds a blocked word", "[goal][block]") {
    // Every blocked word is a real word here, so a board could hold any of them.
    sns::Dictionary words;
    for (const sns::LexiconWord& entry : shipped_lexicon().words()) {
        REQUIRE(words.insert(entry.word));
    }
    for (const std::string& blocked : shipped_lexicon().blocked()) {
        REQUIRE(words.insert(blocked));
    }
    const sns::GoalSources sources{words, shipped_lexicon(), shipped_dice()};
    for (const sns::Level level : {sns::Level::starter, sns::Level::explorer}) {
        for (std::size_t size = 3; size <= 5; ++size) {
            for (std::uint32_t seed = 1; seed <= 4; ++seed) {
                CAPTURE(sns::to_string(level), size, seed);
                const auto board = sns::make_goal_board(sources, size, level, seed);
                REQUIRE(board.has_value());
                for (const sns::FoundWord& word : board->words) {
                    CHECK_FALSE(shipped_lexicon().is_blocked(word.word));
                }
            }
        }
    }
}

TEST_CASE("a word with a blocked word inside it is never a target", "[goal][block]") {
    // PAT backwards is the blocked TAP, and RAT is blocked itself, so only SUN can be
    // asked for.
    sns::Lexicon lexicon;
    for (const char* word : {"pat", "sun", "rat"}) {
        REQUIRE(lexicon.add_core(word));
    }
    REQUIRE(lexicon.add_blocked("tap"));
    REQUIRE(lexicon.add_blocked("rat"));
    const sns::Dictionary words = sns::test::dictionary_of({"pat", "tap", "sun", "rat"});
    const auto board =
        sns::make_goal_board({words, lexicon, shipped_dice()}, 3, sns::Level::starter, 1);
    REQUIRE(board.has_value());
    CHECK(words_of(*board) == std::vector<std::string>{"SUN"});
}

TEST_CASE("when every board would hold a blocked word there is none", "[goal][block]") {
    // Every three letters but the target's own are blocked, so the first filler tile
    // spells one whatever it is.
    sns::Lexicon lexicon;
    REQUIRE(lexicon.add_core("cat"));
    sns::Dictionary words;
    REQUIRE(words.insert("cat"));
    std::string word = "aaa";
    for (word[0] = 'a'; word[0] <= 'z'; ++word[0]) {
        for (word[1] = 'a'; word[1] <= 'z'; ++word[1]) {
            for (word[2] = 'a'; word[2] <= 'z'; ++word[2]) {
                if (word != "cat" && word != "tac") {
                    REQUIRE(words.insert(word));
                    REQUIRE(lexicon.add_blocked(word));
                }
            }
        }
    }
    const auto board =
        sns::make_goal_board({words, lexicon, shipped_dice()}, 3, sns::Level::starter, 1);
    REQUIRE_FALSE(board.has_value());
    CHECK(board.error() == sns::GoalError::no_clean_board);
}

TEST_CASE("a blocked word is never a bonus at any level", "[goal][block]") {
    const sns::Dictionary words = hand_words();
    sns::GoalBoard board = by_hand(words);
    sns::Lexicon lexicon;
    REQUIRE(lexicon.add_blocked("cow"));
    const sns::GoalSources sources{words, lexicon, shipped_dice()};
    const sns::FoundWords found;

    const sns::GoalTrace refused = sns::classify_goal_path(board, cow, sources, found);
    CHECK(refused.find == sns::GoalFind::not_a_word);
    CHECK(refused.word.empty());

    // Open is the standard board, and the block list applies there too (decided 2026-12-12).
    board.level = sns::Level::open;
    board.targets.clear();
    const sns::GoalTrace open = sns::classify_goal_path(board, cow, sources, found);
    CHECK(open.find == sns::GoalFind::not_a_word);
    CHECK(open.word.empty());
}

TEST_CASE("a traced word on a goal board is a target, a bonus or not a word", "[goal][rules]") {
    const sns::Dictionary words = hand_words();
    const sns::GoalBoard board = by_hand(words);
    const sns::Lexicon lexicon;
    const sns::GoalSources sources{words, lexicon, shipped_dice()};
    const sns::FoundWords found;

    const sns::GoalTrace target = sns::classify_goal_path(board, sea, sources, found);
    CHECK(target.find == sns::GoalFind::target);
    CHECK(target.word == "SEA");
    CHECK(target.target == std::size_t{1});

    const sns::GoalTrace bonus = sns::classify_goal_path(board, cow, sources, found);
    CHECK(bonus.find == sns::GoalFind::bonus);
    CHECK(bonus.word == "COW");
    CHECK_FALSE(bonus.target.has_value());

    // Not a word, two letters, and a path that jumps.
    const std::vector<Position> nonsense = {{0, 0}, {1, 0}, {2, 0}};
    const std::vector<Position> two = {{0, 1}, {0, 2}};
    const std::vector<Position> jump = {{0, 0}, {2, 2}};
    for (const auto& path : {nonsense, two, jump}) {
        const sns::GoalTrace refused = sns::classify_goal_path(board, path, sources, found);
        CHECK(refused.find == sns::GoalFind::not_a_word);
        CHECK(refused.word.empty());
        CHECK_FALSE(refused.target.has_value());
    }
    CHECK(sns::classify_goal_path(board, jump, sources, found).fault ==
          sns::PathError::not_adjacent);
}

TEST_CASE("a word found before on a goal board is already found", "[goal][rules]") {
    const sns::Dictionary words = hand_words();
    const sns::GoalBoard board = by_hand(words);
    const sns::Lexicon lexicon;
    const sns::GoalSources sources{words, lexicon, shipped_dice()};
    sns::FoundWords found;
    REQUIRE(found.insert("CAT"));
    REQUIRE(found.insert("COW"));

    const sns::GoalTrace target = sns::classify_goal_path(board, cat, sources, found);
    CHECK(target.find == sns::GoalFind::already_found);
    CHECK(target.target == std::size_t{0});

    const sns::GoalTrace bonus = sns::classify_goal_path(board, cow, sources, found);
    CHECK(bonus.find == sns::GoalFind::already_found);
    CHECK_FALSE(bonus.target.has_value());
}

TEST_CASE("a goal board is cleared when every target is found, bonus words or not",
          "[goal][rules]") {
    const sns::Dictionary words = hand_words();
    const sns::GoalBoard board = by_hand(words);
    sns::FoundWords found;
    CHECK_FALSE(sns::is_goal_cleared(board, found));
    REQUIRE(found.insert("CAT"));
    REQUIRE(found.insert("COW"));
    CHECK_FALSE(sns::is_goal_cleared(board, found));
    REQUIRE(found.insert("SEA"));
    CHECK(sns::is_goal_cleared(board, found));
}

TEST_CASE("a board with no targets is cleared when every word on it is found", "[goal][rules]") {
    const sns::Dictionary words = hand_words();
    sns::GoalBoard board = by_hand(words);
    board.level = sns::Level::open;
    board.targets.clear();

    sns::FoundWords found;
    for (const sns::FoundWord& word : board.words) {
        CHECK_FALSE(sns::is_goal_cleared(board, found));
        REQUIRE(found.insert(word.word));
    }
    CHECK(sns::is_goal_cleared(board, found));
    CHECK_FALSE(sns::next_goal_clue(board, sns::FoundWords{}).has_value());
}

TEST_CASE("a clue gives the category, the length and the start tile of a target", "[goal][hint]") {
    const sns::Dictionary words = hand_words();
    const sns::GoalBoard board = by_hand(words);
    sns::FoundWords found;

    const auto first = sns::goal_clue(board, 0, found);
    REQUIRE(first.has_value());
    CHECK(first->target == 0);
    CHECK(first->category == sns::Category::animals);
    CHECK(first->letters == 3);
    CHECK(first->start == Position{0, 0});

    // A word of the early-reader tier alone has no category to name.
    const auto second = sns::goal_clue(board, 1, found);
    REQUIRE(second.has_value());
    CHECK_FALSE(second->category.has_value());
    CHECK(second->start == Position{2, 0});

    CHECK_FALSE(sns::goal_clue(board, 2, found).has_value());
    REQUIRE(found.insert("CAT"));
    CHECK_FALSE(sns::goal_clue(board, 0, found).has_value());
}

TEST_CASE("the next clue is the same until its target is found", "[goal][hint]") {
    const sns::Dictionary words = hand_words();
    const sns::GoalBoard board = by_hand(words);
    sns::FoundWords found;

    // Both are three letters; CAT starts nearer the top left.
    REQUIRE(sns::next_goal_clue(board, found).has_value());
    CHECK(sns::next_goal_clue(board, found)->target == 0);
    REQUIRE(found.insert("COW"));
    CHECK(sns::next_goal_clue(board, found)->target == 0);
    REQUIRE(found.insert("CAT"));
    REQUIRE(sns::next_goal_clue(board, found).has_value());
    CHECK(sns::next_goal_clue(board, found)->target == 1);
    REQUIRE(found.insert("SEA"));
    CHECK_FALSE(sns::next_goal_clue(board, found).has_value());
}

TEST_CASE("what a trace is has a name", "[goal]") {
    CHECK(sns::to_string(sns::GoalFind::target) == "target");
    CHECK(sns::to_string(sns::GoalFind::bonus) == "bonus");
    CHECK(sns::to_string(sns::GoalFind::already_found) == "already_found");
    CHECK(sns::to_string(sns::GoalFind::not_a_word) == "not_a_word");
}

// ---------------------------------------------------------------------------
// A board that is already there (goal_board_on): a real box of letter dice.

namespace {

// A lexicon of the case's own, so that the rule can be read off the words.
struct RealBoard {
    sns::Dictionary dictionary;
    sns::Lexicon lexicon;

    [[nodiscard]] sns::GoalSources sources() const { return {dictionary, lexicon, shipped_dice()}; }
    [[nodiscard]] sns::GoalBoard on(std::string_view letters, sns::Level level) const {
        return sns::goal_board_on(sources(), sns::test::board_of(letters), level);
    }
};

// On this board:  C A T
//                 O R E
//                 W D N
// CAT, CAR, COW, ART, RAT, RED, TEN, DEN, OAR are there to be traced, and CART, CORD.
constexpr std::string_view real_letters = "CAT/ORE/WDN";

RealBoard real_board() {
    RealBoard real;
    for (const char* word :
         {"cat", "car", "cow", "art", "rat", "red", "ten", "den", "oar", "cart", "cord", "dog"}) {
        REQUIRE(real.dictionary.insert(word));
    }
    // The early-reader tier, in a family or not.
    for (const char* word : {"red", "ten"}) {
        REQUIRE(real.lexicon.add_core(word));
    }
    REQUIRE(real.lexicon.add(sns::Category::colors, "red"));
    // In a family only.
    for (const char* word : {"cat", "cow", "rat", "dog"}) {
        REQUIRE(real.lexicon.add(sns::Category::animals, word));
    }
    REQUIRE(real.lexicon.add(sns::Category::transport, "car"));
    REQUIRE(real.lexicon.add(sns::Category::transport, "cart"));
    REQUIRE(real.lexicon.add(sns::Category::home, "cord"));
    return real;
}

}  // namespace

TEST_CASE("a real board's goal words are the list words it holds", "[goal][real]") {
    const RealBoard real = real_board();
    const sns::GoalBoard board = real.on(real_letters, sns::Level::starter);

    CHECK(board.level == sns::Level::starter);
    CHECK(board.board.tile({0, 0}) == "C");
    // Three for a 3x3: the words in a family, the early-reader one of them first (RED), then in
    // alphabetical order (CAR, CAT). TEN is in no family and there are enough that are. DOG is
    // in a list and not on the board; ART is on the board and in no list. The slots are
    // alphabetical.
    CHECK(words_of(board) == std::vector<std::string>{"CAR", "CAT", "RED"});
    for (const sns::GoalTarget& target : board.targets) {
        CAPTURE(target.word);
        const auto spelled = sns::validate_path(board.board, target.path);
        REQUIRE(spelled.has_value());
        CHECK(*spelled == target.word);
    }
    CHECK(board.targets[0].category == sns::Category::transport);
    CHECK(board.targets[1].category == sns::Category::animals);
    CHECK(board.targets[2].category == sns::Category::colors);

    // Every other word of the board is a bonus.
    const auto art = std::ranges::find(board.words, std::string("ART"), &sns::FoundWord::word);
    REQUIRE(art != board.words.end());
    CHECK(sns::classify_goal_path(board, art->path, real.sources(), {}).find ==
          sns::GoalFind::bonus);
    CHECK(sns::classify_goal_path(board, board.targets[0].path, real.sources(), {}).find ==
          sns::GoalFind::target);
}

TEST_CASE("an early-reader word in no family fills a real board's slot after the others",
          "[goal][real]") {
    RealBoard real;
    for (const char* word : {"cat", "ten"}) {
        REQUIRE(real.dictionary.insert(word));
    }
    REQUIRE(real.lexicon.add(sns::Category::animals, "cat"));
    REQUIRE(real.lexicon.add_core("ten"));
    const sns::GoalBoard board = real.on(real_letters, sns::Level::starter);
    CHECK(words_of(board) == std::vector<std::string>{"CAT", "TEN"});
    CHECK_FALSE(board.targets[1].category.has_value());  // a plain jewel
}

TEST_CASE("a real board's explorer words are the longer ones", "[goal][real]") {
    const RealBoard real = real_board();
    // CART holds CAR, but CAR is no explorer word; CART and CORD do not nest.
    CHECK(words_of(real.on(real_letters, sns::Level::explorer)) ==
          std::vector<std::string>{"CART", "CORD"});
}

TEST_CASE("a real board with no list word has no slots and is played for its words",
          "[goal][real]") {
    RealBoard real;
    REQUIRE(real.dictionary.insert("art"));
    REQUIRE(real.lexicon.add(sns::Category::animals, "dog"));
    const sns::GoalBoard board = real.on(real_letters, sns::Level::starter);
    CHECK(board.targets.empty());
    REQUIRE(board.words.size() == 1);
    CHECK(sns::classify_goal_path(board, board.words[0].path, real.sources(), {}).find ==
          sns::GoalFind::bonus);
    sns::FoundWords found;
    CHECK_FALSE(sns::is_goal_cleared(board, found));
    found.insert("ART");
    CHECK(sns::is_goal_cleared(board, found));
}

TEST_CASE("an open real board has no goal words", "[goal][real]") {
    const RealBoard real = real_board();
    CHECK(real.on(real_letters, sns::Level::open).targets.empty());
}

TEST_CASE("a blocked word on a real board is neither a goal nor a bonus, at any level",
          "[goal][real]") {
    RealBoard real = real_board();
    REQUIRE(real.lexicon.add_blocked("rat"));
    const sns::GoalBoard board = real.on(real_letters, sns::Level::starter);
    CHECK(std::ranges::none_of(board.words,
                               [](const sns::FoundWord& word) { return word.word == "RAT"; }));
    CHECK(std::ranges::none_of(board.targets,
                               [](const sns::GoalTarget& word) { return word.word == "RAT"; }));
    // Nor on the open board, to which the block list applies as well.
    const sns::GoalBoard open = real.on(real_letters, sns::Level::open);
    CHECK(std::ranges::none_of(open.words,
                               [](const sns::FoundWord& word) { return word.word == "RAT"; }));
    CHECK(open.targets.empty());
}

TEST_CASE("a real board takes no more goal words than a made board of its size", "[goal][real]") {
    // The shipped lists on a board with plenty of them.
    const sns::GoalBoard source = made(4, sns::Level::starter, 11);
    const sns::GoalBoard board = sns::goal_board_on(listed(), source.board, sns::Level::starter);
    check_goal_board(board, 4, sns::Level::starter);
    for (const sns::GoalTarget& a : board.targets) {
        for (const sns::GoalTarget& b : board.targets) {
            CHECK((&a == &b || !a.word.contains(b.word)));
        }
    }
}

TEST_CASE("a large open board is dealt however many rolls hold a blocked word", "[goal][block]") {
    // Seeds whose first twenty 6x6 rolls each hold a word of the shipped list, 534 with the
    // list as it was before 2026-12-24 too.
    const sns::GoalSources sources{sns::test::shipped_english(), shipped_lexicon(), shipped_dice()};
    for (const std::uint32_t seed : {10U, 14U, 534U}) {
        CAPTURE(seed);
        const auto board = sns::make_goal_board(sources, 6, sns::Level::open, seed);
        REQUIRE(board.has_value());
        CHECK(std::ranges::none_of(board->words, [](const sns::FoundWord& word) {
            return shipped_lexicon().is_blocked(word.word);
        }));
    }
}

TEST_CASE("an open board never holds a blocked word, and is the next seed's when it would",
          "[goal][block]") {
    // The whole English dictionary, in which the block list's words are real words.
    const sns::GoalSources sources{sns::test::shipped_english(), shipped_lexicon(), shipped_dice()};
    bool skipped_one = false;
    for (std::size_t size = 4; size <= 5; ++size) {
        for (std::uint32_t seed = 1; seed <= 12; ++seed) {
            CAPTURE(size, seed);
            const auto board = sns::make_goal_board(sources, size, sns::Level::open, seed);
            REQUIRE(board.has_value());
            CHECK(board->targets.empty());
            for (const sns::FoundWord& word : board->words) {
                CHECK_FALSE(shipped_lexicon().is_blocked(word.word));
            }
            const auto standard = sns::deal_standard_board(
                *shipped_dice().find(size), sns::WordSets::standard(sns::test::shipped_english()),
                seed);
            REQUIRE(standard.has_value());
            if (sns::test::text_of(standard->board) != sns::test::text_of(board->board)) {
                skipped_one = true;
                CHECK(std::ranges::any_of(standard->viable, [](const sns::FoundWord& word) {
                    return shipped_lexicon().is_blocked(word.word);
                }));
            }
        }
    }
    // Some seed of these held one, so the case has held the rule down.
    CHECK(skipped_one);
}
