// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/goal_session.hpp"

#include <algorithm>
#include <utility>

#include "ascii.hpp"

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

    play.helped = helped_.contains(play.word);
    count(play.word, play.find == GoalFind::target);
    if (lit_ && lit_word_ == play.word) {
        dismiss_help();
    }
    play.cleared = cleared_;
    return play;
}

void GoalSession::count(const std::string& word, bool target) {
    found_.insert(word);
    if (target) {
        ++targets_found_;
        stuck_ = 0;
    } else {
        bonus_.push_back(word);
        ++stuck_;
    }
    cleared_ = is_goal_cleared(board_, found_);
}

void GoalSession::resume(std::span<const std::string> found, std::span<const std::string> helped) {
    const auto on_board = [this](const std::string& word) {
        const auto at = std::ranges::find(board_.words, ascii::upper(word), &FoundWord::word);
        return at == board_.words.end() ? std::string{} : at->word;
    };
    for (const std::string& each : found) {
        const std::string word = on_board(each);
        if (!word.empty() && !cleared_ && !found_.contains(word)) {
            count(word, std::ranges::contains(board_.targets, word, &GoalTarget::word));
        }
    }
    for (const std::string& each : helped) {
        helped_.insert(on_board(each));
    }
}

bool GoalSession::found(std::size_t target) const {
    return target < board_.targets.size() && found_.contains(board_.targets[target].word);
}

std::size_t GoalSession::targets_left() const noexcept {
    const std::size_t done = targets_found_ + rescued_.size();
    return done < board_.targets.size() ? board_.targets.size() - done : 0;
}

bool GoalSession::rescue_due() const noexcept {
    return !cleared_ && targets_left() == 1 && stuck_ >= rescue_after_bonus;
}

bool GoalSession::nudge_due() const noexcept {
    return !cleared_ && targets_left() > 0 && stuck_ > 0 && stuck_ % nudge_after_bonus == 0 &&
           !rescue_due();
}

std::optional<GoalRescue> GoalSession::rescue() {
    if (!rescue_due()) {
        return std::nullopt;
    }
    for (std::size_t slot = 0; slot < board_.targets.size(); ++slot) {
        const GoalTarget& target = board_.targets[slot];
        if (found_.contains(target.word)) {
            continue;
        }
        found_.insert(target.word);
        rescued_.push_back(slot);
        dismiss_help();
        cleared_ = is_goal_cleared(board_, found_);
        return GoalRescue{.target = slot, .word = target.word, .category = target.category};
    }
    return std::nullopt;
}

GoalHint GoalSession::light(const GoalClue& clue) {
    const GoalTarget& target = board_.targets[clue.target];
    lit_ = GoalHint{.target = clue.target,
                    .category = clue.category,
                    .letters = clue.letters,
                    .tiles = opening(target.path),
                    .path = target.path};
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
                    .tiles = opening(word->path),
                    .path = word->path};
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
