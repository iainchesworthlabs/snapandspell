// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/goal_store.hpp"

#include <algorithm>
#include <limits>
#include <utility>

#include "store_files.hpp"
#include "store_text.hpp"

namespace sns {
namespace {

constexpr std::string_view header_tag = "sns-goals";

using detail::comma_parts;
using detail::joined;
using detail::kept_tile;
using detail::kept_word;
using detail::to_integer;

// The number after `key` ("jewels=12").
[[nodiscard]] std::optional<std::uint64_t> keyed(std::string_view text, std::string_view key) {
    if (!text.starts_with(key)) {
        return std::nullopt;
    }
    return to_integer<std::uint64_t>(text.substr(key.size()));
}

[[nodiscard]] bool read_day(const std::vector<std::string_view>& f, GoalData& data) {
    if (f.size() != 6) {
        return false;
    }
    const auto day = to_integer<Day>(f[1]);
    const auto cleared = to_integer<std::uint32_t>(f[2]);
    const auto jewels = to_integer<std::uint32_t>(f[3]);
    const auto stars = to_integer<std::uint32_t>(f[4]);
    const auto helped = to_integer<std::uint32_t>(f[5]);
    if (!day || !cleared || !jewels || !stars || !helped ||
        (!data.days.empty() && data.days.back().day >= *day)) {
        return false;
    }
    data.days.push_back({*day, *cleared, *jewels, *stars, *helped});
    return true;
}

[[nodiscard]] bool read_word(const std::vector<std::string_view>& f, GoalData& data) {
    if (f.size() != 7) {
        return false;
    }
    const auto word = kept_word(f[1]);
    const auto first = to_integer<Day>(f[2]);
    const auto last = to_integer<Day>(f[3]);
    const auto as_goal = to_integer<std::uint32_t>(f[4]);
    const auto helped = to_integer<std::uint32_t>(f[5]);
    const auto as_bonus = to_integer<std::uint32_t>(f[6]);
    if (!word || *word != f[1] || !first || !last || !as_goal || !helped || !as_bonus ||
        *last < *first || *helped > *as_goal ||
        (!data.words.empty() && data.words.back().word >= *word)) {
        return false;
    }
    data.words.push_back({*word, *first, *last, *as_goal, *helped, *as_bonus});
    return true;
}

// A find of an earlier board, as the file keeps it.
[[nodiscard]] bool kept_find(std::string_view find) {
    return !find.empty() && find.size() <= 16 &&
           std::ranges::all_of(find, [](char c) { return (c >= 'a' && c <= 'z') || c == '_'; });
}

constexpr std::size_t max_board_side = 8;
constexpr std::size_t max_board_finds = 200;

[[nodiscard]] bool holdable(const EarlierBoard& board) {
    return board.rows >= 1 && board.rows <= max_board_side && board.columns >= 1 &&
           board.columns <= max_board_side && board.tiles.size() == board.rows * board.columns &&
           std::ranges::all_of(board.tiles, kept_tile) && !board.found.empty() &&
           board.found.size() <= max_board_finds && std::ranges::all_of(board.found, kept_find);
}

[[nodiscard]] bool read_board(const std::vector<std::string_view>& f, GoalData& data) {
    if (f.size() != 5) {
        return false;
    }
    const auto rows = to_integer<std::size_t>(f[1]);
    const auto columns = to_integer<std::size_t>(f[2]);
    if (!rows || !columns) {
        return false;
    }
    EarlierBoard board{*rows, *columns, comma_parts(f[3]), comma_parts(f[4])};
    if (!holdable(board) || data.boards.size() >= max_goal_boards) {
        return false;
    }
    data.boards.push_back(std::move(board));
    return true;
}

}  // namespace

std::string serialize_goals(const GoalData& data) {
    std::string out;
    out.reserve(1024);
    out += header_tag;
    // Version 2 only when there is something only it can hold.
    out += ' ' + std::to_string(data.boards.empty() ? 1 : goal_store_format_version) + '\n';
    out += "level ";
    out += to_string(data.level);
    out += '\n';
    out += "total jewels=" + std::to_string(data.jewels) + " stars=" + std::to_string(data.stars) +
           " boards=" + std::to_string(data.boards_cleared) + '\n';
    for (const GoalDay& day : data.days) {
        out += "day " + std::to_string(day.day) + ' ' + std::to_string(day.boards_cleared) + ' ' +
               std::to_string(day.jewels) + ' ' + std::to_string(day.stars) + ' ' +
               std::to_string(day.helped) + '\n';
    }
    for (const GoalWord& word : data.words) {
        out += "word " + word.word + ' ' + std::to_string(word.first_day) + ' ' +
               std::to_string(word.last_day) + ' ' + std::to_string(word.as_goal) + ' ' +
               std::to_string(word.helped) + ' ' + std::to_string(word.as_bonus) + '\n';
    }
    for (const EarlierBoard& board : data.boards) {
        out += "board " + std::to_string(board.rows) + ' ' + std::to_string(board.columns) + ' ' +
               joined(board.tiles) + ' ' + joined(board.found) + '\n';
    }
    detail::seal(out);
    return out;
}

std::expected<GoalData, StoreError> parse_goals(std::string_view text) {
    if (text.size() > max_goal_store_bytes) {
        return std::unexpected(StoreError::too_large);
    }
    const auto sealed = detail::unseal(text, header_tag, goal_store_format_version);
    if (!sealed) {
        return std::unexpected(sealed.error());
    }

    GoalData data;
    bool saw_level = false;
    bool saw_total = false;
    for (const auto& f : sealed->lines) {
        bool good = false;
        if (f[0] == "level" && f.size() == 2 && !saw_level) {
            const auto level = level_from_string(f[1]);
            good = level.has_value();
            data.level = level.value_or(data.level);
            saw_level = true;
        } else if (f[0] == "total" && f.size() == 4 && !saw_total) {
            const auto jewels = keyed(f[1], "jewels=");
            const auto stars = keyed(f[2], "stars=");
            const auto boards = keyed(f[3], "boards=");
            good = jewels && stars && boards;
            if (good) {
                data.jewels = *jewels;
                data.stars = *stars;
                data.boards_cleared = *boards;
            }
            saw_total = true;
        } else if (f[0] == "day") {
            good = read_day(f, data);
        } else if (f[0] == "word") {
            good = read_word(f, data);
        } else if (f[0] == "board" && sealed->version >= 2) {
            good = read_board(f, data);
        }
        if (!good) {
            return std::unexpected(StoreError::corrupt);
        }
    }
    if (data.days.size() > max_goal_days || data.words.size() > max_goal_words) {
        return std::unexpected(StoreError::corrupt);
    }
    return data;
}

std::vector<GoalShelf> goal_shelves(const GoalData& data, const Lexicon& lexicon) {
    std::vector<GoalShelf> shelves;
    shelves.reserve(categories.size() + 1);
    for (const Category category : categories) {
        shelves.push_back({category, {}});
    }
    shelves.push_back({std::nullopt, {}});
    for (const GoalWord& word : data.words) {
        if (word.as_goal == 0) {
            continue;
        }
        const auto family = category_of(word.word, lexicon);
        const auto shelf = std::ranges::find(shelves, family, &GoalShelf::category);
        shelf->words.push_back(word.word);
    }
    return shelves;
}

std::vector<std::string> goal_bonus_words(const GoalData& data) {
    std::vector<std::string> words;
    for (const GoalWord& word : data.words) {
        if (word.as_bonus != 0) {
            words.push_back(word.word);
        }
    }
    return words;
}

GoalStore GoalStore::in_memory() {
    return GoalStore{};
}

GoalOpenResult GoalStore::open(const std::filesystem::path& file) {
    auto opened = detail::open_whole<GoalData>(file, max_goal_store_bytes, parse_goals);
    GoalOpenResult result;
    result.store.file_ = file;
    result.store.data_ = std::move(opened.data);
    result.store.persistent_ = opened.persistent;
    result.status = opened.status;
    result.kept = std::move(opened.kept);
    return result;
}

void GoalStore::persist() {
    if (!persistent_) {
        return;
    }
    const auto saved = detail::write_whole(file_, serialize_goals(data_));
    last_save_error_ = saved ? std::nullopt : std::optional<SaveError>{saved.error()};
}

bool GoalStore::retry_save() {
    persist();
    return persistent_ && !last_save_error_.has_value();
}

void GoalStore::set_level(Level level) {
    if (level != data_.level) {
        data_.level = level;
        persist();
    }
}

GoalWord* GoalStore::word_for(std::string_view word, Day today) {
    const auto kept = kept_word(word);
    if (!kept) {
        return nullptr;
    }
    auto at = std::ranges::lower_bound(data_.words, *kept, {}, &GoalWord::word);
    if (at != data_.words.end() && at->word == *kept) {
        at->first_day = std::min(at->first_day, today);
        at->last_day = std::max(at->last_day, today);
        return &*at;
    }
    if (data_.words.size() >= max_goal_words) {
        data_.words.erase(std::ranges::min_element(data_.words, {}, &GoalWord::last_day));
        at = std::ranges::lower_bound(data_.words, *kept, {}, &GoalWord::word);
    }
    at = data_.words.insert(at, GoalWord{.word = *kept, .first_day = today, .last_day = today});
    return &*at;
}

GoalDay* GoalStore::day_for(Day day) {
    auto at = std::ranges::lower_bound(data_.days, day, {}, &GoalDay::day);
    if (at != data_.days.end() && at->day == day) {
        return &*at;
    }
    if (data_.days.size() >= max_goal_days) {
        if (at == data_.days.begin()) {
            return nullptr;  // older than every day held, and no room
        }
        data_.days.erase(data_.days.begin());
        at = std::ranges::lower_bound(data_.days, day, {}, &GoalDay::day);
    }
    at = data_.days.insert(at, GoalDay{.day = day});
    return &*at;
}

void GoalStore::record_goal(std::string_view word, bool helped, Day today) {
    ++data_.jewels;
    if (GoalWord* record = word_for(word, today)) {
        ++record->as_goal;
        record->helped += helped ? 1U : 0U;
    }
    if (GoalDay* day = day_for(today)) {
        ++day->jewels;
        day->helped += helped ? 1U : 0U;
    }
    persist();
}

void GoalStore::record_bonus(std::string_view word, Day today) {
    ++data_.stars;
    if (GoalWord* record = word_for(word, today)) {
        ++record->as_bonus;
    }
    if (GoalDay* day = day_for(today)) {
        ++day->stars;
    }
    persist();
}

void GoalStore::record_cleared(Day today) {
    ++data_.boards_cleared;
    if (GoalDay* day = day_for(today)) {
        ++day->boards_cleared;
    }
    persist();
}

void GoalStore::reset_boards() {
    data_.boards_cleared = 0;
    data_.days.clear();
    persist();
}

void GoalStore::record_board(EarlierBoard board) {
    if (!holdable(board)) {
        return;
    }
    data_.boards.insert(data_.boards.begin(), std::move(board));
    if (data_.boards.size() > max_goal_boards) {
        data_.boards.resize(max_goal_boards);
    }
    persist();
}

void GoalStore::reset_collection() {
    data_.boards.clear();
    data_.words.clear();
    data_.jewels = 0;
    data_.stars = 0;
    persist();
}

}  // namespace sns
