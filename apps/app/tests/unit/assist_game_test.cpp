// SPDX-License-Identifier: GPL-3.0-or-later
#include <catch2/catch_test_macros.hpp>
#include <cstddef>
#include <initializer_list>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

#include "assist_game.hpp"
#include "sns/board.hpp"
#include "sns/calendar.hpp"
#include "sns/dictionary.hpp"
#include "sns/game_rules.hpp"
#include "sns/scan/confirmation.hpp"
#include "sns/session_store.hpp"
#include "sns/store.hpp"

// The Family Assistant's port (apps/app/src/scan/assist_game.*): a typed board, as the
// check screen makes one, through BoardDraft::confirm() to AssistGame. It holds
// down what a traced path is on a board that counts a few words (a viable word, a
// real word that is not today's and a string of letters), the start-tile help,
// the tray, and what the board leaves in the store. On the standard board the
// same rules and the same record hold every real word, and the middle state never
// arises (docs/design/game.md: the real-not-today's cue is the phonics board's).
//
// TEST DATA. The words here are made up for these tests and are not content for
// a child.

namespace {

using sns::Position;

constexpr sns::Day today = sns::day_from_civil(2026, 10, 19);

sns::Dictionary dictionary_with(std::initializer_list<std::string_view> words) {
    sns::Dictionary dictionary;
    for (const std::string_view word : words) {
        REQUIRE(dictionary.insert(word));
    }
    return dictionary;
}

// A board typed into an empty check screen: one letter a tile, one char a row.
// This is the check screen's own road to a Board (BoardDraft::empty, set_tile,
// confirm), not a Board made around it.
sns::Board typed_board(std::initializer_list<std::string_view> rows) {
    const std::size_t side = rows.size();
    auto draft = sns::scan::BoardDraft::empty(side, side);
    REQUIRE(draft.has_value());
    std::size_t row_index = 0;
    for (const std::string_view row : rows) {
        REQUIRE(row.size() == side);
        for (std::size_t column = 0; column < side; ++column) {
            REQUIRE(draft->set_tile({row_index, column}, std::string(1, row[column])).has_value());
        }
        ++row_index;
    }
    auto board = draft->confirm();
    REQUIRE(board.has_value());
    return std::move(*board);
}

// The 3x3 the cases play:
//
//   S A T
//   P I N
//   X Y Z
//
// SAT, SIT, PINT, TAP and PIN are traceable on it; SAP is not a word.
sns::Board the_board() {
    return typed_board({"SAT", "PIN", "XYZ"});
}

const std::vector<Position> sat{{0, 0}, {0, 1}, {0, 2}};
const std::vector<Position> sit{{0, 0}, {1, 1}, {0, 2}};
const std::vector<Position> pint{{1, 0}, {1, 1}, {1, 2}, {0, 2}};
const std::vector<Position> tap{{0, 2}, {0, 1}, {1, 0}};
const std::vector<Position> sap{{0, 0}, {0, 1}, {1, 0}};

}  // namespace

TEST_CASE("a typed board is played for the words that count, and one of today's is not named",
          "[app][scan][assist]") {
    // What counts on this board, and the English words that tell a real word from
    // a string of letters. Only SAT, SIT and PINT count here.
    const sns::Dictionary dictionary = dictionary_with({"SAT", "SIT", "PINT", "TAP", "PIN", "NIP"});
    const sns::Dictionary active = dictionary_with({"SAT", "SIT", "PINT"});
    sns::Store store = sns::Store::in_memory();
    sns::app::AssistGame game(the_board(), dictionary, active, store, [] { return today; });

    CHECK(game.board().rows() == 3);
    CHECK(game.board().columns() == 3);
    CHECK(game.viableCount() == 3);  // SAT, SIT, PINT
    CHECK(game.found().empty());
    CHECK(game.stars() == 0);

    // Help: the start tile of the shortest word not yet found, nearest the top
    // left. SAT and SIT are three letters and both start at the top-left tile;
    // SAT sorts first. PINT is longer, so it waits.
    CHECK(game.showStart() == Position{0, 0});
    CHECK(game.litTile() == Position{0, 0});

    SECTION("viable, real-not-today's and not a word") {
        const sns::app::AssistTraceOutcome real = game.submit(tap);
        CHECK(real.kind == sns::app::AssistWordKind::realNotTodays);
        // The design never shows or reads a word that is not today's: the
        // outcome carries none.
        CHECK(real.found.word.empty());
        CHECK(game.found().empty());

        const sns::app::AssistTraceOutcome other = game.submit(sap);
        CHECK(other.kind == sns::app::AssistWordKind::notAWord);
        CHECK(other.found.word.empty());
        CHECK(game.found().empty());

        // A real word that counts: a jewel, its tier and its stars.
        const sns::app::AssistTraceOutcome found = game.submit(sat);
        CHECK(found.kind == sns::app::AssistWordKind::viable);
        CHECK(found.found.word == "sat");
        CHECK(found.found.tier == sns::Tier::spark);
        CHECK(found.found.stars == 1);
        CHECK_FALSE(found.alreadyFound);
        // The start tile was lit for this word when it was found.
        CHECK(found.found.assisted);
        CHECK(game.found().size() == 1);
        CHECK(game.stars() == 1);

        // The same word again: no new jewel.
        const sns::app::AssistTraceOutcome again = game.submit(sat);
        CHECK(again.kind == sns::app::AssistWordKind::viable);
        CHECK(again.alreadyFound);
        CHECK(game.found().size() == 1);
        CHECK(game.stars() == 1);
    }

    SECTION("the lit start stays until its word is found") {
        CHECK(game.submit(sat).found.assisted);

        // The next shortest is SIT. Finding PINT while it is lit leaves the light
        // where it was: that word is not found.
        CHECK(game.showStart() == Position{0, 0});
        const sns::app::AssistTraceOutcome longer = game.submit(pint);
        CHECK(longer.kind == sns::app::AssistWordKind::viable);
        CHECK_FALSE(longer.found.assisted);
        CHECK(game.litTile() == Position{0, 0});

        // SIT at last; then nothing is left, and the same question answers
        // nothing rather than another word.
        const sns::app::AssistTraceOutcome shortest = game.submit(sit);
        CHECK(shortest.found.assisted);
        CHECK_FALSE(game.litTile().has_value());
        CHECK_FALSE(game.showStart().has_value());
        CHECK(game.stars() == 4);  // SAT 1, PINT 2 (a Power word), SIT 1
    }

    SECTION("what a board leaves in the store") {
        CHECK(game.submit(sat).kind == sns::app::AssistWordKind::viable);
        CHECK(game.showStart() == Position{0, 0});  // SIT
        CHECK(game.submit(pint).kind == sns::app::AssistWordKind::viable);
        CHECK(game.submit(sit).kind == sns::app::AssistWordKind::viable);

        CHECK(store.data().boards.empty());
        game.leave();
        // Leaving again keeps one board, not two.
        game.leave();
        CHECK(game.recorded());

        REQUIRE(store.data().boards.size() == 1);
        const sns::StoredBoard& board = store.data().boards.front();
        CHECK(board.size == 3);
        CHECK(board.phase.empty());  // the standard board's form
        CHECK(board.tiles == "S,A,T/P,I,N/X,Y,Z");
        CHECK(board.viable_total == 3);  // SAT, SIT, PINT; the words are not listed
        CHECK(board.viable.empty());
        CHECK(board.found == 3);
        CHECK(board.stars == 4);
        CHECK(board.cleared);  // all three words that counted were found

        const std::vector<sns::FindRecord> finds = sns::finds_on_board(store.data(), board.serial);
        REQUIRE(finds.size() == 3);
        CHECK(finds[0].word == "sat");
        CHECK(finds[0].start_tile_used);
        CHECK(finds[0].board_size == 3);
        CHECK(finds[0].phase.empty());
        CHECK(finds[0].day == today);
        CHECK(finds[1].word == "pint");
        CHECK_FALSE(finds[1].start_tile_used);  // SIT was the word the light was on
        CHECK(finds[2].word == "sit");
        CHECK(finds[2].start_tile_used);
        CHECK(store.data().stars == 4);

        // The panel's history: the board left, newest first, with its finds.
        const std::vector<sns::app::AssistHistoryEntry> history = game.history();
        REQUIRE(history.size() == 1);
        CHECK(history.front().rows == 3);
        CHECK(history.front().columns == 3);
        CHECK(history.front().tiles.size() == 9);
        CHECK(history.front().tiles.front() == "S");
        REQUIRE(history.front().found.size() == 3);
        CHECK(history.front().found.front().word == "sat");
        CHECK(history.front().found.front().stars == 1);
    }
}

TEST_CASE("the standard board counts every real word and the middle state never arises",
          "[app][scan][assist]") {
    const sns::Dictionary dictionary = dictionary_with({"SAT", "SIT", "PINT", "TAP", "PIN", "NIP"});
    sns::Store store = sns::Store::in_memory();
    sns::app::AssistGame game(the_board(), dictionary, store, [] { return today; });

    // Every word of the dictionary that is on the board counts: SAT, SIT, PINT,
    // TAP and PIN (NIP too).
    CHECK(game.viableCount() == 6);

    // A real word is viable here, and a string of letters still is not.
    CHECK(game.submit(tap).kind == sns::app::AssistWordKind::viable);
    CHECK(game.submit(sap).kind == sns::app::AssistWordKind::notAWord);
    CHECK(game.found().size() == 1);
    CHECK(game.found().front().word == "tap");

    game.leave();
    REQUIRE(store.data().boards.size() == 1);
    CHECK(store.data().boards.front().viable_total == 6);
    CHECK(store.data().boards.front().phase.empty());
}

TEST_CASE("a blocked word on a typed board is real and does not count, named by nobody",
          "[app][scan][assist][block]") {
    // The program hands the assist the dictionary and the dictionary without the block list.
    const sns::Dictionary dictionary = dictionary_with({"SAT", "SIT", "PINT", "TAP", "PIN", "NIP"});
    const sns::Dictionary counted = dictionary.without({"tap"});
    sns::Store store = sns::Store::in_memory();
    sns::app::AssistGame game(the_board(), dictionary, counted, store, [] { return today; });

    CHECK(game.viableCount() == 5);
    for (const sns::FoundWord& word : game.viable()) {
        CHECK(word.word != "TAP");
    }
    const sns::app::AssistTraceOutcome blocked = game.submit(tap);
    CHECK(blocked.kind == sns::app::AssistWordKind::realNotTodays);
    CHECK(blocked.found.word.empty());
    CHECK(game.found().empty());
    CHECK(game.stars() == 0);

}
