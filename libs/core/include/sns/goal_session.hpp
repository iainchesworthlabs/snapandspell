// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstddef>
#include <optional>
#include <span>
#include <string>
#include <vector>

#include "sns/game_rules.hpp"
#include "sns/goal_board.hpp"

// One goal-word board being played (the author, 2026-12-11; docs/design/game.md,
// "Goal-word boards"): the targets and which are found, the bonus words, the
// help, and whether the board is cleared. The board is made before this
// (sns/goal_board.hpp); what a traced path is, and when the board is cleared,
// are decided there and not again here.
//
// A target earns a jewel and a bonus word earns a star and no jewel. A word is
// counted once.
//
// A child who finds real words and cannot find the one asked for is not left
// stuck (the author, 2026-12-12; docs/design/game.md, "Never stuck"). The session
// counts the bonus words found since the last target: at nudge_after_bonus, and
// at each multiple of it, the application brings the help to the child, and once
// rescue_after_bonus is reached with one target left, rescue() fills it. The
// application decides whether the parent's help setting allows either; the
// session only says when each is due.
//
// Like GameSession it holds no Qt, reads no clock and keeps nothing between
// runs: the store of goal-word progress is sns/goal_store.hpp, and of the board in
// play sns/play_store.hpp.

namespace sns {

// Bonus words found since the last target before the help is brought to the
// child, and before the last slot is filled for her.
inline constexpr std::size_t nudge_after_bonus = 3;
inline constexpr std::size_t rescue_after_bonus = 6;

// What one traced path did.
struct GoalPlay {
    GoalFind find = GoalFind::not_a_word;

    // The word the path spells, upper-case; empty for not_a_word.
    std::string word;

    // The slot, an index into GoalBoard::targets, when the word is a target.
    std::optional<std::size_t> target;

    // A new find whose word the help had been shown for.
    bool helped = false;

    // This trace cleared the board.
    bool cleared = false;
};

// The help that is showing: the clue and the tiles to light.
struct GoalHint {
    // The slot it is about; nullopt on an Open board, which has no slots.
    std::optional<std::size_t> target;
    std::optional<Category> category;  // nullopt: "a 3-letter word"
    std::size_t letters = 0;
    // The first two tiles of one way to trace the word. The screens light the
    // first, and the second only when the parent allows two letters.
    std::vector<Position> tiles;
    // Every tile of that way to trace the word, for the last rung of the help
    // when one slot is left.
    std::vector<Position> path;
};

// A slot filled for the child (GoalSession::rescue).
struct GoalRescue {
    std::size_t target = 0;  // the slot, an index into GoalBoard::targets
    std::string word;        // upper-case
    std::optional<Category> category;
};

class GoalSession {
public:
    // The sources must outlive the session.
    GoalSession(const GoalSources& sources, GoalBoard board);

    [[nodiscard]] const GoalBoard& board() const noexcept { return board_; }

    // A traced path. Once the board is cleared nothing more is counted, and the
    // answer is not_a_word.
    [[nodiscard]] GoalPlay trace(std::span<const Position> path);

    // Whether the word of a slot has been found. False for no such slot.
    [[nodiscard]] bool found(std::size_t target) const;
    [[nodiscard]] std::size_t targets_found() const noexcept { return targets_found_; }

    // The targets still to find, rescued ones not counted among them.
    [[nodiscard]] std::size_t targets_left() const noexcept;

    // The bonus words found since the last target.
    [[nodiscard]] std::size_t stuck() const noexcept { return stuck_; }

    // Call after a bonus word is found. True when the help should be brought to
    // the child: stuck() is a multiple of nudge_after_bonus, a target is left and
    // rescue() is not yet due.
    [[nodiscard]] bool nudge_due() const noexcept;

    // True when one target is left and stuck() has reached rescue_after_bonus.
    [[nodiscard]] bool rescue_due() const noexcept;

    // Fills the last slot, which clears the board. Nullopt unless rescue_due().
    // The word is not found: it earns no jewel and is not counted in
    // targets_found(), and the caller must keep it out of what the child has
    // found.
    [[nodiscard]] std::optional<GoalRescue> rescue();

    // The slots filled by rescue(), in order.
    [[nodiscard]] std::span<const std::size_t> rescued() const noexcept { return rescued_; }

    // The bonus words, upper-case, in the order found.
    [[nodiscard]] std::span<const std::string> bonus_words() const noexcept { return bonus_; }

    // Every word found, upper-case, in the order found: what resume() takes.
    [[nodiscard]] std::span<const std::string> found_words() const noexcept {
        return found_.in_order();
    }
    // The words the help has been shown for, found or not.
    [[nodiscard]] std::span<const std::string> helped_words() const noexcept {
        return helped_.in_order();
    }

    // Takes a new session on to where another on the same board was left: the
    // words found, in the order found, and those the help had been shown for, in
    // any case. A word that is not on the board is passed over. No help is showing.
    void resume(std::span<const std::string> found, std::span<const std::string> helped);

    // What the board has earned: a jewel a target, a star a bonus word.
    [[nodiscard]] std::size_t jewels() const noexcept { return targets_found_; }
    [[nodiscard]] std::size_t stars() const noexcept { return bonus_.size(); }

    // Every target is found (is_goal_cleared).
    [[nodiscard]] bool cleared() const noexcept { return cleared_; }

    // The help for the next word: the one already showing while its word is
    // unfound, else next_goal_clue's. On an Open board, the start of the word
    // the start-tile help would choose. Nullopt when no word is left.
    [[nodiscard]] std::optional<GoalHint> help();

    // The help for one slot, for a child who asks about it. Nullopt, and the
    // help showing is left as it was, for no such slot or a found one.
    [[nodiscard]] std::optional<GoalHint> help(std::size_t target);

    // The help showing: gone once its word is found, or dismissed.
    [[nodiscard]] const std::optional<GoalHint>& lit() const noexcept { return lit_; }
    void dismiss_help() noexcept {
        lit_.reset();
        lit_word_.clear();
    }

private:
    // A word not found before, counted.
    void count(const std::string& word, bool target);
    [[nodiscard]] GoalHint light(const GoalClue& clue);

    GoalSources sources_;
    GoalBoard board_;
    FoundWords found_;
    std::vector<std::string> bonus_;
    std::size_t targets_found_ = 0;
    std::size_t stuck_ = 0;
    std::vector<std::size_t> rescued_;
    bool cleared_ = false;
    std::optional<GoalHint> lit_;
    std::string lit_word_;
    FoundWords helped_;  // the words help has been shown for
};

}  // namespace sns
