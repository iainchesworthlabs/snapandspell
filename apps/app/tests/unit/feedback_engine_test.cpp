// SPDX-License-Identifier: GPL-3.0-or-later
#include <QString>
#include <QVariantMap>
#include <algorithm>
#include <catch2/catch_test_macros.hpp>
#include <chrono>
#include <functional>
#include <memory>
#include <set>
#include <string>
#include <utility>
#include <vector>

#include "demo_data.hpp"
#include "fake_clips.hpp"
#include "feedback_engine.hpp"
#include "parent_controller.hpp"
#include "test_support.hpp"

// The wiring behind Feedback.cue: the parent's settings map in, and the sound,
// speech and haptics requests out. The sounds themselves need a speaker and the
// voice needs a platform engine, so the cases below choose settings that make
// the policy silent: what is checked is what was asked for, which is the wiring
// docs/design/application.md's table describes. The cue-to-asset mapping and
// every gating rule are the pure policy's case (libs/core/tests/unit/feedback_test.cpp).

namespace {

using sns::app::FeedbackEngine;

[[nodiscard]] QVariantMap parent_settings(bool sound, bool vibration, const QString& celebration,
                                          const QString& sound_it_out) {
    QVariantMap settings;
    settings.insert(QStringLiteral("sound"), sound);
    settings.insert(QStringLiteral("vibration"), vibration);
    settings.insert(QStringLiteral("celebrationSounds"), celebration);
    settings.insert(QStringLiteral("soundItOut"), sound_it_out);
    // The rest of the parent's map is present and irrelevant; a settings map is
    // the whole of ParentController::settings, not four keys.
    settings.insert(QStringLiteral("help"), true);
    settings.insert(QStringLiteral("boardSize"), 3);
    return settings;
}

// What the engine asked of the sound and the voice, caught where a speaker and a
// voice would be, so that a case that wants the positive path makes no noise.
struct Heard {
    std::vector<std::pair<QString, double>> sounds;
    std::vector<std::pair<QString, double>> speech;
    int requests = 0;
    int settings = 0;
};

void listen(FeedbackEngine& engine, Heard& heard) {
    engine.soundEngine().setOutput([&heard](const QString& asset, double volume) {
        heard.sounds.emplace_back(asset, volume);
    });
    engine.speech().setOutput(
        [&heard](const QString& text, double volume) { heard.speech.emplace_back(text, volume); });
    QObject::connect(&engine, &FeedbackEngine::requestsChanged, &engine,
                     [&heard] { ++heard.requests; });
    QObject::connect(&engine, &FeedbackEngine::settingsChanged, &engine,
                     [&heard] { ++heard.settings; });
}

}  // namespace

TEST_CASE("the master Sound switch silences assets and speech and leaves vibration",
          "[app][feedback]") {
    FeedbackEngine engine;
    engine.setSettings(
        parent_settings(false, true, QStringLiteral("full"), QStringLiteral("full")));

    engine.cue(QStringLiteral("rattle"), QString());
    CHECK(engine.soundsPlayed() == 0);
    CHECK(engine.utterances() == 0);
    CHECK(engine.hapticsRequested() == 1);

    engine.cue(QStringLiteral("word"), QStringLiteral("sat"));
    CHECK(engine.soundsPlayed() == 0);
    CHECK(engine.utterances() == 0);
    CHECK(engine.hapticsRequested() == 2);

    engine.cue(QStringLiteral("speak"), QStringLiteral("box"));
    CHECK(engine.utterances() == 0);

    // Vibration is its own switch: off, the same cue asks for no tap.
    engine.setSettings(
        parent_settings(false, false, QStringLiteral("full"), QStringLiteral("full")));
    engine.cue(QStringLiteral("cleared"), QString());
    CHECK(engine.hapticsRequested() == 2);  // unchanged
    CHECK(engine.soundsPlayed() == 0);
}

TEST_CASE("Celebration sounds and Sound it out each stop their own half", "[app][feedback]") {
    FeedbackEngine engine;
    engine.setSettings(parent_settings(true, false, QStringLiteral("off"), QStringLiteral("off")));

    // Sound is on but the celebration is off and the word is not to be said:
    // this find asks for nothing at all, and neither does the new best or the
    // cleared board. No audio device is touched.
    engine.cue(QStringLiteral("word"), QStringLiteral("sat"));
    engine.cue(QStringLiteral("chime"), QString());
    engine.cue(QStringLiteral("cleared"), QString());
    CHECK(engine.soundsPlayed() == 0);
    CHECK(engine.utterances() == 0);
    CHECK(engine.hapticsRequested() == 0);

    // Master Sound off silences the word even while Sound it out says full.
    engine.setSettings(
        parent_settings(false, false, QStringLiteral("off"), QStringLiteral("full")));
    engine.cue(QStringLiteral("word"), QStringLiteral("sat"));
    CHECK(engine.utterances() == 0);
}

TEST_CASE("a cue kind the design does not have is ignored", "[app][feedback]") {
    FeedbackEngine engine;
    engine.setSettings(
        parent_settings(false, true, QStringLiteral("full"), QStringLiteral("full")));
    const int haptics = engine.hapticsRequested();

    engine.cue(QStringLiteral("not-a-cue"), QStringLiteral("anything"));
    engine.cue(QString(), QString());

    CHECK(engine.soundsPlayed() == 0);
    CHECK(engine.utterances() == 0);
    CHECK(engine.hapticsRequested() == haptics);
}

TEST_CASE("the engine starts with the library's defaults", "[app][feedback]") {
    // Before Main.qml binds the parent's map: sound on, full celebrations, full
    // sound-it-out, vibration on. The values are read from the map the engine
    // would use, so a settings row cannot be missing a default.
    const FeedbackEngine engine;
    const QVariantMap settings = engine.settings();
    CHECK(settings.value(QStringLiteral("sound")).toBool());
    CHECK(settings.value(QStringLiteral("vibration")).toBool());
    CHECK(settings.value(QStringLiteral("celebrationSounds")).toString() == QStringLiteral("full"));
    CHECK(settings.value(QStringLiteral("soundItOut")).toString() == QStringLiteral("full"));
}

// --- the positive paths: what a cue asks for when it is not silenced -------------

TEST_CASE("a found word at full volume asks for the cheer and the voice, once each",
          "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);
    engine.setSettings(parent_settings(true, true, QStringLiteral("full"), QStringLiteral("full")));

    engine.cue(QStringLiteral("word"), QStringLiteral("sat"));

    REQUIRE(heard.sounds.size() == 1);
    CHECK(heard.sounds[0].first == QStringLiteral("cheer"));
    CHECK(heard.sounds[0].second == 1.0);
    REQUIRE(heard.speech.size() == 1);
    CHECK(heard.speech[0].first == QStringLiteral("sat"));
    CHECK(heard.speech[0].second == 1.0);
    CHECK(engine.soundsPlayed() == 1);
    CHECK(engine.utterances() == 1);
    CHECK(engine.hapticsRequested() == 1);
    // One accepted cue is one report of requests, however many things it asked.
    CHECK(heard.requests == 1);
}

TEST_CASE("an engine whose voice is put in its place names no voice", "[app][feedback]") {
    // The tests' speech is a function, not an engine: naming the voice must not make a real one.
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);
    CHECK(engine.voiceName().isEmpty());
    CHECK(engine.speech().voiceName().isEmpty());
}

TEST_CASE("a quiet celebration is half as loud, in the cheer and in the word", "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);
    engine.setSettings(
        parent_settings(true, true, QStringLiteral("quiet"), QStringLiteral("full")));

    engine.cue(QStringLiteral("word"), QStringLiteral("sat"));

    REQUIRE(heard.sounds.size() == 1);
    REQUIRE(heard.speech.size() == 1);
    CHECK(heard.sounds[0].second == 0.5);
    CHECK(heard.speech[0].second == 0.5);
}

TEST_CASE("the defaults the engine starts with are the ones it plays by", "[app][feedback]") {
    // Before the parent's map is bound: a word is cheered and said in full.
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);

    engine.cue(QStringLiteral("word"), QStringLiteral("pin"));

    REQUIRE(heard.sounds.size() == 1);
    CHECK(heard.sounds[0].first == QStringLiteral("cheer"));
    REQUIRE(heard.speech.size() == 1);
    CHECK(heard.speech[0].first == QStringLiteral("pin"));
    CHECK(heard.sounds[0].second == 1.0);
}

TEST_CASE("the rattle plays its sound and buzzes, and says nothing", "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);

    engine.cue(QStringLiteral("rattle"), QString());

    REQUIRE(heard.sounds.size() == 1);
    CHECK(heard.sounds[0].first == QStringLiteral("rattle"));
    CHECK(heard.sounds[0].second == 0.75);
    CHECK(heard.speech.empty());
    CHECK(engine.hapticsRequested() == 1);
    CHECK(heard.requests == 1);
}

TEST_CASE("a shake taps lightly while the box rocks, 8 a second at most", "[app][feedback]") {
    using sns::app::ShakeTaps;
    CHECK(ShakeTaps::gap * 8 >= std::chrono::seconds{1});

    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);

    // One tap at once, then one for each gap until the box is still.
    engine.cue(QStringLiteral("rattle"), QString());
    CHECK(engine.hapticsRequested() == 1);
    for (int i = 0; i < 10; ++i) {
        engine.shakeTaps().step();
    }
    CHECK(engine.hapticsRequested() == ShakeTaps::taps_in_a_shake);
    CHECK(heard.requests == ShakeTaps::taps_in_a_shake);
    CHECK(heard.sounds.size() == 1);  // the rattle itself is played once

    // Shakes that come one on another do not add up: the gap still holds.
    const int before = engine.hapticsRequested();
    engine.cue(QStringLiteral("rattle"), QString());
    engine.cue(QStringLiteral("rattle"), QString());
    engine.cue(QStringLiteral("rattle"), QString());
    CHECK(engine.hapticsRequested() == before + 1);
    engine.shakeTaps().step();
    CHECK(engine.hapticsRequested() == before + 2);
}

TEST_CASE("the taps of a shake end when the dice fall, the screen changes or Vibration goes off",
          "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);

    for (const char* ending : {"tile-landed", "screen"}) {
        INFO(ending);
        engine.cue(QStringLiteral("rattle"), QString());
        engine.shakeTaps().step();
        const int before = engine.hapticsRequested();
        engine.cue(QString::fromLatin1(ending), QString());
        engine.shakeTaps().step();
        engine.shakeTaps().step();
        CHECK(engine.hapticsRequested() == before);
    }

    // A word said during the shake does not end it.
    engine.cue(QStringLiteral("rattle"), QString());
    engine.cue(QStringLiteral("speak"), QStringLiteral("box"));
    int before = engine.hapticsRequested();
    engine.shakeTaps().step();
    CHECK(engine.hapticsRequested() == before + 1);

    before = engine.hapticsRequested();
    engine.setSettings(
        parent_settings(true, false, QStringLiteral("full"), QStringLiteral("full")));
    engine.shakeTaps().step();
    CHECK(engine.hapticsRequested() == before);
    engine.cue(QStringLiteral("rattle"), QString());
    engine.shakeTaps().step();
    CHECK(engine.hapticsRequested() == before);
}

TEST_CASE("the engine says whether the device can vibrate", "[app][feedback]") {
    // The tests run on a desktop, which cannot.
    const FeedbackEngine engine;
    CHECK_FALSE(engine.canVibrate());
}

TEST_CASE("a word's name is said as text for a picture, and not as a found word",
          "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);

    engine.cue(QStringLiteral("speak"), QStringLiteral("box"));

    CHECK(heard.sounds.empty());
    REQUIRE(heard.speech.size() == 1);
    CHECK(heard.speech[0].first == QStringLiteral("box"));
    CHECK(engine.utterances() == 1);
    CHECK(heard.requests == 1);
}

TEST_CASE("Sound it out set to word still says the word, and off does not", "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);

    engine.setSettings(
        parent_settings(true, false, QStringLiteral("full"), QStringLiteral("word")));
    engine.cue(QStringLiteral("word"), QStringLiteral("sat"));
    CHECK(heard.speech.size() == 1);

    engine.setSettings(parent_settings(true, false, QStringLiteral("full"), QStringLiteral("off")));
    engine.cue(QStringLiteral("word"), QStringLiteral("sat"));
    CHECK(heard.speech.size() == 1);  // no second utterance
    CHECK(heard.sounds.size() == 2);  // the cheer still plays
}

TEST_CASE("requests are reported once for each cue that asked for something, and for no other",
          "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);

    engine.cue(QStringLiteral("rattle"), QString());
    CHECK(heard.requests == 1);
    engine.cue(QStringLiteral("not-a-cue"), QString());
    CHECK(heard.requests == 1);

    // Everything silenced: the cue is understood and asks for nothing.
    engine.setSettings(parent_settings(false, false, QStringLiteral("off"), QStringLiteral("off")));
    engine.cue(QStringLiteral("rattle"), QString());
    engine.cue(QStringLiteral("word"), QStringLiteral("sat"));
    CHECK(heard.requests == 1);
    CHECK(heard.sounds.size() == 1);
}

TEST_CASE("a word with no letters is cheered but not said, and the counts agree",
          "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);

    engine.cue(QStringLiteral("word"), QString());

    CHECK(heard.sounds.size() == 1);
    CHECK(heard.speech.empty());
    // The engine's count is the voice's: nothing was said, so nothing is counted.
    CHECK(engine.utterances() == 0);
    CHECK(engine.speech().utterances() == 0);
}

TEST_CASE("the settings are reported once for each map that differs", "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);
    const QVariantMap quiet =
        parent_settings(true, true, QStringLiteral("quiet"), QStringLiteral("full"));

    engine.setSettings(quiet);
    CHECK(heard.settings == 1);
    engine.setSettings(quiet);
    CHECK(heard.settings == 1);
    engine.setSettings(parent_settings(true, true, QStringLiteral("full"), QStringLiteral("full")));
    CHECK(heard.settings == 2);
}

TEST_CASE("a damaged or missing value falls back to the library's default", "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);

    // The words are not ones the table has: full is what a cheer and a word get.
    QVariantMap damaged;
    damaged.insert(QStringLiteral("celebrationSounds"), QStringLiteral("bogus"));
    damaged.insert(QStringLiteral("soundItOut"), QStringLiteral("nonsense"));
    engine.setSettings(damaged);  // sound and vibration are missing: on
    engine.cue(QStringLiteral("word"), QStringLiteral("sat"));

    REQUIRE(heard.sounds.size() == 1);
    CHECK(heard.sounds[0].second == 1.0);
    CHECK(heard.speech.size() == 1);
    CHECK(engine.hapticsRequested() == 1);
}

// --- sounding a found word out ---------------------------------------------------

namespace {

// The engine over the demo phases' phase B ("ai" is its grapheme; PAIN is a word of
// it), told it is on the phonics board, with the sequence's waits in the test's hands.
struct SoundItOutRig {
    explicit SoundItOutRig(const QString& sound_it_out = QStringLiteral("full"),
                           const QString& board = QStringLiteral("phonics"))
        : phases(sns::app::demo::phases()) {
        engine.usePhase(phases.find("B"));
        listen(engine, heard);
        QVariantMap settings = parent_settings(true, false, QStringLiteral("full"), sound_it_out);
        settings.insert(QStringLiteral("board"), board);
        engine.setSettings(settings);
        engine.soundSequence().setScheduler(
            [this](std::chrono::milliseconds, std::function<void()> then) {
                waits.push_back(std::move(then));
            });
        QObject::connect(&engine.soundSequence(), &sns::app::SoundSequencePlayer::stepStarted,
                         &engine, [this](const QString& kind, int block) {
                             steps.push_back(kind + QStringLiteral(":") + QString::number(block));
                         });
    }

    sns::PhaseSet phases;
    FeedbackEngine engine;
    Heard heard;
    QStringList steps;
    std::vector<std::function<void()>> waits;
    std::vector<std::string> log;
};

}  // namespace

TEST_CASE("a found word of the phonics board is sounded out, then said",
          "[app][feedback][sequence]") {
    SoundItOutRig rig;

    rig.engine.cue(QStringLiteral("word"), QStringLiteral("pain"));

    // p, ai, n; the blend; the word; and the cheer that names "ai".
    CHECK(rig.steps == QStringList{"sound:0", "sound:1", "sound:2", "blend:0", "say:0", "cheer:0"});
    // No clip is recorded, so the sounds take no time and the word follows at once.
    REQUIRE(rig.heard.speech.size() == 1);
    CHECK(rig.heard.speech[0].first == QStringLiteral("pain"));
    CHECK(rig.engine.utterances() == 1);
    CHECK(rig.heard.requests == 1);
    CHECK(rig.waits.empty());
}

TEST_CASE("Sound it out set to the word only says the word and sounds nothing out",
          "[app][feedback][sequence]") {
    SoundItOutRig rig(QStringLiteral("word"));

    rig.engine.cue(QStringLiteral("word"), QStringLiteral("pain"));

    CHECK(rig.steps == QStringList{"say:0"});
    CHECK(rig.heard.speech.size() == 1);
}

TEST_CASE("a word the phase does not hold, the standard board and no phase say the word whole",
          "[app][feedback][sequence]") {
    {
        SoundItOutRig rig;
        rig.engine.cue(QStringLiteral("word"), QStringLiteral("cat"));  // not in phase B
        CHECK(rig.steps.isEmpty());
        CHECK(rig.heard.speech.size() == 1);
    }
    {
        SoundItOutRig rig(QStringLiteral("full"), QStringLiteral("standard"));
        rig.engine.cue(QStringLiteral("word"), QStringLiteral("pain"));
        CHECK(rig.steps.isEmpty());
        CHECK(rig.heard.speech.size() == 1);
    }
    {
        SoundItOutRig rig;
        rig.engine.usePhase(nullptr);
        rig.engine.cue(QStringLiteral("word"), QStringLiteral("pain"));
        CHECK(rig.steps.isEmpty());
        CHECK(rig.heard.speech.size() == 1);
    }
}

TEST_CASE("Sound it out off says and sounds nothing out", "[app][feedback][sequence]") {
    SoundItOutRig rig(QStringLiteral("off"));

    rig.engine.cue(QStringLiteral("word"), QStringLiteral("pain"));

    CHECK(rig.steps.isEmpty());
    CHECK(rig.heard.speech.empty());
    CHECK(rig.engine.utterances() == 0);
}

TEST_CASE("with clips the word waits for the sounds, and the next word stops them",
          "[app][feedback][sequence]") {
    SoundItOutRig rig;
    auto clips = std::make_unique<sns::app::test::FakeClips>(
        std::set<std::string>{"t3", "t4", "t5", "t6", "t7"}, rig.log);
    sns::app::test::FakeClips* fake = clips.get();
    rig.engine.soundSequence().setClipPlayer(std::move(clips));

    rig.engine.cue(QStringLiteral("word"), QStringLiteral("pain"));

    // The cue is accepted and the first sound is playing; the word is not said yet.
    CHECK(rig.heard.requests == 1);
    CHECK(fake->playing());
    CHECK(rig.heard.speech.empty());
    CHECK(rig.engine.utterances() == 0);

    // Every sound and the blend play, then the word.
    while (rig.engine.soundSequence().running()) {
        if (fake->playing()) {
            fake->end();
        } else {
            REQUIRE_FALSE(rig.waits.empty());
            auto next = std::move(rig.waits.front());
            rig.waits.erase(rig.waits.begin());
            next();
        }
    }
    REQUIRE(rig.heard.speech.size() == 1);
    CHECK(rig.heard.speech[0].first == QStringLiteral("pain"));

    // A second word found while the first's sounds are playing stops them, and the
    // first word is never said.
    rig.heard.speech.clear();
    rig.engine.cue(QStringLiteral("word"), QStringLiteral("saint"));
    REQUIRE(fake->playing());
    rig.engine.cue(QStringLiteral("word"), QStringLiteral("stain"));
    CHECK(std::ranges::count(rig.log, std::string{"stop"}) >= 1);
    while (rig.engine.soundSequence().running()) {
        if (fake->playing()) {
            fake->end();
        } else if (!rig.waits.empty()) {
            auto next = std::move(rig.waits.front());
            rig.waits.erase(rig.waits.begin());
            next();
        } else {
            break;
        }
    }
    REQUIRE(rig.heard.speech.size() == 1);
    CHECK(rig.heard.speech[0].first == QStringLiteral("stain"));
}

// --- Lagoon: takes, the climbing trace and the music bed -------------------------

namespace {

[[nodiscard]] QStringList names(const Heard& heard) {
    QStringList list;
    for (const auto& sound : heard.sounds) {
        list.append(sound.first);
    }
    return list;
}

}  // namespace

TEST_CASE("the notes of a trace climb, stay at the top, and start again after a find",
          "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);

    for (int i = 0; i < 9; ++i) {
        engine.cue(QStringLiteral("tile"), QStringLiteral("a"));
    }
    CHECK(names(heard) == QStringList{"letter", "letter-2", "letter-3", "letter-4", "letter-5",
                                      "letter-6", "letter-7", "letter-8", "letter-8"});

    heard.sounds.clear();
    engine.cue(QStringLiteral("word"), QStringLiteral("sat"));
    engine.cue(QStringLiteral("tile"), QStringLiteral("a"));
    CHECK(names(heard) == QStringList{"cheer", "letter"});
}

TEST_CASE("a trace cue puts the next note where the path now is, and plays nothing",
          "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);

    engine.cue(QStringLiteral("tile"), QStringLiteral("c"));
    engine.cue(QStringLiteral("trace"), QStringLiteral("1"));
    engine.cue(QStringLiteral("tile"), QStringLiteral("a"));
    engine.cue(QStringLiteral("tile"), QStringLiteral("t"));
    // Back one tile, then another joins: it takes the third note again.
    engine.cue(QStringLiteral("trace"), QStringLiteral("2"));
    engine.cue(QStringLiteral("tile"), QStringLiteral("p"));
    // Let go on something that is not a word.
    engine.cue(QStringLiteral("trace"), QStringLiteral("0"));
    engine.cue(QStringLiteral("tile"), QStringLiteral("s"));
    // A damaged length is the beginning, not a crash.
    engine.cue(QStringLiteral("trace"), QStringLiteral("-4"));
    engine.cue(QStringLiteral("tile"), QStringLiteral("s"));

    CHECK(names(heard) ==
          QStringList{"letter", "letter-2", "letter-3", "letter-3", "letter", "letter"});
}

TEST_CASE("a cue with several takes plays them in turn, and a new board starts the finds again",
          "[app][feedback]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);

    for (int i = 0; i < 4; ++i) {
        engine.cue(QStringLiteral("word"), QStringLiteral("sat"));
    }
    CHECK(names(heard) == QStringList{"cheer", "cheer-2", "cheer-3", "cheer"});

    heard.sounds.clear();
    engine.cue(QStringLiteral("word"), QStringLiteral("sat"));
    engine.cue(QStringLiteral("rattle"), QString());
    engine.cue(QStringLiteral("word"), QStringLiteral("sat"));
    engine.cue(QStringLiteral("cleared"), QString());
    engine.cue(QStringLiteral("cleared"), QString());
    CHECK(names(heard) == QStringList{"cheer-2", "rattle", "cheer", "cleared", "cleared-2"});
}

TEST_CASE("the music bed is off until Music is on, a screen wants it and Sound is on",
          "[app][feedback][music]") {
    using namespace std::chrono_literals;
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);
    std::vector<double> volumes;
    engine.soundEngine().setLoopOutput([&volumes](const QString& asset, double volume) {
        CHECK(asset == QStringLiteral("music-home"));
        volumes.push_back(volume);
    });
    CHECK_FALSE(engine.musicEnabled());

    engine.setMusicWanted(true);
    engine.musicBed().advance(1s);
    CHECK(volumes.empty());  // wanted, but the parent has not turned it on

    engine.setMusicEnabled(true);
    engine.musicBed().advance(1s);
    REQUIRE_FALSE(volumes.empty());
    CHECK(volumes.back() == 0.5);  // half way through the 2 s fade
    engine.musicBed().advance(1s);
    CHECK(volumes.back() == 1.0);
    CHECK(engine.soundsPlayed() == 0);  // the bed is not a cue

    // A board: it fades out quickly and stops.
    engine.setMusicWanted(false);
    engine.musicBed().advance(300ms);
    CHECK(volumes.back() > 0.0);
    CHECK(volumes.back() < 1.0);
    engine.musicBed().advance(300ms);
    CHECK(volumes.back() == 0.0);
    CHECK_FALSE(engine.musicBed().playing());

    // Home again, then the master switch goes off: silent at once.
    engine.setMusicWanted(true);
    engine.musicBed().advance(2s);
    engine.setSettings(
        parent_settings(false, true, QStringLiteral("full"), QStringLiteral("full")));
    CHECK(volumes.back() == 0.0);
    CHECK_FALSE(engine.musicBed().playing());
}

TEST_CASE("the engine follows the Music setting the parent area shows", "[app][feedback][music]") {
    using namespace std::chrono_literals;
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);
    double volume = 0.0;
    engine.soundEngine().setLoopOutput([&volume](const QString&, double v) { volume = v; });
    engine.setMusicWanted(true);
    int changes = 0;
    QObject::connect(&engine, &FeedbackEngine::musicEnabledChanged, &engine, [&] { ++changes; });

    QVariantMap settings =
        parent_settings(true, true, QStringLiteral("full"), QStringLiteral("full"));
    settings.insert(QStringLiteral("music"), true);
    engine.setSettings(settings);
    CHECK(engine.musicEnabled());
    engine.musicBed().advance(2s);
    CHECK(volume == 1.0);

    // A map that says nothing about it changes nothing.
    engine.setSettings(
        parent_settings(true, false, QStringLiteral("full"), QStringLiteral("full")));
    CHECK(engine.musicEnabled());

    settings.insert(QStringLiteral("music"), false);
    engine.setSettings(settings);
    CHECK_FALSE(engine.musicEnabled());
    engine.musicBed().advance(1s);
    CHECK(volume == 0.0);
    CHECK(changes == 2);
}

TEST_CASE("Music turned on in the parent area reaches the engine, and is on in the next run",
          "[app][feedback][music]") {
    const sns::app::test::TempDirectory directory;
    const auto file = directory.path() / "store.sns";
    // As Main.qml wires them: the engine is given the controller's settings, now
    // and whenever they change.
    const auto wire = [](sns::app::ParentController& controller, FeedbackEngine& engine) {
        engine.setSettings(controller.settings());
        QObject::connect(&controller, &sns::app::ParentController::settingsChanged, &engine,
                         [&controller, &engine] { engine.setSettings(controller.settings()); });
    };
    {
        sns::app::ParentController controller;
        controller.openStore(file);
        FeedbackEngine engine;
        wire(controller, engine);
        CHECK_FALSE(engine.musicEnabled());

        REQUIRE(controller.setSetting(QStringLiteral("music"), true));
        CHECK(engine.musicEnabled());
        REQUIRE(controller.setSetting(QStringLiteral("music"), false));
        CHECK_FALSE(engine.musicEnabled());
        REQUIRE(controller.setSetting(QStringLiteral("music"), true));
    }
    sns::app::ParentController next;
    next.openStore(file);
    FeedbackEngine engine;
    wire(next, engine);
    CHECK(engine.musicEnabled());
}

TEST_CASE("the music bed steps back under speech and fades away without a touch",
          "[app][feedback][music]") {
    using namespace std::chrono_literals;
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);
    double volume = 0.0;
    engine.soundEngine().setLoopOutput([&volume](const QString&, double v) { volume = v; });
    engine.setMusicEnabled(true);
    engine.setMusicWanted(true);
    engine.musicBed().advance(2s);
    REQUIRE(volume == 1.0);

    engine.cue(QStringLiteral("speak"), QStringLiteral("box"));
    CHECK(volume == sns::app::MusicBed::ducked);
    engine.musicBed().advance(2s);
    CHECK(volume == 1.0);

    // Three minutes with no touch.
    engine.musicBed().advance(3min);
    engine.musicBed().advance(1s);
    CHECK(volume == 0.0);
    CHECK_FALSE(engine.musicBed().playing());

    // A touch brings it back.
    engine.touched();
    engine.musicBed().advance(2s);
    CHECK(volume == 1.0);
}

// --- Pip's sentences --------------------------------------------------------------

TEST_CASE("a sentence of Pip's is said while Sound is on, whatever the other rows say",
          "[app][feedback][line]") {
    FeedbackEngine engine;
    Heard heard;
    listen(engine, heard);
    engine.setSettings(parent_settings(true, false, QStringLiteral("off"), QStringLiteral("off")));

    engine.cue(QStringLiteral("line"), QStringLiteral("You found an animal!"));
    engine.cue(QStringLiteral("line-now"), QStringLiteral("Choose one. Then shake!"));
    REQUIRE(heard.speech.size() == 2);
    CHECK(heard.speech[0].first == QStringLiteral("You found an animal!"));
    CHECK(heard.speech[1].first == QStringLiteral("Choose one. Then shake!"));
    CHECK(heard.sounds.empty());

    engine.setSettings(
        parent_settings(false, false, QStringLiteral("full"), QStringLiteral("full")));
    engine.cue(QStringLiteral("line"), QStringLiteral("You found an animal!"));
    engine.cue(QStringLiteral("line-now"), QStringLiteral("You found an animal!"));
    CHECK(heard.speech.size() == 2);
}

TEST_CASE("the engine tells of a change of the language Pip speaks", "[app][feedback][line]") {
    FeedbackEngine engine;
    int changes = 0;
    QObject::connect(&engine, &FeedbackEngine::languageChanged, &engine, [&changes] { ++changes; });
    CHECK(engine.language() == QStringLiteral("en"));
    engine.setLanguage(QStringLiteral("fr"));
    engine.setLanguage(QStringLiteral("fr"));
    CHECK(engine.language() == QStringLiteral("fr"));
    CHECK(changes == 1);
}

TEST_CASE("a word is said at once and a sentence waits its turn", "[app][feedback][line]") {
    using sns::app::SpeechQueue;
    using sns::app::SpeechVoice;
    const sns::app::Utterance word{QStringLiteral("cat"), 1.0, SpeechVoice::word};
    const auto line = [](const char* text) {
        return sns::app::Utterance{QString::fromLatin1(text), 1.0, SpeechVoice::line};
    };

    SpeechQueue queue;
    // Nothing is being said: both start.
    CHECK(queue.ask(word, false));
    CHECK(queue.ask(line("Hello!"), false));
    // The word is being said: the sentence waits, and only the latest of them.
    CHECK_FALSE(queue.ask(line("You found an animal!"), true));
    CHECK_FALSE(queue.ask(line("You found all 3 words!"), true));
    CHECK(queue.waiting());
    const auto next = queue.take();
    REQUIRE(next);
    CHECK(next->text == QStringLiteral("You found all 3 words!"));
    CHECK_FALSE(queue.take());
    // The next word is said over anything, and what waited is out of date.
    CHECK_FALSE(queue.ask(line("Hmm, not that one."), true));
    CHECK(queue.ask(word, true));
    CHECK_FALSE(queue.waiting());
}
