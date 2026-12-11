// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QByteArray>
#include <string>
#include <string_view>

// The platform's sound backend: the build has no Qt Multimedia, so a cue goes to the platform's own
// output where it has one (the browser's Web Audio) and is a harmless no-op where it has none. It
// is the same header path and interface as the Qt Multimedia variant, chosen by CMake
// (apps/app/src/feedback/sound_engine.cpp includes it).

namespace sns::app {

class SoundBackend {
public:
    SoundBackend();
    ~SoundBackend();

    SoundBackend(const SoundBackend&) = delete;
    SoundBackend& operator=(const SoundBackend&) = delete;

    [[nodiscard]] bool available() const;
    void play(std::string_view asset, double volume);
    // The music bed: round and round, or just a new volume while it plays.
    void loop(std::string_view asset, double volume);
    void stop_loop();

private:
    // The looping file, read once: a fade asks for it many times a second.
    std::string loop_asset_;
    QByteArray loop_bytes_;
};

}  // namespace sns::app
