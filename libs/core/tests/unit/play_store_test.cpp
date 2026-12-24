// SPDX-License-Identifier: GPL-3.0-or-later
//
// The boards in play (sns/play_store.hpp): their file beside the store, and a
// session taken up again from it.
#include <algorithm>
#include <catch2/catch_test_macros.hpp>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <optional>
#include <string>
#include <string_view>
#include <vector>

#include "sns/goal_store.hpp"
#include "sns/play_store.hpp"
#include "support/test_support.hpp"

namespace {

using sns::BoardInPlay;
using sns::Position;

const std::vector<Position> cat{{0, 0}, {0, 1}, {0, 2}};
const std::vector<Position> dog{{1, 0}, {1, 1}, {1, 2}};
const std::vector<Position> sun{{2, 0}, {2, 1}, {2, 2}};

const sns::Dictionary& words() {
    static const sns::Dictionary dictionary =
        sns::test::dictionary_of({"cat", "dog", "sun", "cot"});
    return dictionary;
}

sns::GoalSources sources() {
    static const sns::Lexicon lexicon = [] {
        auto loaded =
            sns::Lexicon::load_directory(std::filesystem::path(SNS_DATA_DIRECTORY) / "lexicon");
        REQUIRE(loaded.has_value());
        return *std::move(loaded);
    }();
    static const sns::DiceSets dice = [] {
        auto loaded =
            sns::DiceSets::load_directory(std::filesystem::path(SNS_DATA_DIRECTORY) / "dice");
        REQUIRE(loaded.has_value());
        return *std::move(loaded);
    }();
    return {words(), lexicon, dice};
}

// The dog is the only goal word of a board that would offer the cat as well: what was planted is
// kept, not chosen again.
BoardInPlay left() {
    return {.level = sns::Level::starter,
            .rows = 3,
            .columns = 3,
            .tiles = {"C", "A", "T", "D", "O", "G", "S", "U", "N"},
            .targets = {"dog", "sun"},
            .found = {"cat", "sun", "cot"},
            .helped = {"dog"}};
}

const std::string file_text =
    "sns-playing 1\n"
    "solo starter 3 3 C,A,T,D,O,G,S,U,N dog,sun cat,sun,cot dog\n"
    "real open 3 3 C,A,T,D,O,G,S,U,N - - -\n"
    "end ";

sns::PlayData both() {
    BoardInPlay real = left();
    real.level = sns::Level::open;
    real.targets.clear();
    real.found.clear();
    real.helped.clear();
    return {.solo = left(), .real = real};
}

std::string contents(const std::filesystem::path& file) {
    std::ifstream in(file, std::ios::binary);
    return {std::istreambuf_iterator<char>(in), std::istreambuf_iterator<char>()};
}

void put(const std::filesystem::path& file, std::string_view text) {
    std::ofstream out(file, std::ios::binary);
    out << text;
}

// `body` with the checksum the format ends with.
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

}  // namespace

TEST_CASE("a board in play is taken up with what was found on it", "[goal][playing]") {
    auto session = sns::resume_board(sources(), left());
    REQUIRE(session.has_value());
    CHECK(session->board().level == sns::Level::starter);
    REQUIRE(session->board().targets.size() == 2);
    CHECK(session->board().targets[0].word == "DOG");
    CHECK(session->board().targets[0].path == dog);
    CHECK(session->board().targets[0].category == sns::Category::animals);
    CHECK_FALSE(session->found(0));
    CHECK(session->found(1));
    CHECK(session->jewels() == 1);
    CHECK(std::ranges::equal(session->bonus_words(), std::vector<std::string>{"CAT", "COT"}));
    // One bonus word since the last goal word, as when it was left.
    CHECK(session->stuck() == 1);
    CHECK_FALSE(session->lit().has_value());
    CHECK(sns::board_in_play(*session) == left());

    CHECK(session->trace(cat).find == sns::GoalFind::already_found);
    CHECK(session->trace(sun).find == sns::GoalFind::already_found);
    const sns::GoalPlay last = session->trace(dog);
    CHECK(last.find == sns::GoalFind::target);
    CHECK(last.helped);  // before the program closed
    CHECK(last.cleared);
}

TEST_CASE("a board that cannot be gone on with is not taken up", "[goal][playing]") {
    BoardInPlay lost_word = left();
    lost_word.targets = {"tac"};  // no longer in the word lists
    CHECK_FALSE(sns::resume_board(sources(), lost_word).has_value());

    BoardInPlay finished = left();
    finished.found = {"dog", "sun"};
    CHECK_FALSE(sns::resume_board(sources(), finished).has_value());

    BoardInPlay no_words = left();
    no_words.tiles = {"Z", "Z", "Z", "Z", "Z", "Z", "Z", "Z", "Z"};
    no_words.targets.clear();
    CHECK_FALSE(sns::resume_board(sources(), no_words).has_value());

    BoardInPlay short_of_tiles = left();
    short_of_tiles.tiles.pop_back();
    CHECK_FALSE(sns::resume_board(sources(), short_of_tiles).has_value());

    // A bonus word that has gone from the lists is only left out.
    BoardInPlay lost_bonus = left();
    lost_bonus.found = {"tac", "sun"};
    const auto session = sns::resume_board(sources(), lost_bonus);
    REQUIRE(session.has_value());
    CHECK(session->jewels() == 1);
    CHECK(session->bonus_words().empty());
}

TEST_CASE("the boards in play are kept and read back", "[goal][playing]") {
    const sns::test::TempDirectory directory;
    const std::filesystem::path file = directory.path() / "playing.sns";
    {
        sns::PlayOpenResult opened = sns::PlayStore::open(file);
        CHECK(opened.status == sns::LoadStatus::created);
        opened.store.keep_solo(both().solo);
        opened.store.keep_real(both().real);
        CHECK_FALSE(opened.store.last_save_error().has_value());
    }
    CHECK(contents(file).starts_with(file_text));

    sns::PlayOpenResult again = sns::PlayStore::open(file);
    CHECK(again.status == sns::LoadStatus::loaded);
    CHECK(again.store.data() == both());
    again.store.keep_solo(std::nullopt);
    CHECK(sns::PlayStore::open(file).store.data().real == both().real);
    CHECK_FALSE(sns::PlayStore::open(file).store.data().solo.has_value());
    again.store.clear();
    CHECK(sns::PlayStore::open(file).store.data() == sns::PlayData{});
}

TEST_CASE("progress from before boards in play is read and left as it was", "[goal][playing]") {
    const sns::test::TempDirectory directory;
    const std::filesystem::path goals_file = directory.path() / "goals.sns";
    // Version 1 and version 2, as the program wrote them.
    for (const std::string& before :
         {sealed("sns-goals 1\nlevel explorer\ntotal jewels=2 stars=1 boards=1\n"
                 "day 20739 1 2 1 1\nword cat 20739 20739 1 1 0\n"),
          sealed("sns-goals 2\nlevel starter\ntotal jewels=2 stars=1 boards=1\n"
                 "word cat 20739 20739 1 1 0\n"
                 "board 3 3 C,A,T,S,E,T,D,O,G animals,bonus\n")}) {
        put(goals_file, before);
        std::filesystem::remove(directory.path() / "playing.sns");

        sns::PlayOpenResult playing = sns::PlayStore::open(directory.path() / "playing.sns");
        CHECK(playing.status == sns::LoadStatus::created);
        CHECK(playing.store.data() == sns::PlayData{});
        playing.store.keep_solo(left());

        CHECK(contents(goals_file) == before);
        sns::GoalOpenResult goals = sns::GoalStore::open(goals_file);
        CHECK(goals.status == sns::LoadStatus::loaded);
        CHECK(goals.store.data().jewels == 2);
        // Written again, it is the same file: its format has not changed.
        REQUIRE(goals.store.retry_save());
        CHECK(contents(goals_file) == before);
    }
}

TEST_CASE("a damaged file of boards in play is set aside, and a later one left alone",
          "[goal][playing]") {
    const sns::test::TempDirectory directory;
    const std::filesystem::path file = directory.path() / "playing.sns";
    const std::string damaged = file_text + "0000000000000000\n";
    put(file, damaged);
    sns::PlayOpenResult opened = sns::PlayStore::open(file);
    CHECK(opened.status == sns::LoadStatus::unreadable);
    CHECK(opened.store.data() == sns::PlayData{});
    CHECK(contents(opened.kept) == damaged);
    CHECK(opened.store.persistent());

    const std::string later = sealed("sns-playing 2\nsomething new\n");
    put(file, later);
    sns::PlayOpenResult newer = sns::PlayStore::open(file);
    CHECK(newer.status == sns::LoadStatus::newer_version);
    newer.store.keep_solo(left());
    CHECK(contents(file) == later);
}

TEST_CASE("a file of boards in play that is not one is refused", "[goal][playing]") {
    CHECK(sns::parse_playing(sealed("sns-playing 1\n")).has_value());
    for (const std::string& body : {
             std::string{"sns-goals 1\n"},
             std::string{"sns-playing 0\n"},
             std::string{"sns-playing 1\nother starter 1 1 A - - -\n"},
             std::string{"sns-playing 1\nsolo starter 1 1 A - -\n"},
             std::string{"sns-playing 1\nsolo master 1 1 A - - -\n"},
             std::string{"sns-playing 1\nsolo starter 1 2 A - - -\n"},
             std::string{"sns-playing 1\nsolo starter 9 9 A - - -\n"},
             std::string{"sns-playing 1\nsolo starter 1 1 ABCD - - -\n"},
             std::string{"sns-playing 1\nsolo starter 1 1 A CAT - -\n"},
             std::string{"sns-playing 1\nsolo starter 1 1 A cat,, - -\n"},
             std::string{"sns-playing 1\nsolo open 1 1 A - - -\nsolo open 1 1 A - - -\n"},
         }) {
        INFO(body);
        const auto parsed = sns::parse_playing(sealed(body));
        REQUIRE_FALSE(parsed.has_value());
        CHECK(parsed.error() == sns::StoreError::corrupt);
    }
    CHECK_FALSE(sns::parse_playing("").has_value());
    CHECK(sns::parse_playing(std::string(sns::max_play_store_bytes + 1, 'x')).error() ==
          sns::StoreError::too_large);
}

TEST_CASE("a board that could not be written is kept for the next try", "[goal][playing]") {
    const sns::test::TempDirectory directory;
    sns::PlayStore store = sns::PlayStore::in_memory();
    CHECK_FALSE(store.retry_save());

    const std::filesystem::path file = directory.path() / "later" / "playing.sns";
    sns::PlayOpenResult opened = sns::PlayStore::open(file);
    put(directory.path() / "later", "");  // a file, where the directory should be
    opened.store.keep_solo(left());
    CHECK(opened.store.last_save_error() == sns::SaveError::cannot_write);
    CHECK(opened.store.data().solo == left());
    std::filesystem::remove(directory.path() / "later");
    CHECK(opened.store.retry_save());
    CHECK_FALSE(opened.store.last_save_error().has_value());
    CHECK(sns::PlayStore::open(file).store.data().solo == left());
}
