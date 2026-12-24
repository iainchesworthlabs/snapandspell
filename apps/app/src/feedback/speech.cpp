// SPDX-License-Identifier: GPL-3.0-or-later
#include "speech.hpp"

#include <chrono>
#include <optional>
#include <utility>

#include "sns/profiling.hpp"

#include "sns/app/speech_backend.hpp"

namespace sns::app {
namespace {

using namespace std::chrono_literals;

// How often a waiting sentence looks whether the voice is free. The engines tell of an
// end in their own ways, and some of them late or not at all, so they are asked.
constexpr auto look_every = 100ms;
// An engine takes a moment to start: until then it is speaking, whatever it answers.
constexpr auto starting = 600ms;
// The longest a sentence waits for an engine that never says it is done.
constexpr auto longest_wait = 8s;

}  // namespace

class Speech::Impl {
public:
    SpeechBackend backend;
    Speech::Output output;
    int utterances = 0;
    SpeechQueue queue;
    QTimer look;
    // Since the last thing was started, and since the sentence began to wait.
    QElapsedTimer started;
    QElapsedTimer waited;
};

Speech::Speech(QObject* parent) : QObject(parent), impl_(std::make_unique<Impl>()) {
    impl_->look.setInterval(look_every);
    connect(&impl_->look, &QTimer::timeout, this, &Speech::sayWaiting);
}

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
    return impl_->output ? QString() : impl_->backend.voice_name(SpeechVoice::word);
}

QString Speech::lineVoiceName() const {
    return impl_->output ? QString() : impl_->backend.voice_name(SpeechVoice::line);
}

void Speech::setLanguage(const QString& language) {
    impl_->backend.set_language(language);
}

bool Speech::speaking() const {
    if (impl_->output || !impl_->started.isValid()) {
        return false;
    }
    return impl_->started.durationElapsed() < starting || impl_->backend.speaking();
}

bool Speech::say(Utterance utterance, bool now) {
    if (utterance.text.isEmpty()) {
        return false;
    }
    ++impl_->utterances;
    const bool was_waiting = impl_->queue.waiting();
    if (const auto turn = impl_->queue.ask(std::move(utterance), !now && speaking())) {
        impl_->look.stop();
        start(*turn);
    } else if (!was_waiting) {
        impl_->waited.start();
        impl_->look.start();
    }
    return true;
}

void Speech::start(const Utterance& utterance) {
    // The first utterance makes the voice engine, which is the long one.
    const auto zone = sns::profiling::zone<"speech.say">();
    impl_->started.start();
    if (impl_->output) {
        impl_->output(utterance.text, utterance.volume);
    } else {
        impl_->backend.say(utterance.text, utterance.volume, utterance.voice);
    }
    emit spoken(utterance.text);
}

void Speech::sayWaiting() {
    if (impl_->queue.waiting() && speaking() && impl_->waited.durationElapsed() < longest_wait) {
        return;
    }
    impl_->look.stop();
    if (const auto turn = impl_->queue.take()) {
        start(*turn);
    }
}

bool Speech::say_word(const QString& word, double volume) {
    return say({.text = word, .volume = volume, .voice = SpeechVoice::word}, true);
}

bool Speech::say_text(const QString& text, double volume) {
    return say({.text = text, .volume = volume, .voice = SpeechVoice::word}, true);
}

bool Speech::say_line(const QString& text, double volume, bool now) {
    return say({.text = text, .volume = volume, .voice = SpeechVoice::line}, now);
}

void Speech::stop() {
    impl_->look.stop();
    impl_->queue.clear();
    impl_->started.invalidate();
    impl_->backend.stop();
}

}  // namespace sns::app
