// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/feedback.hpp"

#include <array>
#include <utility>

#include "sns/profiling.hpp"

namespace sns {
namespace {

// The takes of each cue's sound: the stems of the files in assets/sounds (the
// engine adds the directory and ".wav"). tools/design/make_sounds.py makes them.
constexpr std::array<std::string_view, 2> tap_takes = {"tap", "tap-2"};
constexpr std::array<std::string_view, 3> rattle_takes = {"rattle", "rattle-2", "rattle-3"};
// G4 A4 B4 D5 E5 G5 A5 B5: the note climbs as the word grows.
constexpr std::array<std::string_view, 8> tile_takes = {
    "letter", "letter-2", "letter-3", "letter-4", "letter-5", "letter-6", "letter-7", "letter-8"};
constexpr std::array<std::string_view, 4> landed_takes = {"land", "land-2", "land-3", "land-4"};
constexpr std::array<std::string_view, 3> cheer_takes = {"cheer", "cheer-2", "cheer-3"};
constexpr std::array<std::string_view, 1> tick_takes = {"tick"};
constexpr std::array<std::string_view, 1> chime_takes = {"chime"};
constexpr std::array<std::string_view, 2> cleared_takes = {"cleared", "cleared-2"};
constexpr std::array<std::string_view, 1> jewel_takes = {"jewel"};
constexpr std::array<std::string_view, 2> bonus_takes = {"bonus", "bonus-2"};
constexpr std::array<std::string_view, 1> hint_takes = {"hint"};
constexpr std::array<std::string_view, 3> pip_takes = {"pip", "pip-2", "pip-3"};
constexpr std::array<std::string_view, 1> already_takes = {"already"};
constexpr std::array<std::string_view, 1> not_a_word_takes = {"not-a-word"};
constexpr std::array<std::string_view, 1> screen_takes = {"screen"};

struct CueName {
    FeedbackCue cue;
    std::string_view name;
};

constexpr std::array<CueName, 18> cue_names = {{
    {FeedbackCue::speak, "speak"},
    {FeedbackCue::tap, "tap"},
    {FeedbackCue::rattle, "rattle"},
    {FeedbackCue::tile, "tile"},
    {FeedbackCue::tile_landed, "tile-landed"},
    {FeedbackCue::word, "word"},
    {FeedbackCue::tick, "tick"},
    {FeedbackCue::chime, "chime"},
    {FeedbackCue::cleared, "cleared"},
    {FeedbackCue::jewel, "jewel"},
    {FeedbackCue::bonus, "bonus"},
    {FeedbackCue::hint, "hint"},
    {FeedbackCue::pip, "pip"},
    {FeedbackCue::already, "already"},
    {FeedbackCue::not_a_word, "not-a-word"},
    {FeedbackCue::screen, "screen"},
    {FeedbackCue::line, "line"},
    {FeedbackCue::line_now, "line-now"},
}};

// A celebration asset's share of the master volume.
[[nodiscard]] double celebration_volume(const FeedbackSettings& settings) noexcept {
    return settings.celebration_sounds == CelebrationSounds::quiet ? quiet_volume : 1.0;
}

void play(CuePlan& plan, std::span<const std::string_view> takes) noexcept {
    plan.sound = true;
    plan.asset = takes.front();
    plan.takes = takes;
}

// A short sound the master switch alone governs.
void play_at(CuePlan& plan, bool audible, std::span<const std::string_view> takes,
             double volume) noexcept {
    if (audible) {
        play(plan, takes);
        plan.volume = volume;
    }
}

// A celebration: the master switch, and Celebration sounds off or quiet.
void celebrate(CuePlan& plan, const FeedbackSettings& settings,
               std::span<const std::string_view> takes) noexcept {
    plan.volume = celebration_volume(settings);
    if (settings.sound && settings.celebration_sounds != CelebrationSounds::off) {
        play(plan, takes);
    }
}

}  // namespace

std::string_view to_string(FeedbackCue cue) noexcept {
    for (const CueName& entry : cue_names) {
        if (entry.cue == cue) {
            return entry.name;
        }
    }
    return "speak";
}

std::optional<FeedbackCue> feedback_cue_from_string(std::string_view name) noexcept {
    for (const CueName& entry : cue_names) {
        if (entry.name == name) {
            return entry.cue;
        }
    }
    return std::nullopt;
}

CuePlan plan_cue(FeedbackCue cue, std::string_view detail, const FeedbackSettings& settings) {
    auto zone = profiling::zone<"feedback.plan">();

    CuePlan plan;
    const bool audible = settings.sound;

    switch (cue) {
        case FeedbackCue::speak:
            // A picture's or a found word's name: the platform's voice, never a
            // short asset (there is no recording of every word).
            plan.speak_text = audible && !detail.empty();
            return plan;

        case FeedbackCue::line:
        case FeedbackCue::line_now:
            plan.speak_line = audible && !detail.empty();
            return plan;

        case FeedbackCue::tap:
            play_at(plan, audible, tap_takes, 0.5);
            return plan;

        case FeedbackCue::rattle:
            play_at(plan, audible, rattle_takes, 0.75);
            plan.haptic = HapticCue::light;
            break;

        case FeedbackCue::tile:
            // The letter's phoneme is a recorded clip the reviewer owns; until
            // it exists this is a marimba note for the join.
            play_at(plan, audible, tile_takes, 0.8);
            plan.haptic = HapticCue::light;
            break;

        case FeedbackCue::tile_landed:
            play_at(plan, audible, landed_takes, 0.55);
            break;

        case FeedbackCue::word:
        case FeedbackCue::bonus:
            // The whole word through the voice, governed by Sound it out; the
            // flourish, governed by Celebration sounds. Both are lowered by quiet.
            celebrate(plan, settings,
                      cue == FeedbackCue::word ? std::span<const std::string_view>(cheer_takes)
                                               : std::span<const std::string_view>(bonus_takes));
            if (audible && settings.sound_it_out != SoundItOut::off && !detail.empty()) {
                plan.speak_word = true;
                plan.speak_sequence = settings.sound_it_out == SoundItOut::full;
            }
            plan.haptic = HapticCue::medium;
            break;

        case FeedbackCue::tick:
            // A real word that is not today's: a soft neutral sound, no word.
            play_at(plan, audible, tick_takes, 0.45);
            break;

        case FeedbackCue::chime:
            celebrate(plan, settings, chime_takes);
            plan.haptic = HapticCue::medium;
            break;

        case FeedbackCue::cleared:
            celebrate(plan, settings, cleared_takes);
            plan.haptic = HapticCue::double_tap;
            break;

        case FeedbackCue::jewel:
            // The word that earned it has already tapped the hand.
            celebrate(plan, settings, jewel_takes);
            break;

        case FeedbackCue::hint:
            play_at(plan, audible, hint_takes, 0.7);
            break;

        case FeedbackCue::pip:
            play_at(plan, audible, pip_takes, 0.7);
            break;

        case FeedbackCue::already:
            play_at(plan, audible, already_takes, 0.5);
            break;

        case FeedbackCue::not_a_word:
            play_at(plan, audible, not_a_word_takes, 0.4);
            break;

        case FeedbackCue::screen:
            play_at(plan, audible, screen_takes, 0.4);
            break;
    }

    if (!settings.vibration) {
        plan.haptic = HapticCue::none;
    }
    return plan;
}

}  // namespace sns
