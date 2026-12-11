// SPDX-License-Identifier: GPL-3.0-or-later
//
// A goal-word board made on a thread of its own (goal_board_job.hpp), for a
// platform whose Qt has threads.
#include <QMetaObject>
#include <QObject>
#include <atomic>
#include <memory>
#include <thread>
#include <utility>

#include "goal_board_job.hpp"
#include "sns/profiling.hpp"

namespace sns::app {
namespace {

class ThreadedJob final : public GoalBoardJob {
public:
    ThreadedJob(GoalBoardRequest request, GoalBoardDone done)
        : thread_([this, request = std::move(request), done = std::move(done)] {
              sns::profiling::thread_name("boardmaker");
              sns::GoalBoardMaker maker(request.sources, request.size, request.level, request.seed,
                                        request.recent);
              while (!maker.step()) {
                  if (*cancelled_) {
                      return;
                  }
              }
              auto result = std::make_shared<GoalBoardResult>(maker.take());
              // Queued to the thread that started the job. The flag is read
              // there, so a job destroyed in the meantime delivers nothing.
              QMetaObject::invokeMethod(
                  &receiver_,
                  [cancelled = cancelled_, done, result] {
                      if (!*cancelled) {
                          done(std::move(*result));
                      }
                  },
                  Qt::QueuedConnection);
          }) {}

    // Waits for the thread, which gives up at its next step. The receiver goes
    // after it, with any call still queued to it.
    ~ThreadedJob() override {
        *cancelled_ = true;
        thread_.join();
    }

private:
    // Before the thread, which uses both.
    std::shared_ptr<std::atomic<bool>> cancelled_ = std::make_shared<std::atomic<bool>>(false);
    QObject receiver_;
    std::thread thread_;
};

}  // namespace

std::unique_ptr<GoalBoardJob> start_goal_board_job(GoalBoardRequest request, GoalBoardDone done) {
    return std::make_unique<ThreadedJob>(std::move(request), std::move(done));
}

}  // namespace sns::app
