// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstddef>
#include <expected>
#include <filesystem>
#include <optional>
#include <string>
#include <string_view>
#include <vector>

#include "sns/goal_session.hpp"
#include "sns/level.hpp"
#include "sns/store.hpp"

// The goal-word boards in play, kept so that closing the program does not lose
// them (docs/design/parent-area.md, "The board in play"): one from Solo Play and
// one a grown-up set up from a real box.
//
// They are in a file of their own, playing.sns, beside the store and the goal-word
// progress (sns/goal_store.hpp), whose formats it does not touch: a program from
// before it never opens it, and one that finds no such file has no board to go
// on with.
//
// The file follows the store's rules: text, one record to a line, headed with
// its own version and ended with a checksum; written whole and swapped in; a
// damaged file set aside and never deleted; a file of a later version left
// alone and not written. It holds no day, duration or identity.
//
// What a find earned is in the goal-word progress already. This file says only how
// the board stands.

namespace sns {

inline constexpr int play_store_format_version = 1;
inline constexpr std::string_view play_store_file_name = "playing.sns";
inline constexpr std::size_t max_play_store_bytes = std::size_t{128} * 1024;

// A goal-word board that is not finished.
struct BoardInPlay {
    Level level = Level::starter;
    std::size_t rows = 0;
    std::size_t columns = 0;
    std::vector<std::string> tiles;  // rows * columns, each 1 to 3 letters
    // Lower case, 3 to 20 letters each.
    std::vector<std::string> targets;  // in the order of the slots
    std::vector<std::string> found;    // goal and bonus words, in the order found
    std::vector<std::string> helped;   // the words the help was shown for

    friend bool operator==(const BoardInPlay&, const BoardInPlay&) = default;
};

// How a session stands.
[[nodiscard]] BoardInPlay board_in_play(const GoalSession& session);

// The session it was, with no help showing. Nullopt when it cannot be gone on
// with: the tiles are not a board, a goal word is not on it (the word lists have
// changed since), or no word is left to find. The sources must outlive the session.
[[nodiscard]] std::optional<GoalSession> resume_board(const GoalSources& sources,
                                                      const BoardInPlay& board);

struct PlayData {
    std::optional<BoardInPlay> solo;  // made by the program
    std::optional<BoardInPlay> real;  // a real box, set up by a grown-up

    friend bool operator==(const PlayData&, const PlayData&) = default;
};

// The text of a file, and a file's text understood. Neither touches the disk.
[[nodiscard]] std::string serialize_playing(const PlayData& data);
[[nodiscard]] std::expected<PlayData, StoreError> parse_playing(std::string_view text);

struct PlayOpenResult;

class PlayStore {
    friend struct PlayOpenResult;

public:
    // A store that is never saved.
    [[nodiscard]] static PlayStore in_memory();

    // The store in `file`. Never throws, and never loses the file.
    [[nodiscard]] static PlayOpenResult open(const std::filesystem::path& file);

    [[nodiscard]] const PlayData& data() const noexcept { return data_; }

    // Each of these replaces a board, or takes it away with nullopt, and saves when
    // that is a change. A board the file cannot hold is not kept.
    void keep_solo(std::optional<BoardInPlay> board);
    void keep_real(std::optional<BoardInPlay> board);
    void clear();

    [[nodiscard]] bool persistent() const noexcept { return persistent_; }
    [[nodiscard]] const std::filesystem::path& file() const noexcept { return file_; }
    // Writes the file again, after a save that failed. Whether it is now saved.
    bool retry_save();
    // Why the last change did not reach the disk, if it did not.
    [[nodiscard]] std::optional<SaveError> last_save_error() const noexcept {
        return last_save_error_;
    }

private:
    PlayStore() = default;

    void replace(PlayData data);
    void persist();

    PlayData data_;
    std::filesystem::path file_;
    bool persistent_ = false;
    std::optional<SaveError> last_save_error_;
};

struct PlayOpenResult {
    PlayStore store;
    LoadStatus status = LoadStatus::created;
    // The damaged file's new name when unreadable. Empty otherwise.
    std::filesystem::path kept;
};

}  // namespace sns
