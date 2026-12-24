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

// Which voice should say something in `language`, the code of what is said: "en"
// for the words of the board, which are English in every language of the interface, and
// the interface's own ("de", "zh_CN") for what Pip says. A voice for another language is
// never chosen: it would read "but" by the rules of its own. Among the voices of the
// language, the one for its region comes first: the region `language` names, or else the
// device's own (a child in Britain hears a British voice, one in Australia an Australian
// one). Then comes a voice whose name marks it as a modern, natural one, and last the
// first the device lists. A voice known to be a novelty or a robot (the macOS "Zarvox",
// eSpeak) is chosen only when nothing else speaks the language.
//
// `device_language` is the device's language tag ("en-GB", "de-DE"; may be empty).
// Returns the index into `voices`, or nothing when no voice speaks the language.
//
// The browser build makes the same choice in JavaScript
// (libs/platforms/web/speech_output_web.cpp); keep the two in step.
[[nodiscard]] std::optional<std::size_t> choose_voice(std::span<const VoiceCandidate> voices,
                                                      std::string_view language,
                                                      std::string_view device_language);

}  // namespace sns::app
