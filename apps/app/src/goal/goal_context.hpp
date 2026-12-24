// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstdint>
#include <functional>
#include <optional>

#include "sns/calendar.hpp"
#include "sns/dice_sets.hpp"
#include "sns/dictionary.hpp"
#include "sns/goal_store.hpp"
#include "sns/lexicon.hpp"
#include "sns/play_store.hpp"
#include "sns/store.hpp"

// What a GoalModel made by QML plays with. The program loads these once and
// installs them before the engine loads, as it installs Solo Play's maker
// (solo_game_factory.hpp); a model made with none installed is not `available`.

namespace sns::app {

struct GoalContext {
    // All held by reference by every model, and must outlive them.
    const sns::Dictionary* dictionary = nullptr;
    const sns::Lexicon* lexicon = nullptr;
    const sns::DiceSets* dice = nullptr;
    sns::GoalStore* progress = nullptr;  // the level and what has been found
    sns::Store* store = nullptr;         // the parent's settings: help and board size
    sns::PlayStore* playing = nullptr;   // the boards in play; without it none is kept

    std::function<sns::Day()> today;
    // The seed of the run's boards; a random one when not given.
    std::optional<std::uint32_t> seed;

    [[nodiscard]] bool complete() const noexcept {
        return dictionary != nullptr && lexicon != nullptr && dice != nullptr &&
               progress != nullptr && store != nullptr && static_cast<bool>(today);
    }
};

// Installs a context for as long as it lives.
class ScopedGoalContext {
public:
    explicit ScopedGoalContext(GoalContext context);
    ScopedGoalContext(const ScopedGoalContext&) = delete;
    ScopedGoalContext& operator=(const ScopedGoalContext&) = delete;
    ~ScopedGoalContext();
};

// The context installed, or an incomplete one.
[[nodiscard]] GoalContext installed_goal_context();

}  // namespace sns::app
