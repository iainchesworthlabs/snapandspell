// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/app/speech_backend.hpp"

#include <QLocale>
#include <QTextToSpeech>
#include <QVoice>
#include <algorithm>
#include <memory>
#include <vector>

#include "voice_choice.hpp"

namespace sns::app {

class SpeechBackend::Impl {
public:
    [[nodiscard]] bool available() {
        ensure();
        return engine_ != nullptr;
    }

    [[nodiscard]] QString voice_name() {
        ensure();
        return engine_ != nullptr ? engine_->voice().name() : QString();
    }

    void say(const QString& text, double volume) {
        ensure();
        if (engine_ == nullptr || text.isEmpty()) {
            return;
        }
        engine_->setVolume(std::clamp(volume, 0.0, 1.0));
        engine_->say(text);
    }

    void stop() {
        if (engine_ != nullptr) {
            engine_->stop();
        }
    }

private:
    // The engine is made when the first word is said, not when the program
    // starts: a child who never finds a word costs no speech engine, and a
    // device whose engine is missing is not asked until then.
    void ensure() {
        if (checked_) {
            return;
        }
        checked_ = true;
        if (QTextToSpeech::availableEngines().isEmpty()) {
            return;
        }
        engine_ = std::make_unique<QTextToSpeech>();
        chooseVoice();
        // A slightly slower voice is easier for a beginning reader to follow,
        // and the platform clamps the value to what it offers.
        engine_->setRate(-0.15);
    }

    // Every word is English, so the voice must be: the engine's default follows
    // the device's language, and a German or French voice reads "but" by its own
    // rules. The engine lists the voices of one locale at a time, so each English
    // locale is visited, and the best voice among them is the one set
    // (voice_choice.hpp). With none, the engine is left as it is.
    void chooseVoice() {
        const QLocale device = QLocale::system();
        const QLocale original = engine_->locale();

        struct Offered {
            QLocale locale;
            QVoice voice;
        };
        std::vector<Offered> offered;
        std::vector<VoiceCandidate> candidates;
        for (const QLocale& locale : engine_->availableLocales()) {
            if (locale.language() != QLocale::English) {
                continue;
            }
            engine_->setLocale(locale);
            for (const QVoice& voice : engine_->availableVoices()) {
                offered.push_back({locale, voice});
                candidates.push_back({voice.name().toStdString(), locale.name().toStdString()});
            }
        }

        const auto chosen = choose_english_voice(candidates, device.name().toStdString());
        if (!chosen) {
            engine_->setLocale(original);
            return;
        }
        // The locale first: setting it picks that locale's default voice.
        engine_->setLocale(offered[*chosen].locale);
        engine_->setVoice(offered[*chosen].voice);
    }

    bool checked_ = false;
    std::unique_ptr<QTextToSpeech> engine_;
};

SpeechBackend::SpeechBackend() : impl_(std::make_unique<Impl>()) {}

SpeechBackend::~SpeechBackend() = default;

bool SpeechBackend::available() const {
    return impl_->available();
}

QString SpeechBackend::voice_name() const {
    return impl_->voice_name();
}

void SpeechBackend::say(const QString& text, double volume) {
    impl_->say(text, volume);
}

void SpeechBackend::stop() {
    impl_->stop();
}

}  // namespace sns::app
