// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstddef>
#include <cstdint>
#include <expected>
#include <filesystem>
#include <optional>
#include <string>
#include <string_view>
#include <vector>

#include "sns/calendar.hpp"
#include "sns/level.hpp"
#include "sns/lexicon.hpp"
#include "sns/store.hpp"

// What goal-word play keeps between runs: the level chosen, the words found as
// goals and as bonus words, the jewels and stars they earned, a tally for each
// of the last days, and the last boards left behind (docs/design/parent-area.md,
// "Goal-word progress").
//
// It is a file of its own, goals.sns, beside the store (sns/store.hpp), whose
// file and format it does not touch. A program from before it never opens it,
// so it can neither read it wrongly nor write over it, and a player coming from
// such a program has no file yet and begins at Starter with nothing collected.
//
// The file follows the store's rules: text, one record to a line, headed with
// its own version and ended with a checksum; written whole and swapped in; a
// damaged file set aside and never deleted; a file of a later version left
// alone and not written. It holds no duration, time of day or identity.
//
// Version 2 adds the earlier boards. A file with none is still written as
// version 1, so it stays readable by a program from before them; a version 1
// file is read as one with none. A program from before version 2 leaves a
// version 2 file alone, as it does any later one.
//
// A word's family (its category) is not kept: it is the lexicon's to say, and
// is looked up when asked (goal_shelves).

namespace sns {

inline constexpr int goal_store_format_version = 2;
inline constexpr std::string_view goal_store_file_name = "goals.sns";

// The bounds. Past the bound the word met longest ago goes, or the oldest day.
inline constexpr std::size_t max_goal_words = 1500;
inline constexpr std::size_t max_goal_days = max_stored_days;
inline constexpr std::size_t max_goal_boards = 12;
inline constexpr std::size_t max_goal_store_bytes = std::size_t{128} * 1024;

// A word found at least once on a goal-word board.
struct GoalWord {
    std::string word;  // lower case, 3 to 20 letters
    Day first_day = 0;
    Day last_day = 0;
    std::uint32_t as_goal = 0;   // times found as a goal word
    std::uint32_t helped = 0;    // of those, with the help shown
    std::uint32_t as_bonus = 0;  // times found as a bonus word

    friend bool operator==(const GoalWord&, const GoalWord&) = default;
};

struct GoalDay {
    Day day = 0;
    std::uint32_t boards_cleared = 0;
    std::uint32_t jewels = 0;
    std::uint32_t stars = 0;
    std::uint32_t helped = 0;  // goal words found with the help shown

    friend bool operator==(const GoalDay&, const GoalDay&) = default;
};

// A board left behind with something found on it, for the earlier-boards
// sheet: its size, its tiles row by row, and what each find was.
struct EarlierBoard {
    std::size_t rows = 0;
    std::size_t columns = 0;
    std::vector<std::string> tiles;  // rows * columns, each 1 to 3 letters
    // One entry for each word found, in the order of the slots and then the bonus
    // words: a family's key ("animals"), "_" for a goal word in none and "bonus".
    std::vector<std::string> found;

    friend bool operator==(const EarlierBoard&, const EarlierBoard&) = default;
};

struct GoalData {
    Level level = Level::starter;
    std::uint64_t jewels = 0;
    std::uint64_t stars = 0;
    std::uint64_t boards_cleared = 0;
    std::vector<GoalDay> days;         // by day
    std::vector<GoalWord> words;       // by word
    std::vector<EarlierBoard> boards;  // the last boards left, the newest first

    friend bool operator==(const GoalData&, const GoalData&) = default;
};

// The text of a file, and a file's text understood. Neither touches the disk.
[[nodiscard]] std::string serialize_goals(const GoalData& data);
[[nodiscard]] std::expected<GoalData, StoreError> parse_goals(std::string_view text);

// A shelf of the collection: the words of one family a child has found as
// goals, in alphabetical order.
struct GoalShelf {
    // nullopt is the shelf of goal words that are in no category.
    std::optional<Category> category;
    std::vector<std::string> words;
};

// One shelf for each category, in the order of `categories`, empty ones
// included, and then the shelf of goal words in none. A word in several
// categories is on the first one's, as its slot showed it.
[[nodiscard]] std::vector<GoalShelf> goal_shelves(const GoalData& data, const Lexicon& lexicon);

// The words found as bonus words, in alphabetical order.
[[nodiscard]] std::vector<std::string> goal_bonus_words(const GoalData& data);

struct GoalOpenResult;

class GoalStore {
    friend struct GoalOpenResult;

public:
    // A store that is never saved.
    [[nodiscard]] static GoalStore in_memory();

    // The store in `file`. Never throws, and never loses the file.
    [[nodiscard]] static GoalOpenResult open(const std::filesystem::path& file);

    [[nodiscard]] const GoalData& data() const noexcept { return data_; }

    // Each of these changes the data and saves.
    void set_level(Level level);
    // A goal word found: a jewel. A word the store cannot hold (not 3 to 20
    // letters) still earns it.
    void record_goal(std::string_view word, bool helped, Day today);
    // A bonus word found: a star.
    void record_bonus(std::string_view word, Day today);
    void record_cleared(Day today);
    // A board left behind: put at the head of the earlier boards, the oldest going
    // past `max_goal_boards`. A board the file cannot hold (see EarlierBoard) is not kept.
    void record_board(EarlierBoard board);

    // The two steps of Reset, as the store's: the boards cleared and the day
    // tallies; then, apart, the words, jewels and stars and the earlier boards.
    // Neither changes the level.
    void reset_boards();
    void reset_collection();

    // Writes the file again, after a save that failed. Whether it is now saved.
    bool retry_save();

    [[nodiscard]] bool persistent() const noexcept { return persistent_; }
    [[nodiscard]] const std::filesystem::path& file() const noexcept { return file_; }
    // Why the last change did not reach the disk, if it did not.
    [[nodiscard]] std::optional<SaveError> last_save_error() const noexcept {
        return last_save_error_;
    }

private:
    GoalStore() = default;

    void persist();
    // The word's record, made if there is none; null for a word the store
    // cannot hold.
    GoalWord* word_for(std::string_view word, Day today);
    GoalDay* day_for(Day day);

    GoalData data_;
    std::filesystem::path file_;
    bool persistent_ = false;
    std::optional<SaveError> last_save_error_;
};

struct GoalOpenResult {
    GoalStore store;
    LoadStatus status = LoadStatus::created;
    // The damaged file's new name when unreadable. Empty otherwise.
    std::filesystem::path kept;
};

}  // namespace sns
