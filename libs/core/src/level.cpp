// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/level.hpp"

namespace sns {

std::string_view to_string(Level level) noexcept {
    switch (level) {
        case Level::starter:
            return "starter";
        case Level::explorer:
            return "explorer";
        case Level::open:
            return "open";
    }
    return "";
}

std::optional<Level> level_from_string(std::string_view name) noexcept {
    for (const Level level : {Level::starter, Level::explorer, Level::open}) {
        if (name == to_string(level)) {
            return level;
        }
    }
    return std::nullopt;
}

bool may_be_target(Level level, std::size_t size, const LexiconWord& word) noexcept {
    const std::size_t letters = word.word.size();
    const TargetLength length = target_length(level, size);
    if (level == Level::open || letters < length.fewest || letters > length.most) {
        return false;
    }
    // Starter asks only for words a child can picture, from the early-reader tier or a category.
    return level != Level::starter ||
           ((word.core || !word.categories.empty()) && !word.starter_excluded);
}

}  // namespace sns
