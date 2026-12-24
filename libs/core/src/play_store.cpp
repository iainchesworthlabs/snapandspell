// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/play_store.hpp"

#include <algorithm>
#include <span>
#include <utility>

#include "ascii.hpp"
#include "store_files.hpp"
#include "store_text.hpp"

namespace sns {
namespace {

constexpr std::string_view header_tag = "sns-playing";
constexpr std::string_view solo_tag = "solo";
constexpr std::string_view real_tag = "real";
// A list with nothing in it, which a line cannot leave out.
constexpr std::string_view no_words = "-";
constexpr std::size_t max_side = 8;

[[nodiscard]] std::vector<std::string> kept_words(std::span<const std::string> words) {
    std::vector<std::string> kept;
    kept.reserve(words.size());
    for (const std::string& word : words) {
        // A longer word than a file holds is left out, and can be found again.
        if (auto lower = detail::kept_word(word)) {
            kept.push_back(*std::move(lower));
        }
    }
    return kept;
}

[[nodiscard]] bool are_kept_words(const std::vector<std::string>& words) {
    return std::ranges::all_of(
        words, [](const std::string& word) { return detail::kept_word(word) == word; });
}

[[nodiscard]] bool holdable(const BoardInPlay& board) {
    return board.rows >= 1 && board.rows <= max_side && board.columns >= 1 &&
           board.columns <= max_side && board.tiles.size() == board.rows * board.columns &&
           std::ranges::all_of(board.tiles, detail::kept_tile) && are_kept_words(board.targets) &&
           are_kept_words(board.found) && are_kept_words(board.helped);
}

[[nodiscard]] std::string list_text(const std::vector<std::string>& words) {
    return words.empty() ? std::string{no_words} : detail::joined(words);
}

[[nodiscard]] std::vector<std::string> list_of(std::string_view text) {
    return text == no_words ? std::vector<std::string>{} : detail::comma_parts(text);
}

void write_board(std::string& out, std::string_view tag, const std::optional<BoardInPlay>& board) {
    if (!board) {
        return;
    }
    out += tag;
    out += ' ';
    out += to_string(board->level);
    out += ' ' + std::to_string(board->rows) + ' ' + std::to_string(board->columns) + ' ' +
           detail::joined(board->tiles) + ' ' + list_text(board->targets) + ' ' +
           list_text(board->found) + ' ' + list_text(board->helped) + '\n';
}

[[nodiscard]] std::optional<BoardInPlay> read_board(const std::vector<std::string_view>& f) {
    if (f.size() != 8) {
        return std::nullopt;
    }
    const auto level = level_from_string(f[1]);
    const auto rows = detail::to_integer<std::size_t>(f[2]);
    const auto columns = detail::to_integer<std::size_t>(f[3]);
    if (!level || !rows || !columns) {
        return std::nullopt;
    }
    BoardInPlay board{.level = *level,
                      .rows = *rows,
                      .columns = *columns,
                      .tiles = detail::comma_parts(f[4]),
                      .targets = list_of(f[5]),
                      .found = list_of(f[6]),
                      .helped = list_of(f[7])};
    return holdable(board) ? std::optional{std::move(board)} : std::nullopt;
}

}  // namespace

BoardInPlay board_in_play(const GoalSession& session) {
    const GoalBoard& board = session.board();
    BoardInPlay kept{.level = board.level,
                     .rows = board.board.rows(),
                     .columns = board.board.columns(),
                     .tiles = {},
                     .targets = {},
                     .found = kept_words(session.found_words()),
                     .helped = kept_words(session.helped_words())};
    for (std::size_t row = 0; row < kept.rows; ++row) {
        for (std::size_t column = 0; column < kept.columns; ++column) {
            kept.tiles.emplace_back(board.board.tile({row, column}));
        }
    }
    for (const GoalTarget& target : board.targets) {
        kept.targets.push_back(ascii::lower(target.word));
    }
    return kept;
}

std::optional<GoalSession> resume_board(const GoalSources& sources, const BoardInPlay& kept) {
    if (!holdable(kept)) {
        return std::nullopt;
    }
    std::string text;
    for (std::size_t i = 0; i < kept.tiles.size(); ++i) {
        if (i > 0) {
            text += i % kept.columns == 0 ? '/' : ' ';
        }
        text += kept.tiles[i];
    }
    auto tiles = Board::parse(text);
    if (!tiles) {
        return std::nullopt;
    }

    // The words are the board's own to say. Which of them are the goal words is
    // not: a made board was planted with its own, so they are the ones kept.
    GoalBoard board = goal_board_on(sources, *std::move(tiles), Level::open);
    board.level = kept.level;
    for (const std::string& target : kept.targets) {
        const auto word = std::ranges::find(board.words, ascii::upper(target), &FoundWord::word);
        if (word == board.words.end()) {
            return std::nullopt;
        }
        board.targets.push_back({word->word, word->path, category_of(target, sources.lexicon)});
    }

    GoalSession session(sources, std::move(board));
    session.resume(kept.found, kept.helped);
    const bool playable = !session.cleared() && !session.board().words.empty();
    return playable ? std::optional{std::move(session)} : std::nullopt;
}

std::string serialize_playing(const PlayData& data) {
    std::string out{header_tag};
    out += ' ' + std::to_string(play_store_format_version) + '\n';
    write_board(out, solo_tag, data.solo);
    write_board(out, real_tag, data.real);
    detail::seal(out);
    return out;
}

std::expected<PlayData, StoreError> parse_playing(std::string_view text) {
    if (text.size() > max_play_store_bytes) {
        return std::unexpected(StoreError::too_large);
    }
    const auto sealed = detail::unseal(text, header_tag, play_store_format_version);
    if (!sealed) {
        return std::unexpected(sealed.error());
    }
    PlayData data;
    for (const auto& f : sealed->lines) {
        std::optional<BoardInPlay>* place = f[0] == solo_tag   ? &data.solo
                                            : f[0] == real_tag ? &data.real
                                                               : nullptr;
        if (place == nullptr || place->has_value()) {
            return std::unexpected(StoreError::corrupt);
        }
        *place = read_board(f);
        if (!*place) {
            return std::unexpected(StoreError::corrupt);
        }
    }
    return data;
}

PlayStore PlayStore::in_memory() {
    return PlayStore{};
}

PlayOpenResult PlayStore::open(const std::filesystem::path& file) {
    auto opened = detail::open_whole<PlayData>(file, max_play_store_bytes, parse_playing);
    PlayOpenResult result;
    result.store.file_ = file;
    result.store.data_ = std::move(opened.data);
    result.store.persistent_ = opened.persistent;
    result.status = opened.status;
    result.kept = std::move(opened.kept);
    return result;
}

void PlayStore::replace(PlayData data) {
    for (std::optional<BoardInPlay>* board : {&data.solo, &data.real}) {
        if (*board && !holdable(**board)) {
            board->reset();
        }
    }
    if (data == data_) {
        return;
    }
    data_ = std::move(data);
    persist();
}

void PlayStore::keep_solo(std::optional<BoardInPlay> board) {
    replace({.solo = std::move(board), .real = data_.real});
}

void PlayStore::keep_real(std::optional<BoardInPlay> board) {
    replace({.solo = data_.solo, .real = std::move(board)});
}

void PlayStore::clear() {
    replace({});
}

void PlayStore::persist() {
    if (!persistent_) {
        return;
    }
    const auto saved = detail::write_whole(file_, serialize_playing(data_));
    last_save_error_ = saved ? std::nullopt : std::optional<SaveError>{saved.error()};
}

bool PlayStore::retry_save() {
    persist();
    return persistent_ && !last_save_error_.has_value();
}

}  // namespace sns
