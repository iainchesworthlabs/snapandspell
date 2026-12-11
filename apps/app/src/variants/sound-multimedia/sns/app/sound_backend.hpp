// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <memory>
#include <string_view>

// The Qt Multimedia sound backend. apps/app/src/feedback/sound_engine.cpp includes
// this one header; CMake puts one of the variant directories on its include
// path (apps/app/CMakeLists.txt), exactly as cmake/Tracy.cmake chooses
// sns/profiling.hpp. The two variants have the same interface, so the engine
// compiles unchanged either way and no source asks whether the module is there.
//
// A WAV is played with QSoundEffect: the low-latency path for the one-shot cues
// under assets/sounds, and, because it holds the decoded file in memory, a loop
// of the music bed with no gap at the seam. A device with no audio output, or
// its silent switch on, simply plays nothing.

namespace sns::app {

class SoundBackend {
public:
    SoundBackend();
    ~SoundBackend();

    SoundBackend(const SoundBackend&) = delete;
    SoundBackend& operator=(const SoundBackend&) = delete;

    [[nodiscard]] bool available() const;
    // `asset` is a stem under assets/sounds; `volume` is 0 to 1.
    void play(std::string_view asset, double volume);
    // Plays the asset round and round, without a gap; while it is already
    // playing, only changes its volume. One loop at a time: the music bed.
    void loop(std::string_view asset, double volume);
    void stop_loop();

private:
    class Impl;
    std::unique_ptr<Impl> impl_;
};

}  // namespace sns::app
