// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstddef>
#include <optional>
#include <span>
#include <string>
#include <string_view>

namespace sns::app {

// A voice a device offers, as much of it as the choice needs: its name and its
// language as a BCP 47 tag ("en-GB", "en_US"; either separator).
struct VoiceCandidate {
    std::string name;
    std::string language;
};

// Which voice should say the words. Every word the game says is English, so a
// voice for another language is never chosen: it would read "but" by the rules of
// its own language. Among the English voices, the one for the device's own region
// comes first (a child in Britain hears a British voice, one in Australia an
// Australian one), then a voice whose name marks it as a modern, natural one, and
// last the first the device lists. A voice known to be a novelty or a robot
// (the macOS "Zarvox", eSpeak) is chosen only when nothing else speaks English.
//
// `device_language` is the device's language tag ("en-GB", "de-DE"; may be empty).
// Returns the index into `voices`, or nothing when no voice speaks English, in
// which case the caller leaves the device's default alone.
//
// The browser build makes the same choice in JavaScript
// (libs/platforms/web/speech_output_web.cpp); keep the two in step.
[[nodiscard]] std::optional<std::size_t> choose_english_voice(
    std::span<const VoiceCandidate> voices, std::string_view device_language);

}  // namespace sns::app
