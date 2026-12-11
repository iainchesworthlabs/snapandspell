// SPDX-License-Identifier: GPL-3.0-or-later
//
// A goal-word board made in slices on the one thread there is
// (goal_board_job.hpp), for a platform whose Qt has no threads.
#include <utility>

#include "goal_board_job.hpp"

namespace sns::app {

std::unique_ptr<GoalBoardJob> start_goal_board_job(GoalBoardRequest request, GoalBoardDone done) {
    return start_sliced_goal_board_job(std::move(request), std::move(done));
}

}  // namespace sns::app
