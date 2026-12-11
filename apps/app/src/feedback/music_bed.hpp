// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QTimer>
#include <chrono>
#include <functional>

namespace sns::app {

// When the music bed is heard, and how loudly (docs/design/lagoon/sound.md, "The
// music bed"): it fades in over 2 s where a screen wants it, fades out quickly
// when the screen no longer does, goes quiet by 8 dB under a spoken word, and
// fades away after 3 minutes without a touch. It plays nothing itself: it calls
// the output with the volume the loop should have now, 0 meaning stop.
//
// Whether it is wanted is the screen's and whether it is allowed is the parent's
// (Music, under the master Sound switch); both start false, so nothing plays
// until something asks.
class MusicBed : public QObject {
    Q_OBJECT

public:
    static constexpr std::chrono::milliseconds fade_in{2000};
    static constexpr std::chrono::milliseconds fade_out{600};
    static constexpr std::chrono::milliseconds idle_limit{std::chrono::minutes{3}};
    static constexpr std::chrono::milliseconds step{50};
    // 8 dB down: 10 to the power of -8/20.
    static constexpr double ducked = 0.398;

    using Output = std::function<void(double volume)>;

    explicit MusicBed(Output output, QObject* parent = nullptr);

    // The screen showing wants music (Home), or no longer does (a board). Asking
    // again after it fell silent for want of a touch starts it again.
    void setWanted(bool wanted);
    // The parent allows it. Taking that away stops it at once, with no fade.
    void setAllowed(bool allowed);
    // The child, or anyone, touched the screen.
    void touched();
    // Something is being said for about this long.
    void duck(std::chrono::milliseconds length);

    // Whether the loop is running, at whatever volume.
    [[nodiscard]] bool playing() const noexcept { return playing_; }

    // Moves time on. The timer calls this every step; a test calls it by hand.
    void advance(std::chrono::milliseconds elapsed);

private:
    [[nodiscard]] bool should_play() const noexcept;
    void wake();

    Output output_;
    QTimer timer_;
    std::chrono::milliseconds idle_{0};
    std::chrono::milliseconds duck_left_{0};
    double level_ = 0.0;  // the fade, 0 to 1
    bool wanted_ = false;
    bool allowed_ = false;
    bool playing_ = false;
};

}  // namespace sns::app
