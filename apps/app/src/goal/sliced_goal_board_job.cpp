// SPDX-License-Identifier: GPL-3.0-or-later
#include <QElapsedTimer>
#include <QObject>
#include <QTimer>
#include <utility>

#include "goal_board_job.hpp"
#include "sns/profiling.hpp"

namespace sns::app {
namespace {

class SlicedJob final : public GoalBoardJob {
public:
    SlicedJob(const GoalBoardRequest& request, GoalBoardDone done, int slice_milliseconds)
        : maker_(request.sources, request.size, request.level, request.seed, request.recent),
          done_(std::move(done)),
          slice_(slice_milliseconds) {
        // A millisecond between slices, so that a browser gets to draw a frame
        // and take input.
        timer_.setInterval(1);
        QObject::connect(&timer_, &QTimer::timeout, &timer_, [this] { work(); });
        timer_.start();
    }

private:
    void work() {
        const auto zone = sns::profiling::zone<"board.goal_slice">();
        QElapsedTimer spent;
        spent.start();
        do {
            if (maker_.step()) {
                timer_.stop();
                // The last thing this object does: `done` may start another job.
                const GoalBoardDone done = std::move(done_);
                done(maker_.take());
                return;
            }
        } while (spent.elapsed() < slice_);
    }

    sns::GoalBoardMaker maker_;
    GoalBoardDone done_;
    int slice_;
    QTimer timer_;
};

}  // namespace

std::unique_ptr<GoalBoardJob> start_sliced_goal_board_job(GoalBoardRequest request,
                                                          GoalBoardDone done,
                                                          int slice_milliseconds) {
    return std::make_unique<SlicedJob>(request, std::move(done), slice_milliseconds);
}

}  // namespace sns::app
