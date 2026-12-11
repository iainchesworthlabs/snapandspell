// SPDX-License-Identifier: GPL-3.0-or-later
#include "music_bed.hpp"

#include <algorithm>
#include <utility>

namespace sns::app {

MusicBed::MusicBed(Output output, QObject* parent) : QObject(parent), output_(std::move(output)) {
    timer_.setInterval(step);
    connect(&timer_, &QTimer::timeout, this, [this] { advance(step); });
}

void MusicBed::setWanted(bool wanted) {
    if (wanted == wanted_) {
        return;
    }
    wanted_ = wanted;
    if (wanted_) {
        idle_ = {};
    }
    wake();
}

void MusicBed::setAllowed(bool allowed) {
    if (allowed == allowed_) {
        return;
    }
    allowed_ = allowed;
    if (allowed_) {
        idle_ = {};
        wake();
        return;
    }
    level_ = 0.0;
    if (playing_) {
        playing_ = false;
        output_(0.0);
    }
    timer_.stop();
}

void MusicBed::touched() {
    idle_ = {};
    wake();
}

void MusicBed::duck(std::chrono::milliseconds length) {
    duck_left_ = std::max(duck_left_, length);
    // At once, not at the next step: the word is starting now.
    if (playing_) {
        output_(level_ * ducked);
    }
}

bool MusicBed::should_play() const noexcept {
    return wanted_ && allowed_ && idle_ < idle_limit;
}

void MusicBed::wake() {
    if ((should_play() || playing_) && !timer_.isActive()) {
        timer_.start();
    }
}

void MusicBed::advance(std::chrono::milliseconds elapsed) {
    idle_ = std::min(idle_ + elapsed, idle_limit);
    duck_left_ = std::max(duck_left_ - elapsed, std::chrono::milliseconds{0});

    const bool on = should_play();
    const auto fade = on ? fade_in : fade_out;
    const double change = static_cast<double>(elapsed.count()) / static_cast<double>(fade.count());
    level_ = std::clamp(level_ + (on ? change : -change), 0.0, 1.0);

    if (level_ > 0.0) {
        playing_ = true;
        output_(duck_left_.count() > 0 ? level_ * ducked : level_);
        return;
    }
    if (playing_) {
        playing_ = false;
        output_(0.0);
    }
    if (!on) {
        timer_.stop();
    }
}

}  // namespace sns::app
