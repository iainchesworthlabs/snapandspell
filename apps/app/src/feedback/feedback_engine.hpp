// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QString>
#include <QVariantMap>
#include <cstddef>
#include <map>
#include <string_view>

#include "music_bed.hpp"
#include "shake_taps.hpp"
#include "sns/feedback.hpp"
#include "sns/phase_data.hpp"
#include "sound_engine.hpp"
#include "sound_sequence_player.hpp"
#include "speech.hpp"

namespace sns::app {

// The one object the window's feedback seam talks to: it takes the cue the
// screens and models already emit, asks sns::plan_cue() what the moment comes
// to, and carries it out through the sound engine, the platform's voice and
// the platform's haptics. The settings are the parent area's map, bound from
// Main.qml, so the Sound, Celebration sounds, Sound it out, Vibration and Shake
// rows are what decide it.
//
// Silence is a first-class answer: with Sound off nothing is played or said,
// with Celebration sounds off the cheer and the chime stop while the word is
// still spoken if Sound it out says so, and with Sound it out off the word is
// not spoken while the cheer still plays. A build without the Qt modules has
// the silent engines behind this, so every cue is still accepted and nothing
// crashes (docs/building.md, "The Qt Quick window").
class FeedbackEngine : public QObject {
    Q_OBJECT

    // The parent area's settings map, as ParentController::settings shows it.
    // The keys it reads are "sound", "celebrationSounds", "soundItOut",
    // "vibration", "board" and "music"; a missing or damaged value is the
    // library's default, except "music", which then stays as it was.
    Q_PROPERTY(QVariantMap settings READ settings WRITE setSettings NOTIFY settingsChanged)

    // What the cue policy asked for since the program started: assets asked to
    // play, utterances asked of the voice, and haptic patterns asked of the
    // platform. Requests, not what was heard or felt, so the wiring can be
    // tested where there is no speaker and no accelerometer.
    Q_PROPERTY(int soundsPlayed READ soundsPlayed NOTIFY requestsChanged)
    Q_PROPERTY(int utterances READ utterances NOTIFY requestsChanged)
    Q_PROPERTY(int hapticsRequested READ hapticsRequested NOTIFY requestsChanged)

    // The name of the voice that says the words (Speech::voiceName), for the parent area.
    Q_PROPERTY(QString voiceName READ voiceName CONSTANT)
    // The interface's language (LanguageManager::code), which Pip's sentences are said in,
    // and the name of the voice that says them (empty where the device has none for it).
    Q_PROPERTY(QString language READ language WRITE setLanguage NOTIFY languageChanged)
    Q_PROPERTY(QString lineVoiceName READ lineVoiceName NOTIFY languageChanged)

    // Whether this device can vibrate, so that the parent area offers Vibration only where it does
    // something.
    Q_PROPERTY(bool canVibrate READ canVibrate CONSTANT)

    // The music bed (docs/design/lagoon/sound.md): heard while the parent has
    // Music on, the master Sound switch is on and the screen showing wants it.
    // musicEnabled is the parent's, off by default, and follows "music" in the
    // settings, which is where it is saved;
    // musicWanted is the screen's: true on Home, false while a board is played.
    Q_PROPERTY(bool musicEnabled READ musicEnabled WRITE setMusicEnabled NOTIFY musicEnabledChanged)
    Q_PROPERTY(bool musicWanted READ musicWanted WRITE setMusicWanted NOTIFY musicWantedChanged)

public:
    explicit FeedbackEngine(QObject* parent = nullptr);
    ~FeedbackEngine() override;

    [[nodiscard]] QVariantMap settings() const { return settings_map_; }
    void setSettings(const QVariantMap& settings);

    [[nodiscard]] int soundsPlayed() const;
    [[nodiscard]] int utterances() const noexcept;
    [[nodiscard]] int hapticsRequested() const noexcept { return haptics_requested_; }
    [[nodiscard]] QString voiceName() const { return speech_.voiceName(); }
    [[nodiscard]] QString language() const { return language_; }
    void setLanguage(const QString& language);
    [[nodiscard]] QString lineVoiceName() const { return speech_.lineVoiceName(); }
    [[nodiscard]] bool canVibrate() const;

    // One cue from the screens or a model: "rattle", "tile", "tile-landed",
    // "word", "tick", "chime", "cleared", "speak", "tap", "jewel", "bonus",
    // "hint", "pip", "already", "not-a-word", "screen", "line" or "line-now". A kind that is not
    // one of those is ignored: the seam is not a place to be strict with a child's game.
    //
    // "line" is a sentence of Pip's, said when the voice is free; "line-now" is the
    // same sentence asked for again by a press on Pip, said at once. "screen" also ends
    // what is being said: it was about the screen that has gone.
    //
    // "trace" plays nothing: its detail is how many tiles the trace now holds,
    // so that the next "tile" plays the note for its place. A screen sends it
    // when the path changes, which covers a step back and a trace let go.
    // Without it the notes still climb, and start again after a find.
    Q_INVOKABLE void cue(const QString& kind, const QString& detail);

    // A touch that made no cue: it keeps the music bed from fading for want of one.
    Q_INVOKABLE void touched() { music_.touched(); }

    [[nodiscard]] bool musicEnabled() const noexcept { return music_enabled_; }
    [[nodiscard]] bool musicWanted() const noexcept { return music_wanted_; }
    void setMusicEnabled(bool enabled);
    void setMusicWanted(bool wanted);

    // The phase the phonics board is played in, or none. A found word of the
    // phonics board is sounded out (docs/design/phonics.md, "Sound it out"): the
    // library makes the steps of the word from this phase and the Sound it out
    // setting, and the sequence player walks them. With none, or on the standard
    // board (the settings' "board"), or for a word the phase does not hold, the
    // word is said whole at once. Not owned; it outlives the engine.
    void usePhase(const sns::PhaseIndex* phase) noexcept { phase_ = phase; }

    // The engines behind the cues, for a test or a tool to put its own output on
    // (SoundEngine::setOutput, Speech::setOutput) so that nothing is heard, and
    // the sequence's player, to give it clips and a clock of its own.
    [[nodiscard]] SoundEngine& soundEngine() noexcept { return sound_; }
    [[nodiscard]] Speech& speech() noexcept { return speech_; }
    [[nodiscard]] SoundSequencePlayer& soundSequence() noexcept { return sequence_; }
    [[nodiscard]] MusicBed& musicBed() noexcept { return music_; }
    [[nodiscard]] ShakeTaps& shakeTaps() noexcept { return shake_taps_; }

signals:
    void settingsChanged();
    void languageChanged();
    void requestsChanged();
    void musicEnabledChanged();
    void musicWantedChanged();

private:
    // Says the found word of the cue: sounded out, or whole.
    bool sayFoundWord(const QString& word, double volume);
    // Which take of the plan's sound this cue plays, and moves on past it.
    [[nodiscard]] std::string_view nextTake(sns::FeedbackCue cue, const sns::CuePlan& plan);
    // The trace and the finds that a cue ends.
    void follow(sns::FeedbackCue cue);
    // Asks the platform for one haptic pattern, and counts it.
    void buzz(sns::HapticCue haptic);

    SoundEngine sound_;
    Speech speech_;
    SoundSequencePlayer sequence_;
    MusicBed music_;
    ShakeTaps shake_taps_;
    std::map<sns::FeedbackCue, std::size_t> next_take_;
    std::size_t trace_length_ = 0;
    bool music_enabled_ = false;
    bool music_wanted_ = false;
    const sns::PhaseIndex* phase_ = nullptr;
    bool phonics_board_ = false;
    QString language_ = QStringLiteral("en");
    QVariantMap settings_map_;
    sns::FeedbackSettings settings_;
    int haptics_requested_ = 0;
};

}  // namespace sns::app
