// SPDX-License-Identifier: GPL-3.0-or-later
//
// Playing a goal-word board (sns/goal_session.hpp), making one a step at a time
// (sns::GoalBoardMaker) and laying the dice to show it (sns::place_dice).
#include <algorithm>
#include <catch2/catch_test_macros.hpp>
#include <cstdint>
#include <filesystem>
#include <set>
#include <string>
#include <vector>

#include "sns/dice.hpp"
#include "sns/goal_session.hpp"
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

const sns::Dictionary& small_words() {
    static const sns::Dictionary dictionary =
        sns::test::dictionary_of({"cat", "dog", "sun", "cot"});
    return dictionary;
}

sns::GoalSources small() {
    return {small_words(), shipped_lexicon(), shipped_dice()};
}

// CAT and DOG are the goals; SUN and COT are on the board and are not.
//
//   C A T
//   D O G
//   S U N
const std::vector<Position> cat{{0, 0}, {0, 1}, {0, 2}};
const std::vector<Position> dog{{1, 0}, {1, 1}, {1, 2}};
const std::vector<Position> sun{{2, 0}, {2, 1}, {2, 2}};
const std::vector<Position> cot{{0, 0}, {1, 1}, {0, 2}};

sns::GoalBoard hand_made() {
    sns::Board board = sns::test::board_of("C A T/D O G/S U N");
    auto words = sns::viable_words(board, sns::WordSets::standard(small_words()));
    return {std::move(board),
            sns::Level::starter,
            {{"CAT", cat, sns::Category::animals}, {"DOG", dog, sns::Category::animals}},
            std::move(words)};
}

}  // namespace

TEST_CASE("a goal board is played to the end: a jewel a goal word, a star a bonus word",
          "[goal][session]") {
    sns::GoalSession session(small(), hand_made());

    const sns::GoalPlay bonus = session.trace(sun);
    CHECK(bonus.find == sns::GoalFind::bonus);
    CHECK(bonus.word == "SUN");
    CHECK_FALSE(bonus.target.has_value());
    CHECK(session.jewels() == 0);
    CHECK(session.stars() == 1);

    const sns::GoalPlay first = session.trace(dog);
    CHECK(first.find == sns::GoalFind::target);
    CHECK(first.target == 1U);
    CHECK_FALSE(first.cleared);
    CHECK(session.found(1));
    CHECK_FALSE(session.found(0));

    CHECK(session.trace(dog).find == sns::GoalFind::already_found);
    CHECK(session.trace(sun).find == sns::GoalFind::already_found);
    CHECK(session.trace(std::vector<Position>{{0, 0}, {0, 1}}).find == sns::GoalFind::not_a_word);
    CHECK(session.jewels() == 1);
    CHECK(session.stars() == 1);
    CHECK(session.bonus_words().size() == 1);

    const sns::GoalPlay last = session.trace(cat);
    CHECK(last.find == sns::GoalFind::target);
    CHECK(last.cleared);
    CHECK(session.cleared());
    CHECK(session.targets_found() == 2);

    // A cleared board counts nothing more.
    CHECK(session.trace(cot).find == sns::GoalFind::not_a_word);
    CHECK(session.stars() == 1);
    CHECK_FALSE(session.help().has_value());
}

TEST_CASE("the help for a goal board stays on one word until it is found", "[goal][session]") {
    sns::GoalSession session(small(), hand_made());

    const auto first = session.help();
    REQUIRE(first.has_value());
    CHECK(first->target == 0U);
    CHECK(first->category == sns::Category::animals);
    CHECK(first->letters == 3);
    CHECK(first->tiles == std::vector<Position>{cat[0], cat[1]});

    // A bonus word does not move it.
    CHECK(session.trace(sun).find == sns::GoalFind::bonus);
    REQUIRE(session.help().has_value());
    CHECK(session.help()->target == 0U);

    // The child asks about the other slot, and the help follows.
    REQUIRE(session.help(1).has_value());
    CHECK(session.lit()->target == 1U);
    CHECK_FALSE(session.help(9).has_value());
    CHECK(session.lit()->target == 1U);

    const sns::GoalPlay found = session.trace(dog);
    CHECK(found.helped);
    CHECK_FALSE(session.lit().has_value());

    session.dismiss_help();
    // CAT was shown too, before the child asked about DOG.
    CHECK(session.trace(cat).helped);
}

TEST_CASE("a word found with no help shown is not a helped find", "[goal][session]") {
    sns::GoalSession session(small(), hand_made());
    CHECK_FALSE(session.trace(cat).helped);
}

namespace {

// The same board with more words on it, so that a child can find many bonus words
// and not the goal words: CAT and DOG are the goals; there are eight others.
const sns::Dictionary& rich_words() {
    static const sns::Dictionary dictionary = sns::test::dictionary_of(
        {"cat", "dog", "sun", "cot", "cog", "dot", "son", "sod", "god", "cod"});
    return dictionary;
}

sns::GoalSources rich() {
    return {rich_words(), shipped_lexicon(), shipped_dice()};
}

sns::GoalBoard rich_board() {
    sns::Board board = sns::test::board_of("C A T/D O G/S U N");
    auto words = sns::viable_words(board, sns::WordSets::standard(rich_words()));
    return {std::move(board),
            sns::Level::starter,
            {{"CAT", cat, sns::Category::animals}, {"DOG", dog, sns::Category::animals}},
            std::move(words)};
}

// Eight bonus words, none a goal.
const std::vector<std::vector<Position>> bonus_paths{
    sun,
    cot,
    {{0, 0}, {1, 1}, {1, 2}},  // COG
    {{1, 0}, {1, 1}, {0, 2}},  // DOT
    {{2, 0}, {1, 1}, {2, 2}},  // SON
    {{2, 0}, {1, 1}, {1, 0}},  // SOD
    {{1, 2}, {1, 1}, {1, 0}},  // GOD
    {{0, 0}, {1, 1}, {1, 0}},  // COD
};

}  // namespace

TEST_CASE("the help comes to a child after three bonus words and not the goal word",
          "[goal][session]") {
    sns::GoalSession session(rich(), rich_board());
    for (std::size_t found = 1; found <= sns::nudge_after_bonus; ++found) {
        CHECK_FALSE(session.nudge_due());
        REQUIRE(session.trace(bonus_paths[found - 1]).find == sns::GoalFind::bonus);
        CHECK(session.stuck() == found);
    }
    CHECK(session.nudge_due());
    CHECK_FALSE(session.rescue_due());
    // Three more, and it is due again; with two goal words left no slot is filled.
    for (std::size_t found = 3; found < 3 + sns::nudge_after_bonus; ++found) {
        REQUIRE(session.trace(bonus_paths[found]).find == sns::GoalFind::bonus);
    }
    CHECK(session.nudge_due());
    CHECK_FALSE(session.rescue_due());
    CHECK_FALSE(session.rescue().has_value());
}

TEST_CASE("finding a goal word starts the count again", "[goal][session]") {
    sns::GoalSession session(rich(), rich_board());
    for (std::size_t i = 0; i < 3; ++i) {
        REQUIRE(session.trace(bonus_paths[i]).find == sns::GoalFind::bonus);
    }
    CHECK(session.nudge_due());
    CHECK(session.trace(dog).find == sns::GoalFind::target);
    CHECK(session.stuck() == 0);
    CHECK_FALSE(session.nudge_due());
}

TEST_CASE(
    "with one goal word left and many bonus words found, the last slot is filled for the child",
    "[goal][session]") {
    sns::GoalSession session(rich(), rich_board());
    REQUIRE(session.trace(dog).find == sns::GoalFind::target);

    for (std::size_t i = 0; i + 1 < sns::rescue_after_bonus; ++i) {
        REQUIRE(session.trace(bonus_paths[i]).find == sns::GoalFind::bonus);
        CHECK_FALSE(session.rescue_due());
        CHECK_FALSE(session.rescue().has_value());
    }
    REQUIRE(session.trace(bonus_paths[sns::rescue_after_bonus - 1]).find == sns::GoalFind::bonus);
    CHECK(session.targets_left() == 1);
    CHECK(session.rescue_due());
    CHECK_FALSE(session.nudge_due());

    const auto rescue = session.rescue();
    REQUIRE(rescue.has_value());
    CHECK(rescue->target == 0U);
    CHECK(rescue->word == "CAT");
    CHECK(rescue->category == sns::Category::animals);

    // The board is cleared, and the word is not the child's find.
    CHECK(session.cleared());
    CHECK(session.found(0));
    CHECK(session.targets_left() == 0);
    CHECK(session.targets_found() == 1);
    CHECK(session.jewels() == 1);
    CHECK(session.stars() == sns::rescue_after_bonus);
    REQUIRE(session.rescued().size() == 1);
    CHECK(session.rescued()[0] == 0U);
    CHECK_FALSE(session.rescue().has_value());
    CHECK(session.trace(cat).find == sns::GoalFind::not_a_word);
}

TEST_CASE("an Open board is never nudged or rescued", "[goal][session]") {
    sns::GoalBoard open = rich_board();
    open.level = sns::Level::open;
    open.targets.clear();
    sns::GoalSession session(rich(), std::move(open));
    for (const auto& path : bonus_paths) {
        if (session.cleared()) {
            break;
        }
        CHECK(session.trace(path).find == sns::GoalFind::bonus);
        CHECK_FALSE(session.nudge_due());
        CHECK_FALSE(session.rescue_due());
    }
    CHECK_FALSE(session.rescue().has_value());
}

TEST_CASE("the help shows the whole word as well as its first two tiles", "[goal][session]") {
    sns::GoalSession session(small(), hand_made());
    const auto help = session.help();
    REQUIRE(help.has_value());
    CHECK(help->tiles.size() == 2);
    CHECK(help->path == cat);
}

TEST_CASE("on a board with no goals every word is a bonus and help gives a start tile",
          "[goal][session]") {
    sns::GoalBoard open = hand_made();
    open.level = sns::Level::open;
    open.targets.clear();
    sns::GoalSession session(small(), std::move(open));

    const auto help = session.help();
    REQUIRE(help.has_value());
    CHECK_FALSE(help->target.has_value());
    CHECK(help->letters == 3);
    CHECK_FALSE(help->tiles.empty());

    for (const auto& path : {cat, dog, sun}) {
        CHECK(session.trace(path).find == sns::GoalFind::bonus);
    }
    CHECK_FALSE(session.cleared());
    CHECK(session.trace(cot).cleared);
    CHECK(session.stars() == 4);
    CHECK(session.jewels() == 0);
}

TEST_CASE("a goal board made a step at a time is the board made in one go", "[goal][maker]") {
    const sns::GoalSources sources{listed_words(), shipped_lexicon(), shipped_dice()};
    for (const sns::Level level : {sns::Level::starter, sns::Level::explorer, sns::Level::open}) {
        for (std::size_t size = 3; size <= 4; ++size) {
            const auto whole = sns::make_goal_board(sources, size, level, 7);
            REQUIRE(whole.has_value());

            sns::GoalBoardMaker maker(sources, size, level, 7);
            std::size_t steps = 1;
            while (!maker.step()) {
                ++steps;
            }
            CHECK(maker.step());  // done stays done
            const auto stepped = maker.take();
            REQUIRE(stepped.has_value());
            CHECK(sns::test::text_of(stepped->board) == sns::test::text_of(whole->board));
            REQUIRE(stepped->targets.size() == whole->targets.size());
            for (std::size_t i = 0; i < whole->targets.size(); ++i) {
                CHECK(stepped->targets[i].word == whole->targets[i].word);
                CHECK(stepped->targets[i].path == whole->targets[i].path);
            }
            // A goal board is many small steps; the open board is one roll.
            if (level != sns::Level::open) {
                CHECK(steps > 8);
            }
        }
    }
}

TEST_CASE("a goal board maker says why there is no board", "[goal][maker]") {
    const sns::GoalSources sources{listed_words(), shipped_lexicon(), shipped_dice()};
    sns::GoalBoardMaker maker(sources, 9, sns::Level::starter, 1);
    const auto board = maker.take();
    REQUIRE_FALSE(board.has_value());
    CHECK(board.error() == sns::GoalError::bad_size);
}

TEST_CASE("dice are laid so that every tile is a face of a die, each die once", "[goal][dice]") {
    const sns::GoalSources sources{listed_words(), shipped_lexicon(), shipped_dice()};
    std::size_t shown = 0;
    for (std::size_t size = 3; size <= 4; ++size) {
        const sns::DiceSet* dice = shipped_dice().find(size);
        REQUIRE(dice != nullptr);
        for (std::uint32_t seed = 1; seed <= 10; ++seed) {
            const auto board = sns::make_goal_board(sources, size, sns::Level::starter, seed);
            REQUIRE(board.has_value());
            const auto placements = sns::place_dice(*dice, board->board, seed);
            if (!placements) {
                continue;
            }
            ++shown;
            REQUIRE(placements->size() == size * size);
            std::set<std::size_t> used;
            for (std::size_t tile = 0; tile < placements->size(); ++tile) {
                const sns::Placement& placement = (*placements)[tile];
                used.insert(placement.die);
                CHECK(dice->die(placement.die)[placement.face] ==
                      board->board.tile({tile / size, tile % size}));
            }
            CHECK(used.size() == size * size);
            CHECK(sns::place_dice(*dice, board->board, seed) == placements);
        }
    }
    CHECK(shown > 0);
}

TEST_CASE("a rolled board can always be shown by the dice that rolled it", "[goal][dice]") {
    for (std::size_t size = 3; size <= 6; ++size) {
        const sns::DiceSet* dice = shipped_dice().find(size);
        REQUIRE(dice != nullptr);
        for (std::uint32_t seed = 1; seed <= 20; ++seed) {
            const auto rolled = sns::roll(*dice, seed);
            REQUIRE(rolled.has_value());
            CHECK(sns::place_dice(*dice, *rolled, seed).has_value());
        }
    }
}

TEST_CASE("dice that cannot show a board are not made to", "[goal][dice]") {
    const auto dice = sns::DiceSet::parse("A B\nA C\nD E\nF G\n");
    REQUIRE(dice.has_value());
    // Both A faces taken once each, and the other two dice used.
    CHECK(sns::place_dice(*dice, sns::test::board_of("A A/D F"), 1).has_value());
    // Only two dice have an A.
    CHECK_FALSE(sns::place_dice(*dice, sns::test::board_of("A A/A F"), 1).has_value());
    // No die has a Z.
    CHECK_FALSE(sns::place_dice(*dice, sns::test::board_of("A C/D Z"), 1).has_value());
    // Not one die a tile.
    CHECK_FALSE(sns::place_dice(*dice, sns::test::board_of("C A T/D O G/S U N"), 1).has_value());
}
