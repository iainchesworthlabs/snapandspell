// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstddef>
#include <cstdint>
#include <expected>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>

#include "sns/board.hpp"
#include "sns/dice_sets.hpp"
#include "sns/dictionary.hpp"
#include "sns/game_rules.hpp"
#include "sns/level.hpp"
#include "sns/lexicon.hpp"
#include "sns/path.hpp"
#include "sns/seeding.hpp"
#include "sns/solver.hpp"

// Goal-word boards (the author, 2026-12-11; docs/design/game.md): a Solo Play
// board made around a few target words from the children's lists, which the
// child sees as empty slots. Any other dictionary word on the board is a bonus,
// never a mistake, and the board is cleared when every target is found.
//
// A board is made in two steps. Target words, none inside another, are planted
// as paths of touching tiles, sharing a tile where their letters agree; the same
// words are offered to several plantings and the one that holds the most
// targets, then the fewest dictionary words that are on no children's list
// ("unlisted" words), is kept. Then the tiles left over are filled one at a
// time, each with a letter that adds the fewest unlisted words or one more than
// that, chosen as often as it is a face of the standard dice; J, Q, X and Z are
// never filler.
//
// No board of any level holds a word of the block list
// (data/lexicon/blocked.txt): a word with one inside it, either way round, is
// never a target, a filler letter that would spell one is passed over, and a
// board that still has one is thrown away and made again from the next seed.
// The unlisted words are only made fewer, not kept out.
//
// Everything is a pure function of the sources, the size, the level, the recent
// targets and the seed, drawn as the phonics board's seeding draws, so a seed is
// the same board on every compiler.
//
// At Level::open there are no targets: the board is deal_standard_board's for
// the seed (or for the next seed, while it spells a blocked word), and it is
// cleared as the standard board is, when every word on it is found. The block
// list applies here as at the other levels (the owner's decision of 2026-12-12).

namespace sns {

// What a board is made from. Nothing is copied: all three must outlive the call.
struct GoalSources {
    const Dictionary& dictionary;  // every real word
    const Lexicon& lexicon;        // the children's lists
    const DiceSets& dice;          // the standard board's dice
};

struct GoalTarget {
    std::string word;            // upper-case
    std::vector<Position> path;  // one way to trace it: the solver's first

    // The category that names it in a clue, or nullopt for a word of the
    // early-reader tier that is in none.
    std::optional<Category> category;
};

struct GoalBoard {
    Board board;
    Level level = Level::starter;

    // The slots, shortest first, then alphabetically. At starter and explorer
    // there are target_count(level, size) of them, or fewer when the words would
    // not all fit, and at least one. At open there are none.
    std::vector<GoalTarget> targets;

    // Every dictionary word of three letters or more on the board, as
    // viable_words reports them: the targets and the bonus words.
    std::vector<FoundWord> words;
};

enum class GoalError {
    bad_size,         // not smallest_goal_size to largest_goal_size
    no_target_words,  // no word of the lexicon and the dictionary can be a target here
    bad_board,        // the dice could not make an open board
    no_clean_board,   // every board tried held a blocked word
};

[[nodiscard]] std::string_view to_string(GoalError error) noexcept;

// A board of `size` by `size` for the level. `recent` holds the targets of the
// last few boards, which are used again only when there are not enough others;
// the caller records each board it plays.
[[nodiscard]] std::expected<GoalBoard, GoalError> make_goal_board(const GoalSources& sources,
                                                                  std::size_t size, Level level,
                                                                  std::uint32_t seed,
                                                                  const RecentTargets& recent = {});

// The goal board of a board that is already there: a real box of letter dice
// that a grown-up has confirmed. Nothing is planted or filled; the targets are
// words of the lexicon that happen to be on it, chosen by this rule:
//
//   1. A target is a word that may_be_target at the level and side, is on the board, and
//      spells no blocked word, either way round.
//   2. Shorter words come first; of those as long as each other, the words that
//      are in a family (DOG before DIG: it can be pictured and clued), then the
//      early-reader words, then in alphabetical order.
//   3. They are taken in that order, passing over a word that holds, or is held
//      in, one already taken, up to target_count(level, side), where side is
//      the board's shorter side held to the sizes of a goal board.
//
// A board with fewer has fewer slots, and one with none has no targets: it is
// then played for its words alone, and cleared when every one is found. At
// Level::open there are never targets. At every level a blocked word is
// not among `words`, so the help cannot lead to one. The slots are in
// make_goal_board's order.
[[nodiscard]] GoalBoard goal_board_on(const GoalSources& sources, Board board, Level level);

// make_goal_board a piece at a time, for a caller that may not hold its thread
// for as long as a whole board takes: the web build has one thread, and a
// thread making a board has to be able to stop. Each step() does a small piece
// (at most a few solves of the board), and the board made by stepping to the
// end is the one make_goal_board makes from the same arguments.
class GoalBoardMaker {
public:
    // The sources must outlive the maker; `recent` is copied.
    GoalBoardMaker(const GoalSources& sources, std::size_t size, Level level, std::uint32_t seed,
                   const RecentTargets& recent = {});
    GoalBoardMaker(const GoalBoardMaker&) = delete;
    GoalBoardMaker& operator=(const GoalBoardMaker&) = delete;
    GoalBoardMaker(GoalBoardMaker&&) noexcept;
    GoalBoardMaker& operator=(GoalBoardMaker&&) noexcept;
    ~GoalBoardMaker();

    // One piece of the work. True once the board is made, or cannot be; calling
    // it again does nothing.
    [[nodiscard]] bool step();

    // The board, or why there is none. Steps to the end first if need be, and
    // hands the result over: call it once.
    [[nodiscard]] std::expected<GoalBoard, GoalError> take();

private:
    struct Work;
    std::unique_ptr<Work> work_;
};

// ---------------------------------------------------------------------------
// What a traced path is

enum class GoalFind {
    target,         // a target not found before: its slot fills
    bonus,          // another dictionary word, not found before
    already_found,  // a target or a bonus word found before on this board
    not_a_word,     // anything else: two letters, a path that is not a path, and a
                    // blocked word
};

[[nodiscard]] std::string_view to_string(GoalFind find) noexcept;

struct GoalTrace {
    GoalFind find = GoalFind::not_a_word;

    // The word the path spells, upper-case; empty for not_a_word.
    std::string word;

    // The slot, an index into GoalBoard::targets, when the word is a target
    // (find is target or already_found).
    std::optional<std::size_t> target;

    // Set when the path itself was refused by validate_path.
    std::optional<PathError> fault;
};

// Classifies a traced path. `found` is the words found so far on this board; it
// is only read, so the caller inserts the word of a target or a bonus. A blocked
// word is never a bonus at any level, and is not handed back;
// no board made here holds one, so this is for a board from anywhere else.
[[nodiscard]] GoalTrace classify_goal_path(const GoalBoard& board, std::span<const Position> path,
                                           const GoalSources& sources, const FoundWords& found);

// Every target has been found; bonus words do not matter. A board with no
// targets (open) is cleared as is_cleared says: every word on it is found.
[[nodiscard]] bool is_goal_cleared(const GoalBoard& board, const FoundWords& found);

// ---------------------------------------------------------------------------
// The clue

// The help for a target not yet found: what the application words as "a
// 3-letter animal", with the tile to light. Never the word.
struct GoalClue {
    std::size_t target = 0;            // the slot, an index into GoalBoard::targets
    std::optional<Category> category;  // nullopt: "a 3-letter word"
    std::size_t letters = 0;           // a Qu tile counted as two
    Position start;                    // the first tile of one way to trace it
};

// The clue for one slot, for a child who asks about it. Nullopt when there is no
// such slot or its word is found.
[[nodiscard]] std::optional<GoalClue> goal_clue(const GoalBoard& board, std::size_t target,
                                                const FoundWords& found);

// The clue for the target the start-tile help would choose among those left
// (sns/game_rules.hpp, start_tile_help), so the same press gives the same
// answer. Nullopt once every target is found, and on a board with none.
[[nodiscard]] std::optional<GoalClue> next_goal_clue(const GoalBoard& board,
                                                     const FoundWords& found);

}  // namespace sns
