// SPDX-License-Identifier: GPL-3.0-or-later
#include "solo_game_setup.hpp"

#include <utility>

#include "sns/game_session.hpp"

namespace sns::app {
namespace {

// A path in a sentence, as UTF-8 whatever the platform's own encoding.
[[nodiscard]] std::string text_of(const std::filesystem::path& path) {
    const std::u8string utf8 = path.u8string();
    return std::string(reinterpret_cast<const char*>(utf8.data()), utf8.size());
}

}  // namespace

SoloGameSetup::SoloGameSetup(sns::Dictionary dictionary, sns::DiceSets dice, sns::PhaseSet phases,
                             std::string phase)
    : dictionary_(std::move(dictionary)),
      dice_(std::move(dice)),
      phases_(std::move(phases)),
      phase_(phases_.find(phase)) {}

SoloGameSetup::~SoloGameSetup() = default;

std::expected<std::unique_ptr<SoloGameSetup>, std::string> SoloGameSetup::open(
    const SoloGameOptions& options, sns::Store& store) {
    auto dictionary = sns::Dictionary::load_file(options.dictionary);
    if (!dictionary) {
        return std::unexpected("The word list " + text_of(options.dictionary) +
                               " could not be read (" + std::string(to_string(dictionary.error())) +
                               "). Start the program with --dictionary <file>.");
    }

    // The standard board's dice, for every size it is played at: a set that
    // will not load fails every session the same way, and here it can be said.
    auto dice = sns::DiceSets::load_directory(options.dice_directory);
    if (!dice) {
        return std::unexpected("The dice in " + text_of(options.dice_directory) +
                               " could not be read (" + std::string(to_string(dice.error())) +
                               "). They are the standard board's, 3x3.txt to 6x6.txt beside the "
                               "program.");
    }

    if (!options.phase_directory.empty()) {
        // The phases of the directory, and the one to play: the phonics board's
        // data, loaded only when the program was told where it is.
        auto loaded = sns::PhaseSet::load_directory(options.phase_directory, *dictionary);
        if (!loaded) {
            std::string message =
                "The phase files in " + text_of(options.phase_directory) + " could not be used:";
            for (const sns::DataProblem& problem : loaded.error()) {
                message += "\n  " + sns::to_string(problem);
            }
            return std::unexpected(std::move(message));
        }

        // The phase asked for, else the one the settings name. A settings phase this
        // directory does not hold (the files changed since the parent chose it) is
        // not a reason to stay out of the game: the first phase is played.
        std::string name = options.phase.empty() ? store.settings().phase : options.phase;
        const sns::PhaseIndex* index = loaded->find(name);
        if (index == nullptr && options.phase.empty() && !loaded->phases().empty()) {
            index = &loaded->phases().front();
            name = index->phase();
        }
        if (index == nullptr) {
            std::string message = "There is no phase " + name + " in " +
                                  text_of(options.phase_directory) + "; it has:";
            for (const sns::PhaseIndex& known : loaded->phases()) {
                message += " " + known.phase();
            }
            return std::unexpected(std::move(message));
        }

        // A phase that cannot make a board is a phase that cannot be played, and here
        // it can be said.
        sns::SessionOptions phonics;
        phonics.mode = sns::BoardMode::phonics;
        const auto trial =
            sns::GameSession::create({.dictionary = *dictionary, .phase = index}, phonics);
        if (!trial) {
            return std::unexpected("Phase " + name + " cannot be played: " +
                                   std::string(to_string(trial.error())) + ".");
        }

        return std::unique_ptr<SoloGameSetup>(
            new SoloGameSetup(*std::move(dictionary), *std::move(dice), *std::move(loaded), name));
    }

    // No phase directory: an empty phase set, which is what the standard board
    // and the parent area see. An empty build has nothing to check, so this only
    // fails if the word list itself cannot be used.
    auto empty = sns::PhaseSet::build({}, {}, *dictionary);
    if (!empty) {
        return std::unexpected("The word list " + text_of(options.dictionary) + " cannot be used.");
    }
    return std::unique_ptr<SoloGameSetup>(
        new SoloGameSetup(*std::move(dictionary), *std::move(dice), *std::move(empty), {}));
}

void SoloGameSetup::applyBlockList(const std::unordered_set<std::string>& blocked) {
    counted_ = dictionary_.without(blocked);
}

}  // namespace sns::app
