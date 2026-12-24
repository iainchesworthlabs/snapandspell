// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QString>
#include <string>

// The platform's speech backend: no Qt TextToSpeech in the build, so a word goes to the platform's
// own voice where it has one (the browser's speech synthesis) and every request is harmless where
// it has none. It has the same header path and interface as the Qt TextToSpeech variant, chosen by
// CMake (apps/app/src/feedback/speech.cpp includes it).

#include "speech_queue.hpp"

namespace sns::app {

class SpeechBackend {
public:
    SpeechBackend();
    ~SpeechBackend();

    SpeechBackend(const SpeechBackend&) = delete;
    SpeechBackend& operator=(const SpeechBackend&) = delete;

    [[nodiscard]] bool available() const;
    // The language of SpeechVoice::line, one of the interface's codes ("en" at first).
    void set_language(const QString& language);
    // The name of the voice, or empty where there is none for its language.
    [[nodiscard]] QString voice_name(SpeechVoice voice) const;
    // In place of whatever is being said. Says nothing without a voice.
    void say(const QString& text, double volume, SpeechVoice voice);
    // Whether something is being said at this moment.
    [[nodiscard]] bool speaking() const;
    void stop();

private:
    [[nodiscard]] std::string language(SpeechVoice voice) const;

    std::string language_ = "en";
};

}  // namespace sns::app
