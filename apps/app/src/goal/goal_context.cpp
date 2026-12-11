// SPDX-License-Identifier: GPL-3.0-or-later
#include "goal_context.hpp"

#include <utility>

namespace sns::app {
namespace {

GoalContext& installed() {
    static GoalContext context;
    return context;
}

}  // namespace

ScopedGoalContext::ScopedGoalContext(GoalContext context) {
    installed() = std::move(context);
}

ScopedGoalContext::~ScopedGoalContext() {
    installed() = {};
}

GoalContext installed_goal_context() {
    return installed();
}

}  // namespace sns::app
