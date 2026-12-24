// SPDX-License-Identifier: GPL-3.0-or-later
#include "shake_taps.hpp"

#include <utility>

namespace sns::app {

ShakeTaps::ShakeTaps(std::function<void()> tap, QObject* parent)
    : QObject(parent), tap_(std::move(tap)) {
    // Precise: a coarse timer may fire early, which would be more than 8 a second.
    timer_.setTimerType(Qt::PreciseTimer);
    timer_.setInterval(gap);
    connect(&timer_, &QTimer::timeout, this, &ShakeTaps::step);
}

bool ShakeTaps::start() {
    left_ = taps_in_a_shake;
    if (resting_) {
        return false;
    }
    --left_;
    resting_ = true;
    timer_.start();
    return true;
}

void ShakeTaps::step() {
    if (left_ == 0) {
        resting_ = false;
        timer_.stop();
        return;
    }
    --left_;
    tap_();
}

}  // namespace sns::app
