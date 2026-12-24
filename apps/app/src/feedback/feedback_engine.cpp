// SPDX-License-Identifier: GPL-3.0-or-later
#include "feedback_engine.hpp"

#include <QByteArray>
#include <QString>
#include <algorithm>
#include <chrono>
#include <string>
#include <string_view>
#include <utility>

#include "qt_text.hpp"
#include "sns/platform/haptics.hpp"
#include "sns/profiling.hpp"
#include "sns/settings.hpp"

namespace sns::app {
namespace {

using sns::app::to_qstring;
using sns::app::to_utf8;

// The one looping file of assets/sounds.
const QString music_asset = QStringLiteral("music-home");

// About how long the voice takes: there is no word from it when it has finished.
[[nodiscard]] std::chrono::milliseconds speaking_time(const QString& text) {
    return std::chrono::milliseconds{700 + 70 * text.size()};
}

// The map's value for `key`, or `fallback` when the parent area has not filled
// it or it is not the type the screens write.
template <typename Value>
[[nodiscard]] Value value_or(const QVariantMap& map, const QString& key, Value fallback) {
    const QVariant value = map.value(key);
    if (!value.isValid()) {
        return fallback;
    }
    return value.value<Value>();
}

[[nodiscard]] sns::FeedbackSettings policy_settings(const QVariantMap& map) {
    sns::FeedbackSettings settings;
    settings.sound = value_or<bool>(map, QStringLiteral("sound"), settings.sound);
    settings.vibration = value_or<bool>(map, QStringLiteral("vibration"), settings.vibration);

    const auto celebration = sns::celebration_sounds_from_string(to_utf8(
        value_or<QString>(map, QStringLiteral("celebrationSounds"), QStringLiteral("full"))));
    if (celebration) {
        settings.celebration_sounds = *celebration;
    }
    const auto sound_it_out = sns::sound_it_out_from_string(
        to_utf8(value_or<QString>(map, QStringLiteral("soundItOut"), QStringLiteral("full"))));
    if (sound_it_out) {
        settings.sound_it_out = *sound_it_out;
    }
    return settings;
}

[[nodiscard]] sns::platform::HapticPattern platform_pattern(sns::HapticCue cue) {
    switch (cue) {
        case sns::HapticCue::light:
            return sns::platform::HapticPattern::light;
        case sns::HapticCue::medium:
            return sns::platform::HapticPattern::medium;
        case sns::HapticCue::double_tap:
            return sns::platform::HapticPattern::double_tap;
        case sns::HapticCue::none:
            break;
    }
    return sns::platform::HapticPattern::light;
}

}  // namespace

FeedbackEngine::FeedbackEngine(QObject* parent)
    : QObject(parent),
      sequence_([this](const QString& word, double volume) { speech_.say_word(word, volume); }),
      music_([this](double volume) {
          if (volume > 0.0) {
              sound_.loop(music_asset, volume);
          } else {
              sound_.stopLoop();
          }
      }),
      shake_taps_([this] {
          buzz(sns::HapticCue::light);
          emit requestsChanged();
      }),
      settings_map_{{QStringLiteral("sound"), true},
                    {QStringLiteral("celebrationSounds"), QStringLiteral("full")},
                    {QStringLiteral("soundItOut"), QStringLiteral("full")},
                    {QStringLiteral("vibration"), true}} {
    // Speech always wins: the bed steps back while anything is said.
    connect(&speech_, &Speech::spoken, this,
            [this](const QString& text) { music_.duck(speaking_time(text)); });
}

FeedbackEngine::~FeedbackEngine() = default;

void FeedbackEngine::setSettings(const QVariantMap& settings) {
    if (settings == settings_map_) {
        return;
    }
    settings_map_ = settings;
    settings_ = policy_settings(settings_map_);
    phonics_board_ =
        settings_map_.value(QStringLiteral("board")).toString() == QStringLiteral("phonics");
    // The parent's Music row; a map without it leaves the bed as it was.
    setMusicEnabled(value_or<bool>(settings_map_, QStringLiteral("music"), music_enabled_));
    music_.setAllowed(music_enabled_ && settings_.sound);
    if (!settings_.vibration) {
        shake_taps_.stop();
    }
    emit settingsChanged();
}

void FeedbackEngine::setLanguage(const QString& language) {
    if (language == language_) {
        return;
    }
    language_ = language;
    speech_.setLanguage(language);
    emit languageChanged();
}

void FeedbackEngine::setMusicEnabled(bool enabled) {
    if (enabled == music_enabled_) {
        return;
    }
    music_enabled_ = enabled;
    music_.setAllowed(music_enabled_ && settings_.sound);
    emit musicEnabledChanged();
}

void FeedbackEngine::setMusicWanted(bool wanted) {
    if (wanted == music_wanted_) {
        return;
    }
    music_wanted_ = wanted;
    music_.setWanted(wanted);
    emit musicWantedChanged();
}

std::string_view FeedbackEngine::nextTake(sns::FeedbackCue cue, const sns::CuePlan& plan) {
    if (cue == sns::FeedbackCue::tile) {
        // The note of the tile's place in the trace; past the eighth, the top one stays.
        return plan.takes[std::min(trace_length_, plan.takes.size() - 1)];
    }
    return plan.takes[next_take_[cue]++ % plan.takes.size()];
}

void FeedbackEngine::follow(sns::FeedbackCue cue) {
    switch (cue) {
        case sns::FeedbackCue::tile:
            ++trace_length_;
            return;
        case sns::FeedbackCue::rattle:
            // A new board: its finds start the rising phrase again.
            next_take_.erase(sns::FeedbackCue::word);
            next_take_.erase(sns::FeedbackCue::bonus);
            trace_length_ = 0;
            return;
        case sns::FeedbackCue::word:
        case sns::FeedbackCue::bonus:
        case sns::FeedbackCue::tick:
        case sns::FeedbackCue::already:
        case sns::FeedbackCue::not_a_word:
        case sns::FeedbackCue::cleared:
            trace_length_ = 0;
            return;
        case sns::FeedbackCue::speak:
        case sns::FeedbackCue::tap:
        case sns::FeedbackCue::tile_landed:
        case sns::FeedbackCue::chime:
        case sns::FeedbackCue::jewel:
        case sns::FeedbackCue::hint:
        case sns::FeedbackCue::pip:
        case sns::FeedbackCue::screen:
        case sns::FeedbackCue::line:
        case sns::FeedbackCue::line_now:
            return;
    }
}

int FeedbackEngine::soundsPlayed() const {
    return sound_.plays();
}

bool FeedbackEngine::canVibrate() const {
    return sns::platform::can_vibrate();
}

void FeedbackEngine::buzz(sns::HapticCue haptic) {
    ++haptics_requested_;
    // The answer is deliberately not read: every haptic is paired with the sound
    // and the picture that were already asked for.
    static_cast<void>(sns::platform::vibrate(platform_pattern(haptic)));
}

bool FeedbackEngine::sayFoundWord(const QString& word, double volume) {
    // A word of the phonics board is sounded out by the library's steps, and the
    // last of them says the word; with no clips recorded yet that is at once, so
    // the child hears the word as before. Anything else is said whole.
    if (phase_ != nullptr && phonics_board_ && !word.isEmpty()) {
        auto sequence = sns::sound_it_out_sequence(*phase_, to_utf8(word), settings_.sound_it_out);
        if (sequence && !sequence->steps.empty()) {
            // Asked for: the word is said by the sequence's say step, now or when
            // the clips before it have played.
            sequence_.start(*std::move(sequence), volume);
            return true;
        }
    }
    return speech_.say_word(word, volume);
}

int FeedbackEngine::utterances() const noexcept {
    // The voice's own count: the one place that knows whether anything was said
    // (it says nothing for an empty word).
    return speech_.utterances();
}

void FeedbackEngine::cue(const QString& kind, const QString& detail) {
    // A moment's whole answer: the policy, the sound, the voice and the buzz.
    const auto zone = sns::profiling::zone<"feedback.play">();
    if (kind == QStringLiteral("trace")) {
        trace_length_ = static_cast<std::size_t>(std::max(detail.toInt(), 0));
        return;
    }
    const auto parsed = sns::feedback_cue_from_string(to_utf8(kind));
    if (!parsed) {
        return;
    }

    if (*parsed == sns::FeedbackCue::tap || *parsed == sns::FeedbackCue::tile ||
        *parsed == sns::FeedbackCue::hint || *parsed == sns::FeedbackCue::speak ||
        *parsed == sns::FeedbackCue::line_now) {
        music_.touched();
    }

    if (*parsed == sns::FeedbackCue::screen) {
        sequence_.cancel();
        speech_.stop();
    }

    const sns::CuePlan plan = sns::plan_cue(*parsed, to_utf8(detail), settings_);
    bool asked = false;

    if (plan.sound) {
        sound_.play(to_qstring(nextTake(*parsed, plan)), plan.volume);
        asked = true;
    }
    follow(*parsed);
    if (plan.speak_word) {
        asked = sayFoundWord(detail, plan.volume) || asked;
    } else if (plan.speak_text) {
        asked = speech_.say_text(detail, plan.volume) || asked;
    } else if (plan.speak_line) {
        const bool now = *parsed == sns::FeedbackCue::line_now;
        asked = speech_.say_line(detail, plan.volume, now) || asked;
    }
    if (*parsed == sns::FeedbackCue::rattle) {
        // The box rocks for a while, and taps for as long.
        if (plan.haptic != sns::HapticCue::none && shake_taps_.start()) {
            buzz(plan.haptic);
            asked = true;
        }
    } else {
        // The dice falling, another screen or a tap of its own ends the shake's.
        if (*parsed == sns::FeedbackCue::tile_landed || *parsed == sns::FeedbackCue::screen ||
            plan.haptic != sns::HapticCue::none) {
            shake_taps_.stop();
        }
        if (plan.haptic != sns::HapticCue::none) {
            buzz(plan.haptic);
            asked = true;
        }
    }

    if (asked) {
        emit requestsChanged();
    }
}

}  // namespace sns::app
