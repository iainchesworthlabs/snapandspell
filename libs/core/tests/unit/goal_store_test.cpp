// SPDX-License-Identifier: GPL-3.0-or-later
//
// The goal-word progress file (sns/goal_store.hpp), beside the store.
#include <algorithm>
#include <catch2/catch_test_macros.hpp>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <string>
#include <string_view>
#include <vector>

#include "sns/goal_store.hpp"
#include "support/test_support.hpp"

namespace {

// A file's body with its last line: the format's checksum, FNV-1a 64 over every
// line before it.
std::string sealed(const std::string& body) {
    std::uint64_t hash = 14695981039346656037ULL;
    for (const char c : body) {
        hash ^= static_cast<unsigned char>(c);
        hash *= 1099511628211ULL;
    }
    std::string hex(16, '0');
    for (std::size_t i = 0; i < 16; ++i) {
        hex[15 - i] = "0123456789abcdef"[hash & 0xF];
        hash >>= 4;
    }
    return body + "end " + hex + "\n";
}

std::string contents(const std::filesystem::path& file) {
    std::ifstream in(file, std::ios::binary);
    return {std::istreambuf_iterator<char>(in), std::istreambuf_iterator<char>()};
}

void put(const std::filesystem::path& file, std::string_view text) {
    std::ofstream out(file, std::ios::binary);
    out << text;
}

// A store as the program wrote it before there were goal words.
const std::string store_from_before = sealed(
    "sns-store 3\n"
    "settings help=start board=standard phase=A focus=- size=4 sound_it_out=full "
    "celebration=full sound=1 vibration=1 shake=1 motion=system colour=system timer=off "
    "timer_minutes=5 text=100 font=- language=-\n"
    "total stars=4 next_board=2\n"
    "word cat 20738 20738 1 1\n"
    "find cat 4 4 - 20738 0 1\n"
    "day 20738 0 4\n"
    "board 1 20738 4 - 0 1 4 40 S,A,T,P/I,N,S,A/T,P,I,N/A,C,A,T -\n");

const std::string goals_golden = sealed(
    "sns-goals 1\n"
    "level explorer\n"
    "total jewels=2 stars=1 boards=1\n"
    "day 20739 1 2 1 1\n"
    "word cat 20739 20739 1 1 0\n"
    "word frog 20739 20739 1 0 0\n"
    "word tin 20739 20739 0 0 1\n");

// Whether the data is a new player's. Compared as text: GCC 16 in an optimised
// build reports a null dereference, wrongly, where it inlines a comparison with
// an empty GoalData{}.
bool holds_nothing(const sns::GoalData& data) {
    return sns::serialize_goals(data) == sns::serialize_goals({});
}

}  // namespace

TEST_CASE("a store from before goal words is read and left as it was", "[goal][store]") {
    const sns::test::TempDirectory directory;
    const std::filesystem::path store_file = directory.path() / "store.sns";
    const std::filesystem::path goals_file = directory.path() / "goals.sns";
    put(store_file, store_from_before);

    sns::OpenResult before = sns::Store::open(store_file);
    REQUIRE(before.status == sns::LoadStatus::loaded);

    sns::GoalOpenResult goals = sns::GoalStore::open(goals_file);
    CHECK(goals.status == sns::LoadStatus::created);
    CHECK(holds_nothing(goals.store.data()));
    CHECK(goals.store.data().level == sns::Level::starter);

    goals.store.set_level(sns::Level::explorer);
    goals.store.record_goal("CAT", false, 20739);

    // The old file is byte for byte what it was, and still read as it was.
    CHECK(contents(store_file) == store_from_before);
    const sns::OpenResult after = sns::Store::open(store_file);
    CHECK(after.status == sns::LoadStatus::loaded);
    CHECK(after.store.data() == before.store.data());

    // A save by the store does not disturb the goals either.
    const std::string kept = contents(goals_file);
    REQUIRE(before.store.save().has_value());
    CHECK(contents(goals_file) == kept);
}

TEST_CASE("goal-word progress is kept and read back", "[goal][store]") {
    const sns::test::TempDirectory directory;
    const std::filesystem::path file = directory.path() / "goals.sns";
    {
        sns::GoalOpenResult opened = sns::GoalStore::open(file);
        opened.store.set_level(sns::Level::explorer);
        opened.store.record_goal("CAT", true, 20739);
        opened.store.record_goal("frog", false, 20739);
        opened.store.record_bonus("TIN", 20739);
        opened.store.record_cleared(20739);
        CHECK_FALSE(opened.store.last_save_error().has_value());
    }
    CHECK(contents(file) == goals_golden);

    const sns::GoalOpenResult again = sns::GoalStore::open(file);
    CHECK(again.status == sns::LoadStatus::loaded);
    const sns::GoalData& data = again.store.data();
    CHECK(data.level == sns::Level::explorer);
    CHECK(data.jewels == 2);
    CHECK(data.stars == 1);
    CHECK(data.boards_cleared == 1);
    REQUIRE(data.words.size() == 3);
    CHECK(data.words[0] == sns::GoalWord{"cat", 20739, 20739, 1, 1, 0});
    CHECK(sns::serialize_goals(data) == goals_golden);
}

TEST_CASE("a damaged goal-word file is set aside, not read and not lost", "[goal][store]") {
    const sns::test::TempDirectory directory;
    const std::filesystem::path file = directory.path() / "goals.sns";
    std::string damaged = goals_golden;
    damaged[damaged.find("jewels=2") + 7] = '9';  // the checksum no longer matches
    put(file, damaged);

    sns::GoalOpenResult opened = sns::GoalStore::open(file);
    CHECK(opened.status == sns::LoadStatus::unreadable);
    CHECK(holds_nothing(opened.store.data()));
    CHECK(contents(opened.kept) == damaged);
    opened.store.record_bonus("tin", 20739);
    CHECK(sns::GoalStore::open(file).status == sns::LoadStatus::loaded);
}

TEST_CASE("a goal-word file of a later version is left alone", "[goal][store]") {
    const sns::test::TempDirectory directory;
    const std::filesystem::path file = directory.path() / "goals.sns";
    const std::string later = sealed("sns-goals 3\nsomething new\n");
    put(file, later);

    sns::GoalOpenResult opened = sns::GoalStore::open(file);
    CHECK(opened.status == sns::LoadStatus::newer_version);
    CHECK_FALSE(opened.store.persistent());
    opened.store.record_goal("cat", false, 20739);
    CHECK(contents(file) == later);
}

TEST_CASE("a goal-word file that is not one is refused", "[goal][store]") {
    for (const std::string& body :
         {std::string{"sns-store 3\n"}, std::string{"sns-goals 1\nlevel master\n"},
          std::string{"sns-goals 1\nword cat 5 4 1 0 0\n"},
          std::string{"sns-goals 1\nword cat 5 5 1 2 0\n"},
          std::string{"sns-goals 1\nword dog 5 5 1 0 0\nword cat 5 5 1 0 0\n"},
          std::string{"sns-goals 1\ntotal jewels=1\n"}, std::string{"sns-goals 1\nmystery 1\n"}}) {
        INFO(body);
        const auto parsed = sns::parse_goals(sealed(body));
        REQUIRE_FALSE(parsed.has_value());
        CHECK(parsed.error() == sns::StoreError::corrupt);
    }
    CHECK_FALSE(sns::parse_goals("").has_value());
    CHECK(sns::parse_goals(std::string(sns::max_goal_store_bytes + 1, 'x')).error() ==
          sns::StoreError::too_large);
}

TEST_CASE("goal-word progress keeps within its bounds", "[goal][store]") {
    sns::GoalStore store = sns::GoalStore::in_memory();
    // Distinct words of four letters, each found on its own day.
    for (std::size_t i = 0; i <= sns::max_goal_words; ++i) {
        std::string word = "aaaa";
        std::size_t rest = i;
        for (std::size_t at = 4; at-- > 0; rest /= 26) {
            word[at] = static_cast<char>('a' + rest % 26);
        }
        store.record_bonus(word, static_cast<sns::Day>(20000 + i));
    }
    CHECK(store.data().words.size() == sns::max_goal_words);
    CHECK(store.data().words.front().word == "aaab");  // the one met longest ago went
    CHECK(store.data().days.size() == sns::max_goal_days);
    CHECK(store.data().stars == sns::max_goal_words + 1);

    const std::string text = sns::serialize_goals(store.data());
    CHECK(text.size() < sns::max_goal_store_bytes);
    CHECK(sns::parse_goals(text) == store.data());

    // A word too long to keep still earns its star.
    store.record_bonus("abcdefghijklmnopqrstuvwxyz", 30000);
    CHECK(store.data().stars == sns::max_goal_words + 2);
    CHECK(store.data().words.size() == sns::max_goal_words);
}

TEST_CASE("the two resets clear the goal boards, and then the collection", "[goal][store]") {
    auto data = sns::parse_goals(goals_golden);
    REQUIRE(data.has_value());
    const sns::test::TempDirectory directory;
    const std::filesystem::path file = directory.path() / "goals.sns";
    put(file, goals_golden);
    sns::GoalOpenResult opened = sns::GoalStore::open(file);

    opened.store.reset_boards();
    CHECK(opened.store.data().boards_cleared == 0);
    CHECK(opened.store.data().days.empty());
    CHECK(opened.store.data().words == data->words);
    CHECK(opened.store.data().jewels == 2);

    opened.store.reset_collection();
    CHECK(opened.store.data().words.empty());
    CHECK(opened.store.data().jewels == 0);
    CHECK(opened.store.data().stars == 0);
    CHECK(opened.store.data().level == sns::Level::explorer);
}

TEST_CASE("the collection's shelves are the goal words by family, and the bonus words",
          "[goal][store]") {
    sns::Lexicon lexicon;
    REQUIRE(lexicon.add(sns::Category::animals, "cat"));
    REQUIRE(lexicon.add(sns::Category::animals, "frog"));
    REQUIRE(lexicon.add_core("and"));
    sns::GoalStore store = sns::GoalStore::in_memory();
    store.record_goal("frog", false, 1);
    store.record_goal("cat", false, 1);
    store.record_goal("and", false, 1);
    store.record_bonus("tin", 1);

    const auto shelves = sns::goal_shelves(store.data(), lexicon);
    REQUIRE(shelves.size() == sns::categories.size() + 1);
    CHECK(shelves.front().category == sns::Category::animals);
    CHECK(shelves.front().words == std::vector<std::string>{"cat", "frog"});
    CHECK_FALSE(shelves.back().category.has_value());
    CHECK(shelves.back().words == std::vector<std::string>{"and"});
    CHECK(sns::goal_bonus_words(store.data()) == std::vector<std::string>{"tin"});
}

// --- the earlier boards (version 2) --------------------------------------------

namespace {

sns::EarlierBoard board_of(std::size_t side, std::string tile, std::vector<std::string> found) {
    sns::EarlierBoard board;
    board.rows = side;
    board.columns = side;
    board.tiles.assign(side * side, std::move(tile));
    board.found = std::move(found);
    return board;
}

const std::string boards_golden = sealed(
    "sns-goals 2\n"
    "level starter\n"
    "total jewels=1 stars=1 boards=1\n"
    "board 3 3 A,B,C,D,E,F,G,H,Qu animals,bonus\n"
    "board 3 3 S,A,T,P,I,N,S,A,T _\n");

}  // namespace

TEST_CASE("the earlier boards are read from a version 2 file and written as they were",
          "[goal][store]") {
    const auto data = sns::parse_goals(boards_golden);
    REQUIRE(data.has_value());
    REQUIRE(data->boards.size() == 2);
    CHECK(data->boards[0].rows == 3);
    CHECK(data->boards[0].tiles.back() == "Qu");
    CHECK(data->boards[0].found == std::vector<std::string>{"animals", "bonus"});
    CHECK(data->boards[1].found == std::vector<std::string>{"_"});
    CHECK(sns::serialize_goals(*data) == boards_golden);
}

TEST_CASE("a file without earlier boards is still written as version 1", "[goal][store]") {
    const auto data = sns::parse_goals(goals_golden);
    REQUIRE(data.has_value());
    CHECK(data->boards.empty());
    CHECK(sns::serialize_goals(*data) == goals_golden);

    // And a version 1 file may not carry what only version 2 holds.
    CHECK(sns::parse_goals(sealed("sns-goals 1\nlevel starter\ntotal jewels=0 stars=0 boards=0\n"
                                  "board 3 3 A,B,C,D,E,F,G,H,I x\n"))
              .error() == sns::StoreError::corrupt);
}

TEST_CASE("an earlier board that is not a board is refused", "[goal][store]") {
    const std::string head = "sns-goals 2\nlevel starter\ntotal jewels=0 stars=0 boards=0\n";
    for (const std::string_view line : {
             "board 3 3 A,B,C x",    // too few tiles
             "board 0 0  x",         // no size
             "board 9 9 A x",        // too large
             "board 1 1 A1 x",       // not letters
             "board 1 1 ABCD x",     // too long a tile
             "board 1 1 A",          // no finds
             "board 1 1 A Animals",  // not a key
             "board 1 1 A ",         // an empty find
             "board 1 1 A x extra",  // a field too many
         }) {
        CHECK(sns::parse_goals(sealed(head + std::string{line} + "\n")).error() ==
              sns::StoreError::corrupt);
    }
}

TEST_CASE("the earlier boards are kept newest first, within a bound, and saved", "[goal][store]") {
    const sns::test::TempDirectory directory;
    const std::filesystem::path file = directory.path() / "goals.sns";
    sns::GoalOpenResult opened = sns::GoalStore::open(file);

    for (std::size_t i = 0; i < sns::max_goal_boards + 3; ++i) {
        opened.store.record_board(
            board_of(3, std::string(1, static_cast<char>('A' + i)), {"bonus"}));
    }
    const auto& boards = opened.store.data().boards;
    REQUIRE(boards.size() == sns::max_goal_boards);
    CHECK(boards.front().tiles.front() ==
          std::string(1, static_cast<char>('A' + sns::max_goal_boards + 2)));
    CHECK(boards.back().tiles.front() == "D");

    // A board the file cannot hold is not kept, and nothing about it is saved.
    opened.store.record_board(board_of(3, "A", {}));
    opened.store.record_board(board_of(3, "A9", {"bonus"}));
    CHECK(opened.store.data().boards.size() == sns::max_goal_boards);

    sns::GoalOpenResult reopened = sns::GoalStore::open(file);
    CHECK(reopened.status == sns::LoadStatus::loaded);
    CHECK(reopened.store.data().boards == boards);
}

TEST_CASE("the boards go with the collection and not with the boards cleared", "[goal][store]") {
    const sns::test::TempDirectory directory;
    const std::filesystem::path file = directory.path() / "goals.sns";
    sns::GoalOpenResult opened = sns::GoalStore::open(file);
    opened.store.record_goal("cat", false, 20739);
    opened.store.record_board(board_of(3, "A", {"animals"}));

    opened.store.reset_boards();
    CHECK(opened.store.data().boards.size() == 1);
    opened.store.reset_collection();
    CHECK(opened.store.data().boards.empty());
    // With nothing to hold it is a version 1 file again.
    CHECK(contents(file).starts_with("sns-goals 1\n"));
}
