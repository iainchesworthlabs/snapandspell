// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstddef>
#include <cstdint>
#include <expected>
#include <functional>
#include <memory>

#include "sns/goal_board.hpp"

// Making a goal-word board without holding the interface up. A 6x6 board takes
// a few hundred solves, long enough to be seen as a stall.
//
// Where the platform has threads the board is made on one. The web build has
// one thread (docs/web.md), so there it is made a slice at a time between the
// frames. Which of the two start_goal_board_job is, is CMake's choice
// (apps/app/src/variants/board-maker-*); both make the same board.

namespace sns::app {

struct GoalBoardRequest {
    sns::GoalSources sources;  // must outlive the job
    std::size_t size = 3;
    sns::Level level = sns::Level::starter;
    std::uint32_t seed = 1;
    sns::RecentTargets recent;
};

using GoalBoardResult = std::expected<sns::GoalBoard, sns::GoalError>;

// A board being made. Destroying it gives up the board: `done` is not called
// afterwards.
class GoalBoardJob {
public:
    GoalBoardJob() = default;
    GoalBoardJob(const GoalBoardJob&) = delete;
    GoalBoardJob& operator=(const GoalBoardJob&) = delete;
    virtual ~GoalBoardJob() = default;
};

// `done` is called once, from the event loop of the calling thread and never
// from inside this call.
using GoalBoardDone = std::function<void(GoalBoardResult)>;

// The platform's way.
[[nodiscard]] std::unique_ptr<GoalBoardJob> start_goal_board_job(GoalBoardRequest request,
                                                                 GoalBoardDone done);

// On the calling thread, in slices of about `slice_milliseconds` with the event
// loop in between.
[[nodiscard]] std::unique_ptr<GoalBoardJob> start_sliced_goal_board_job(GoalBoardRequest request,
                                                                        GoalBoardDone done,
                                                                        int slice_milliseconds = 8);

}  // namespace sns::app
