// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QString>
#include <memory>

// The Qt TextToSpeech backend. apps/app/src/feedback/speech.cpp includes this one
// header; CMake puts one of the variant directories on its include path
// (apps/app/CMakeLists.txt), as cmake/Tracy.cmake chooses sns/profiling.hpp.
//
// TextToSpeech is output only: the class has no audio input and asks the
// platform to say text. A platform with no engine (the class asks
// QTextToSpeech::availableEngines() first) answers false here and the caller's
// say() is a harmless no-op.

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
    // The name of the voice, or empty where there is none for its language; makes the engine.
    [[nodiscard]] QString voice_name(SpeechVoice voice) const;
    // In place of whatever is being said. Says nothing without a voice, except that an
    // English word is then left to the device's default one.
    void say(const QString& text, double volume, SpeechVoice voice);
    // Whether something is being said at this moment.
    [[nodiscard]] bool speaking() const;
    void stop();

private:
    class Impl;
    std::unique_ptr<Impl> impl_;
};

}  // namespace sns::app
