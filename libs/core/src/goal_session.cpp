// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/goal_session.hpp"

#include <algorithm>
#include <utility>

namespace sns {
namespace {

// The first two tiles of a path, or as many as it has.
[[nodiscard]] std::vector<Position> opening(const std::vector<Position>& path) {
    return {path.begin(),
            path.begin() + static_cast<std::ptrdiff_t>(std::min<std::size_t>(path.size(), 2))};
}

}  // namespace

GoalSession::GoalSession(const GoalSources& sources, GoalBoard board)
    : sources_(sources), board_(std::move(board)) {}

GoalPlay GoalSession::trace(std::span<const Position> path) {
    GoalPlay play;
    if (cleared_) {
        return play;
    }
    GoalTrace traced = classify_goal_path(board_, path, sources_, found_);
    play.find = traced.find;
    play.word = std::move(traced.word);
    play.target = traced.target;
    if (play.find != GoalFind::target && play.find != GoalFind::bonus) {
        return play;
    }

    found_.insert(play.word);
    play.helped = helped_.contains(play.word);
    if (play.find == GoalFind::target) {
        ++targets_found_;
    } else {
        bonus_.push_back(play.word);
    }
    if (lit_ && lit_word_ == play.word) {
        dismiss_help();
    }
    cleared_ = is_goal_cleared(board_, found_);
    play.cleared = cleared_;
    return play;
}

bool GoalSession::found(std::size_t target) const {
    return target < board_.targets.size() && found_.contains(board_.targets[target].word);
}

GoalHint GoalSession::light(const GoalClue& clue) {
    const GoalTarget& target = board_.targets[clue.target];
    lit_ = GoalHint{.target = clue.target,
                    .category = clue.category,
                    .letters = clue.letters,
                    .tiles = opening(target.path)};
    lit_word_ = target.word;
    helped_.insert(lit_word_);
    return *lit_;
}

std::optional<GoalHint> GoalSession::help() {
    if (cleared_) {
        return std::nullopt;
    }
    // Finding a word puts its help away, so help showing is for a word still
    // to find: the same press gives the same answer.
    if (lit_) {
        return lit_;
    }
    if (const auto clue = next_goal_clue(board_, found_)) {
        return light(*clue);
    }
    if (!board_.targets.empty()) {
        return std::nullopt;
    }
    const auto start = start_tile_help(board_.words, found_);
    if (!start) {
        return std::nullopt;
    }
    const auto word = std::ranges::find(board_.words, start->word, &FoundWord::word);
    if (word == board_.words.end()) {
        return std::nullopt;
    }
    lit_ = GoalHint{.target = std::nullopt,
                    .category = std::nullopt,
                    .letters = word->word.size(),
                    .tiles = opening(word->path)};
    lit_word_ = word->word;
    helped_.insert(lit_word_);
    return lit_;
}

std::optional<GoalHint> GoalSession::help(std::size_t target) {
    if (cleared_) {
        return std::nullopt;
    }
    const auto clue = goal_clue(board_, target, found_);
    if (!clue) {
        return std::nullopt;
    }
    return light(*clue);
}

}  // namespace sns
