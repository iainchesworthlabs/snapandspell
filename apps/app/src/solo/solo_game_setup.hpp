// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstdint>
#include <expected>
#include <filesystem>
#include <memory>
#include <optional>
#include <string>
#include <unordered_set>
#include <vector>

#include "sns/dice_sets.hpp"
#include "sns/dictionary.hpp"
#include "sns/phase_data.hpp"
#include "sns/store.hpp"

// What the games are made from, loaded and owned in one place for the program's
// whole run: the English word list always, the dice of the standard board, and
// the phases of a data directory when the program was told where one is. Goal-word
// boards (GoalContext), the Family Assistant's rounds, the parent area's Sounds
// card and the feedback engine all read it, and it outlives them. Qt-free; the
// program supplies the paths.
//
// The repository has no phase to load (the files are written and reviewed by a
// person qualified to do it, docs/design/phonics.md), and a phase given by
// `--phase-directory` is reported as test data unless every file in it carries a
// complete review header. Free play, the one game that played a phase as a board,
// was removed on 2026-12-12; the phases are still read for the dashboard's Sounds
// card and for sounding a found word out.

namespace sns::app {

struct SoloGameOptions {
    // The directory of phase-<x>.graphemes.txt and phase-<x>.words.txt files.
    // Empty for the standard board alone, which is the default.
    std::filesystem::path phase_directory;
    // The phase to play ("A"); empty for the one in the store's settings.
    std::string phase;
    // The English word list: the standard board plays every word of it, and the
    // session tells a real word from a string of letters with it.
    std::filesystem::path dictionary;
    // The directory of the standard board's dice, 3x3.txt to 6x6.txt.
    std::filesystem::path dice_directory;
    // The seed of the run's boards; a random one when not given. A fixed seed
    // makes a run repeat, which a test, a screenshot and the smoke run want.
    std::optional<std::uint32_t> seed;
};

class SoloGameSetup {
public:
    // Loads everything the game needs, or says in a sentence why it cannot: the
    // dictionary or the dice cannot be read, the phase files cannot be read
    // (every problem of the files is listed), the phase asked for is not in
    // them, or it cannot make a board. `store` is the program's own, read for the
    // phase the parent chose.
    [[nodiscard]] static std::expected<std::unique_ptr<SoloGameSetup>, std::string> open(
        const SoloGameOptions& options, sns::Store& store);

    SoloGameSetup(const SoloGameSetup&) = delete;
    SoloGameSetup& operator=(const SoloGameSetup&) = delete;
    ~SoloGameSetup();

    // The phase to sound words out in; null when no phase directory was given.
    [[nodiscard]] const sns::PhaseIndex* phase() const noexcept { return phase_; }
    // The English word list every game is played against.
    [[nodiscard]] const sns::Dictionary& dictionary() const noexcept { return dictionary_; }
    // The block list (the words of data/lexicon/blocked.txt) applied to every game made from
    // now on: a blocked word is still a real word, and no longer counts, is named, read, saved
    // or rewarded (the owner's decision of 2026-12-12). Call it before any game is made.
    void applyBlockList(const std::unordered_set<std::string>& blocked);
    // The words that count: the dictionary without the block list.
    [[nodiscard]] const sns::Dictionary& counted() const noexcept {
        return counted_ ? *counted_ : dictionary_;
    }
    // The standard board's dice, which a goal-word board is made with too.
    [[nodiscard]] const sns::DiceSets& dice() const noexcept { return dice_; }
    // Every phase of the directory, which the parent area chooses among. Empty
    // when no phase directory was given.
    [[nodiscard]] const sns::PhaseSet& phases() const noexcept { return phases_; }
    // Every phase file carried a complete review; otherwise the files are test
    // data. True when no phase directory was given (there is no file to check).
    [[nodiscard]] bool reviewed() const noexcept {
        return phases_.phases().empty() || phases_.reviewed();
    }
    [[nodiscard]] const std::vector<std::string>& unreviewed_files() const noexcept {
        return phases_.unreviewed_files();
    }

private:
    SoloGameSetup(sns::Dictionary dictionary, sns::DiceSets dice, sns::PhaseSet phases,
                  std::string phase);

    sns::Dictionary dictionary_;
    std::optional<sns::Dictionary> counted_;
    sns::DiceSets dice_;
    sns::PhaseSet phases_;
    const sns::PhaseIndex* phase_;
};

}  // namespace sns::app
