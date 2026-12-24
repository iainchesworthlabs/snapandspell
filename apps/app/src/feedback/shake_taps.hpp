// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QTimer>
#include <chrono>
#include <functional>

namespace sns::app {

// The light taps of the hand while the box is shaken (docs/design/lagoon/motion.md,
// "Shake"): one at once, then one every `gap` for as long as the box rocks. The gap
// is the limit of 8 a second, and it holds between shakes too: a second shake that
// starts within it waits for its first tap.
//
// It asks the platform for nothing itself. The first tap is the caller's, when
// start() says it is due; `tap` is called for each one after that.
class ShakeTaps : public QObject {
    Q_OBJECT

public:
    static constexpr std::chrono::milliseconds gap{125};
    // At 0 to 625 ms of the 700 ms the box rocks (LagoonTheme.shake.duration).
    static constexpr int taps_in_a_shake = 6;

    explicit ShakeTaps(std::function<void()> tap, QObject* parent = nullptr);

    // A shake begins. True when its first tap is due now, and false when the last
    // tap was less than `gap` ago: the first then comes through `tap`.
    [[nodiscard]] bool start();
    // The shake is over: no more taps.
    void stop() noexcept { left_ = 0; }

    // One gap has passed. The timer calls this; a test calls it by hand.
    void step();

private:
    std::function<void()> tap_;
    QTimer timer_;
    int left_ = 0;
    // A tap was given less than `gap` ago.
    bool resting_ = false;
};

}  // namespace sns::app
