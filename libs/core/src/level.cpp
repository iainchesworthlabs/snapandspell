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

bool may_be_target(Level level, const LexiconWord& word) noexcept {
    const std::size_t letters = word.word.size();
    switch (level) {
        case Level::starter:
            return letters == 3 && (word.core || !word.categories.empty()) &&
                   !word.starter_excluded;
        case Level::explorer:
            return letters == 4 || letters == 5;
        case Level::open:
            return false;
    }
    return false;
}

}  // namespace sns
