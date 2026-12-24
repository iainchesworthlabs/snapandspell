// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/app/speech_backend.hpp"

#include <QLocale>
#include <QTextToSpeech>
#include <QVoice>
#include <algorithm>
#include <memory>
#include <optional>
#include <utility>
#include <vector>

#include "voice_choice.hpp"

namespace sns::app {

class SpeechBackend::Impl {
public:
    [[nodiscard]] bool available() {
        ensure();
        return engine_ != nullptr;
    }

    void set_language(const QString& language) {
        if (language != language_) {
            language_ = language;
            line_voice_.reset();
        }
    }

    [[nodiscard]] QString voice_name(SpeechVoice voice) {
        ensure();
        if (engine_ == nullptr) {
            return {};
        }
        if (const auto& chosen = voice_for(voice)) {
            return chosen->voice.name();
        }
        return voice == SpeechVoice::word ? default_.voice.name() : QString();
    }

    void say(const QString& text, double volume, SpeechVoice voice) {
        ensure();
        if (engine_ == nullptr || text.isEmpty()) {
            return;
        }
        if (initialising()) {
            // Android's engine starts by itself after it is made, and has no voices to
            // choose from until it has. The last thing asked for is said then.
            early_ = Utterance{.text = text, .volume = volume, .voice = voice};
            return;
        }
        if (speaking()) {
            engine_->stop();
        }
        const auto& chosen = voice_for(voice);
        if (!chosen && voice == SpeechVoice::line) {
            return;
        }
        use(chosen ? *chosen : default_);
        engine_->setVolume(std::clamp(volume, 0.0, 1.0));
        engine_->say(text);
    }

    [[nodiscard]] bool speaking() const {
        return engine_ != nullptr && (early_ || engine_->state() == QTextToSpeech::Speaking ||
                                      engine_->state() == QTextToSpeech::Synthesizing);
    }

    void stop() {
        early_.reset();
        if (engine_ != nullptr) {
            engine_->stop();
        }
    }

private:
    // A voice, and the locale the engine lists it under.
    struct Offered {
        QLocale locale;
        QVoice voice;
    };

    // The engine is made when something is first said, not when the program starts,
    // and a device whose engine is missing is not asked until then.
    void ensure() {
        if (checked_) {
            return;
        }
        checked_ = true;
        if (QTextToSpeech::availableEngines().isEmpty()) {
            return;
        }
        engine_ = std::make_unique<QTextToSpeech>();
        default_ = {engine_->locale(), engine_->voice()};
        // A slightly slower voice is easier for a beginning reader to follow,
        // and the platform clamps the value to what it offers.
        engine_->setRate(speaking_rate);
        QObject::connect(engine_.get(), &QTextToSpeech::stateChanged, engine_.get(),
                         [this](QTextToSpeech::State state) {
                             if (state == QTextToSpeech::Ready) {
                                 started();
                             }
                         });
    }

    [[nodiscard]] bool initialising() const {
        return engine_->state() == QTextToSpeech::Error &&
               engine_->errorReason() == QTextToSpeech::ErrorReason::Initialization;
    }

    // An engine that was still starting is ready.
    void started() {
        if (!early_) {
            return;
        }
        const Utterance utterance = *std::exchange(early_, std::nullopt);
        default_ = {engine_->locale(), engine_->voice()};
        engine_->setRate(speaking_rate);
        say(utterance.text, utterance.volume, utterance.voice);
    }

    // The voice for what is said, looked for once. The words are English, so theirs must
    // be: the engine's default follows the device's language, and a German or French
    // voice reads "but" by its own rules. Pip's sentences are in the interface's.
    [[nodiscard]] const std::optional<Offered>& voice_for(SpeechVoice voice) {
        std::optional<std::optional<Offered>>& found =
            voice == SpeechVoice::word ? word_voice_ : line_voice_;
        if (!found && initialising()) {
            static const std::optional<Offered> none;
            return none;
        }
        if (!found) {
            found = find(voice == SpeechVoice::word ? QStringLiteral("en") : language_);
        }
        return *found;
    }

    // The engine lists the voices of one locale at a time, so each locale of the language
    // is visited, and the best voice among them is the one chosen (voice_choice.hpp). Only
    // while nothing is being said: the engine may be speaking with the voice it has.
    [[nodiscard]] std::optional<Offered> find(const QString& language) {
        const Offered before{engine_->locale(), engine_->voice()};
        const QLocale::Language wanted = QLocale(language).language();
        std::vector<Offered> offered;
        std::vector<VoiceCandidate> candidates;
        for (const QLocale& locale : engine_->availableLocales()) {
            if (locale.language() != wanted) {
                continue;
            }
            engine_->setLocale(locale);
            for (const QVoice& voice : engine_->availableVoices()) {
                offered.push_back({locale, voice});
                candidates.push_back({voice.name().toStdString(), locale.name().toStdString()});
            }
        }
        if (!offered.empty()) {
            use(before);
        }
        const auto chosen = choose_voice(candidates, language.toStdString(),
                                         QLocale::system().name().toStdString());
        if (!chosen) {
            return std::nullopt;
        }
        return offered[*chosen];
    }

    void use(const Offered& voice) {
        // The locale first: setting it picks that locale's default voice.
        if (engine_->locale() != voice.locale) {
            engine_->setLocale(voice.locale);
        }
        if (engine_->voice() != voice.voice) {
            engine_->setVoice(voice.voice);
        }
    }

    static constexpr double speaking_rate = -0.15;

    bool checked_ = false;
    QString language_ = QStringLiteral("en");
    // Not looked for yet, or what looking found.
    std::optional<std::optional<Offered>> word_voice_;
    std::optional<std::optional<Offered>> line_voice_;
    // What the engine speaks with before a voice is chosen for it.
    Offered default_;
    std::optional<Utterance> early_;
    std::unique_ptr<QTextToSpeech> engine_;
};

SpeechBackend::SpeechBackend() : impl_(std::make_unique<Impl>()) {}

SpeechBackend::~SpeechBackend() = default;

bool SpeechBackend::available() const {
    return impl_->available();
}

void SpeechBackend::set_language(const QString& language) {
    impl_->set_language(language);
}

QString SpeechBackend::voice_name(SpeechVoice voice) const {
    return impl_->voice_name(voice);
}

void SpeechBackend::say(const QString& text, double volume, SpeechVoice voice) {
    impl_->say(text, volume, voice);
}

bool SpeechBackend::speaking() const {
    return impl_->speaking();
}

void SpeechBackend::stop() {
    impl_->stop();
}

}  // namespace sns::app
