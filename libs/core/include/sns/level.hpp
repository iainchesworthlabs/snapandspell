// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstddef>
#include <optional>
#include <string_view>

#include "sns/lexicon.hpp"

// The level a parent chooses for Solo Play (the author, 2026-12-11;
// docs/design/game.md, "Goal-word boards"). Starter and Explorer boards are made
// around target words from the children's lists; Open is the standard board, a
// roll of dice against the full dictionary, with no targets. The library only
// says what each level means: which one is chosen is the application's to keep.

namespace sns {

enum class Level {
    starter,   // targets of three letters, from any of the lists but the excluded words
    explorer,  // targets of four and five letters, from any of the lists
    open,      // no targets: the standard board
};

// "starter", "explorer", "open": for the command line and a test, not words for
// a child.
[[nodiscard]] std::string_view to_string(Level level) noexcept;
[[nodiscard]] std::optional<Level> level_from_string(std::string_view name) noexcept;

// The board sizes a goal board is made at: those the standard board is played at.
inline constexpr std::size_t smallest_goal_size = 3;
inline constexpr std::size_t largest_goal_size = 6;

// Whether a word of the lexicon may be a target at a level. Never for open.
[[nodiscard]] bool may_be_target(Level level, const LexiconWord& word) noexcept;

// How many targets a board of `size` by `size` aims for: 3, 5, 7 and 8 for sizes
// 3 to 6. Zero for open, and for a size no goal board is made at.
[[nodiscard]] constexpr std::size_t target_count(Level level, std::size_t size) noexcept {
    if (level == Level::open) {
        return 0;
    }
    switch (size) {
        case 3:
            return 3;
        case 4:
            return 5;
        case 5:
            return 7;
        case 6:
            return 8;
        default:
            return 0;
    }
}

}  // namespace sns
