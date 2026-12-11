// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <algorithm>
#include <array>
#include <cstddef>
#include <numeric>
#include <span>
#include <string>
#include <string_view>
#include <vector>

#include "draw.hpp"

// Planting words into a square grid as paths of touching tiles. The phonics
// board (seeding.cpp) and the goal-word board (goal_board.cpp) both make a
// board this way.

namespace sns::detail {

// Search steps one planting may spend on one word before it gives the word up,
// so that a crowded board cannot stall. The count is of steps, not time, so it
// is the same on every machine.
inline constexpr std::size_t plant_step_budget = 20000;

// The tiles of a board, row by row. A tile that holds nothing yet is 0.
struct Grid {
    std::size_t size = 0;
    std::vector<char> cells;

    [[nodiscard]] std::size_t free_count() const {
        return static_cast<std::size_t>(std::ranges::count(cells, '\0'));
    }

    // The tiles that touch `cell`, in a fixed order.
    [[nodiscard]] std::size_t neighbours(std::size_t cell, std::array<std::size_t, 8>& out) const {
        const std::size_t row = cell / size;
        const std::size_t column = cell % size;
        std::size_t count = 0;
        for (std::size_t r = row > 0 ? row - 1 : 0; r <= row + 1 && r < size; ++r) {
            for (std::size_t c = column > 0 ? column - 1 : 0; c <= column + 1 && c < size; ++c) {
                if (r != row || c != column) {
                    out[count++] = r * size + c;
                }
            }
        }
        return count;
    }
};

// Writes a word into a grid as a path of touching tiles. A tile that already
// holds the word's letter there may be shared, and a free tile may be taken
// only while more than `reserve` free tiles remain, so the room the dead
// jewels need is left.
class Planter {
public:
    Planter(Grid& grid, Draw& draw, std::size_t reserve)
        : grid_(grid),
          draw_(draw),
          reserve_(reserve),
          free_(grid.free_count()),
          on_path_(grid.cells.size(), false) {}

    // Leaves the grid as it was and returns false if no path fits. With `apart`
    // the word may not newly touch a letter already planted (it may share one
    // where the letter agrees), so words planted together do not make words
    // between them.
    [[nodiscard]] bool plant(std::string_view word, bool apart = false) {
        word_ = word;
        apart_ = apart;
        steps_ = 0;
        std::vector<std::size_t> starts(grid_.cells.size());
        std::iota(starts.begin(), starts.end(), std::size_t{0});
        draw_.shuffle(std::span(starts));
        for (const std::size_t start : starts) {
            if (usable(start, 0) && walk(start, 0)) {
                return true;
            }
            if (steps_ > plant_step_budget) {
                break;
            }
        }
        return false;
    }

private:
    [[nodiscard]] bool usable(std::size_t cell, std::size_t at) const {
        if (on_path_[cell]) {
            return false;
        }
        const char held = grid_.cells[cell];
        if (held == '\0') {
            if (apart_ && touches_other_word(cell)) {
                return false;
            }
            return free_ > reserve_;
        }
        return held == word_[at];
    }

    // Whether a tile beside `cell` holds a letter that this word's path does not.
    [[nodiscard]] bool touches_other_word(std::size_t cell) const {
        std::array<std::size_t, 8> next{};
        const std::size_t count = grid_.neighbours(cell, next);
        for (std::size_t i = 0; i < count; ++i) {
            if (grid_.cells[next[i]] != '\0' && !on_path_[next[i]]) {
                return true;
            }
        }
        return false;
    }

    // Takes `cell` for letter `at` and carries on from it. On success the
    // letters stay in the grid; on failure everything this call did is undone.
    bool walk(std::size_t cell, std::size_t at) {
        ++steps_;
        const char previous = grid_.cells[cell];
        if (previous == '\0') {
            --free_;
        }
        grid_.cells[cell] = word_[at];
        on_path_[cell] = true;

        bool placed = at + 1 == word_.size();
        if (!placed && steps_ <= plant_step_budget) {
            std::array<std::size_t, 8> next{};
            const std::size_t count = grid_.neighbours(cell, next);
            draw_.shuffle(std::span(next.data(), count));
            for (std::size_t i = 0; i < count && !placed; ++i) {
                if (usable(next[i], at + 1)) {
                    placed = walk(next[i], at + 1);
                }
            }
        }

        on_path_[cell] = false;
        if (!placed) {
            grid_.cells[cell] = previous;
            if (previous == '\0') {
                ++free_;
            }
        }
        return placed;
    }

    Grid& grid_;
    Draw& draw_;
    std::size_t reserve_;
    std::size_t free_;
    std::vector<bool> on_path_;
    std::string word_;
    bool apart_ = false;
    std::size_t steps_ = 0;
};

}  // namespace sns::detail
