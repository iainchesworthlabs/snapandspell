// SPDX-License-Identifier: GPL-3.0-or-later
#include "speech.hpp"

#include <utility>

#include "sns/profiling.hpp"

#include "sns/app/speech_backend.hpp"

namespace sns::app {

class Speech::Impl {
public:
    SpeechBackend backend;
    Speech::Output output;
    int utterances = 0;
};

Speech::Speech(QObject* parent) : QObject(parent), impl_(std::make_unique<Impl>()) {}

Speech::~Speech() = default;

bool Speech::available() const {
    return impl_->backend.available();
}

int Speech::utterances() const {
    return impl_->utterances;
}

void Speech::setOutput(Output output) {
    impl_->output = std::move(output);
}

QString Speech::voiceName() const {
    // An output put in its place is not a voice, and asking for the engine's name would
    // make an engine the test said it did not want.
    return impl_->output ? QString() : impl_->backend.voice_name();
}

bool Speech::say(const QString& text, double volume) {
    if (text.isEmpty()) {
        return false;
    }
    // The first utterance makes the voice engine, which is the long one.
    const auto zone = sns::profiling::zone<"speech.say">();
    ++impl_->utterances;
    if (impl_->output) {
        impl_->output(text, volume);
    } else {
        impl_->backend.say(text, volume);
    }
    emit spoken(text);
    return true;
}

bool Speech::say_word(const QString& word, double volume) {
    return say(word, volume);
}

bool Speech::say_text(const QString& text, double volume) {
    return say(text, volume);
}

void Speech::stop() {
    impl_->backend.stop();
}

}  // namespace sns::app
