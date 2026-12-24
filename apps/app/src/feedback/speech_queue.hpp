// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QString>
#include <optional>
#include <utility>

namespace sns::app {

// Which of the device's voices says something. The words of the board are English
// whatever language the interface is in; what Pip says is in the interface's.
enum class SpeechVoice {
    word,  // an English voice
    line,  // a voice of the interface's language
};

struct Utterance {
    QString text;
    double volume = 1.0;
    SpeechVoice voice = SpeechVoice::word;
};

// Whose turn it is to speak. A word answers what the child has just done, so it is
// said at once, over anything. A sentence of Pip's waits until the voice is free, so
// that "Cat!" is heard whole before "You found an animal!". Only the latest sentence
// waits: one that is out of date by the time the voice is free is never said.
//
// Pure: it is told whether the voice is speaking and answers what to start now.
class SpeechQueue {
public:
    // What to start now for this request, or nothing when it has to wait.
    [[nodiscard]] std::optional<Utterance> ask(Utterance utterance, bool speaking) {
        if (utterance.voice == SpeechVoice::line && speaking) {
            waiting_ = std::move(utterance);
            return std::nullopt;
        }
        waiting_.reset();
        return utterance;
    }

    // The voice is free: the sentence that waited, if one did.
    [[nodiscard]] std::optional<Utterance> take() { return std::exchange(waiting_, std::nullopt); }

    [[nodiscard]] bool waiting() const noexcept { return waiting_.has_value(); }
    void clear() noexcept { waiting_.reset(); }

private:
    std::optional<Utterance> waiting_;
};

}  // namespace sns::app
