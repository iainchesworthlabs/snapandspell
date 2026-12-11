// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/goal_board.hpp"

#include <algorithm>
#include <array>
#include <compare>
#include <limits>
#include <utility>

#include "ascii.hpp"
#include "draw.hpp"
#include "planter.hpp"
#include "sns/deal.hpp"
#include "sns/profiling.hpp"

namespace sns {
namespace {

using detail::Draw;
using detail::Grid;
using detail::Planter;

// Plantings tried for a board. Each costs one solve.
constexpr std::size_t plantings = 8;

// Letters never used to fill a tile (a target may still hold one). They spell so
// little that choosing the cleanest letter would put them all over the board.
constexpr std::string_view never_filled = "JQXZ";

// A filler letter is good enough when it adds no more than this many unlisted
// words above the cleanest, which leaves the common letters, vowels among them,
// a chance.
constexpr std::size_t filler_slack = 1;

// Boards made before giving up on one without a blocked word. Each starts from
// the seed after the last.
constexpr std::size_t clean_attempts = 20;

// Words offered to one planting before it settles for the targets it has, so
// that a full board does not try the whole list. A count, not a time, so it is
// the same on every machine.
constexpr std::size_t words_offered = 120;

// A word that may be a target, as the planter writes it: one character a tile,
// the Qu tile written as Q.
struct Candidate {
    std::string word;   // upper-case
    std::string tiles;  // upper-case, QU folded to Q
    std::optional<Category> category;
};

// The tiles of a word, or nullopt for a word with a Q that no U follows, which
// the dice have no tile for.
[[nodiscard]] std::optional<std::string> tiles_of(std::string_view word) {
    std::string tiles;
    for (std::size_t i = 0; i < word.size(); ++i) {
        tiles += word[i];
        if (word[i] == 'Q') {
            if (i + 1 == word.size() || word[i + 1] != 'U') {
                return std::nullopt;
            }
            ++i;
        }
    }
    return tiles;
}

// The grid as a board's text. A tile that holds nothing yet is written QQQ,
// which no word contains, so it adds no word to a solve.
[[nodiscard]] std::string board_text(const Grid& grid) {
    std::string text;
    for (std::size_t i = 0; i < grid.cells.size(); ++i) {
        if (i > 0) {
            text += i % grid.size == 0 ? '/' : ' ';
        }
        const char cell = grid.cells[i];
        if (cell == '\0') {
            text += "QQQ";
        } else if (cell == 'Q') {
            text += "QU";
        } else {
            text += cell;
        }
    }
    return text;
}

// The words on a grid that count against it. Ordered so that the smaller is the
// better grid: any blocked word is worse than any number of unlisted ones.
struct Unwanted {
    std::size_t blocked = 0;   // on the block list
    std::size_t unlisted = 0;  // on no children's list, and not blocked

    friend constexpr auto operator<=>(const Unwanted&, const Unwanted&) = default;
};

[[nodiscard]] Unwanted unwanted_words(const Grid& grid, const GoalSources& sources) {
    const auto board = Board::parse(board_text(grid));
    if (!board) {
        return {std::numeric_limits<std::size_t>::max(), 0};
    }
    Unwanted count;
    for (const FoundWord& found : solve(*board, sources.dictionary)) {
        if (sources.lexicon.is_blocked(found.word)) {
            ++count.blocked;
        } else if (!sources.lexicon.contains(found.word)) {
            ++count.unlisted;
        }
    }
    return count;
}

// Whether a blocked word of the dictionary is spelled inside `word` (lower
// case), forwards or backwards. The tiles that spell the word then spell the
// blocked one too, so no board with this target could be clean.
[[nodiscard]] bool spells_blocked(const std::string& word, const GoalSources& sources) {
    const std::string backwards(word.rbegin(), word.rend());
    return std::ranges::any_of(sources.lexicon.blocked(), [&](const std::string& blocked) {
        return blocked.size() >= min_word_letters && sources.dictionary.contains(blocked) &&
               (word.contains(blocked) || backwards.contains(blocked));
    });
}

struct Planting {
    Grid grid;
    std::vector<std::size_t> targets;  // into the candidates
    Unwanted unwanted;
};

// Fewer blocked words, then more targets, then fewer unlisted words.
[[nodiscard]] bool better(const Planting& a, const Planting& b) {
    if (a.unwanted.blocked != b.unwanted.blocked) {
        return a.unwanted.blocked < b.unwanted.blocked;
    }
    if (a.targets.size() != b.targets.size()) {
        return a.targets.size() > b.targets.size();
    }
    return a.unwanted.unlisted < b.unwanted.unlisted;
}

// The order the words are offered to the planter: those not played lately,
// shuffled, then the others, shuffled. Drawn once for a board, so that the
// plantings compared differ in where the words lie and the comparison does not
// favour the words that happen to spell little else.
[[nodiscard]] std::vector<std::size_t> offering_order(const std::vector<Candidate>& candidates,
                                                      const RecentTargets& recent, Draw& draw) {
    std::vector<std::size_t> order;
    std::vector<std::size_t> lately;
    for (std::size_t i = 0; i < candidates.size(); ++i) {
        (recent.contains(candidates[i].word) ? lately : order).push_back(i);
    }
    draw.shuffle(std::span(order));
    draw.shuffle(std::span(lately));
    order.insert(order.end(), lately.begin(), lately.end());
    return order;
}

[[nodiscard]] Planting plant_targets(const std::vector<Candidate>& candidates,
                                     const std::vector<std::size_t>& order, std::size_t size,
                                     std::size_t wanted, Draw& draw) {
    Planting planting;
    planting.grid.size = size;
    planting.grid.cells.assign(size * size, '\0');
    Planter planter(planting.grid, draw, 0);
    const std::size_t offered = std::min(order.size(), words_offered);
    for (std::size_t i = 0; i < offered && planting.targets.size() < wanted; ++i) {
        // Two targets of which one is inside the other (HIGH, THIGH) are one
        // find asked for twice.
        const std::string& word = candidates[order[i]].word;
        const bool nested = std::ranges::any_of(planting.targets, [&](std::size_t chosen) {
            const std::string& other = candidates[chosen].word;
            return word.contains(other) || other.contains(word);
        });
        if (!nested && planter.plant(candidates[order[i]].tiles)) {
            planting.targets.push_back(order[i]);
        }
    }
    return planting;
}

// How likely each letter is to fill a tile: the faces of the dice that show it,
// the Qu face counted as Q.
[[nodiscard]] std::array<std::size_t, 26> letter_weights(const DiceSet& dice) {
    std::array<std::size_t, 26> weights{};
    for (std::size_t die = 0; die < dice.size(); ++die) {
        for (const std::string& face : dice.die(die)) {
            ++weights[static_cast<std::size_t>(face.front() - 'A')];
        }
    }
    return weights;
}

// Fills the tiles the targets left, one at a time in a random order, each with
// one of the letters that add the fewest unlisted words, or nearly, and no
// blocked word. False when every letter for a tile would spell a blocked word.
[[nodiscard]] bool fill(Grid& grid, const GoalSources& sources, const DiceSet& dice, Draw& draw) {
    const std::array<std::size_t, 26> weights = letter_weights(dice);
    std::vector<std::size_t> open;
    for (std::size_t i = 0; i < grid.cells.size(); ++i) {
        if (grid.cells[i] == '\0') {
            open.push_back(i);
        }
    }
    draw.shuffle(std::span(open));

    for (const std::size_t cell : open) {
        // What each letter would leave on the board.
        std::vector<std::pair<char, Unwanted>> trials;
        for (char letter = 'A'; letter <= 'Z'; ++letter) {
            if (weights[static_cast<std::size_t>(letter - 'A')] == 0 ||
                never_filled.contains(letter)) {
                continue;
            }
            grid.cells[cell] = letter;
            trials.emplace_back(letter, unwanted_words(grid, sources));
        }
        // Dice with no face but the letters never filled with: an E will do.
        grid.cells[cell] = 'E';
        if (trials.empty()) {
            continue;
        }

        const Unwanted fewest =
            std::ranges::min(trials, {}, &std::pair<char, Unwanted>::second).second;
        if (fewest.blocked > 0) {
            return false;
        }
        const auto good = [&](const Unwanted& count) {
            return count.blocked == 0 && count.unlisted <= fewest.unlisted + filler_slack;
        };

        std::size_t total = 0;
        for (const auto& [letter, count] : trials) {
            if (good(count)) {
                total += weights[static_cast<std::size_t>(letter - 'A')];
            }
        }
        std::size_t pick = draw.below(total);
        for (const auto& [letter, count] : trials) {
            if (!good(count)) {
                continue;
            }
            const std::size_t weight = weights[static_cast<std::size_t>(letter - 'A')];
            if (pick < weight) {
                grid.cells[cell] = letter;
                break;
            }
            pick -= weight;
        }
    }
    return true;
}

// One try at a Starter or Explorer board from a seed. Nullopt when it could not
// be made without a blocked word.
[[nodiscard]] std::optional<GoalBoard> try_board(const GoalSources& sources, const DiceSet& dice,
                                                 const std::vector<Candidate>& candidates,
                                                 const RecentTargets& recent, std::size_t size,
                                                 Level level, std::uint32_t seed) {
    Draw draw(seed);
    const std::size_t wanted = target_count(level, size);
    const std::vector<std::size_t> order = offering_order(candidates, recent, draw);
    std::optional<Planting> best;
    for (std::size_t i = 0; i < plantings; ++i) {
        Planting planting = plant_targets(candidates, order, size, wanted, draw);
        planting.unwanted = unwanted_words(planting.grid, sources);
        if (!best || better(planting, *best)) {
            best = std::move(planting);
        }
    }
    // A candidate fits an empty board, so every planting holds at least one.
    if (!best || best->targets.empty() || best->unwanted.blocked > 0 ||
        !fill(best->grid, sources, dice, draw)) {
        return std::nullopt;
    }
    auto board = Board::parse(board_text(best->grid));
    if (!board) {
        return std::nullopt;
    }

    std::vector<FoundWord> words = viable_words(*board, WordSets::standard(sources.dictionary));
    if (std::ranges::any_of(words, [&](const FoundWord& found) {
            return sources.lexicon.is_blocked(found.word);
        })) {
        return std::nullopt;
    }
    std::vector<GoalTarget> targets;
    for (const std::size_t index : best->targets) {
        const Candidate& candidate = candidates[index];
        const auto found = std::ranges::find(words, candidate.word, &FoundWord::word);
        // A planted word is on the board, so the solver finds it.
        if (found != words.end()) {
            targets.push_back({candidate.word, found->path, candidate.category});
        }
    }
    std::ranges::sort(targets, [](const GoalTarget& a, const GoalTarget& b) {
        return a.word.size() != b.word.size() ? a.word.size() < b.word.size() : a.word < b.word;
    });
    return GoalBoard{*std::move(board), level, std::move(targets), std::move(words)};
}

[[nodiscard]] GoalClue clue_for(const GoalBoard& board, std::size_t target) {
    const GoalTarget& goal = board.targets[target];
    return {.target = target,
            .category = goal.category,
            .letters = goal.word.size(),
            .start = goal.path.front()};
}

}  // namespace

std::string_view to_string(GoalError error) noexcept {
    switch (error) {
        case GoalError::bad_size:
            return "a goal board is 3 to 6 tiles each way";
        case GoalError::no_target_words:
            return "no word of the lists can be a target on this board";
        case GoalError::bad_board:
            return "the dice could not make a board";
        case GoalError::no_clean_board:
            return "no board without a blocked word could be made";
    }
    return "unknown goal board error";
}

std::string_view to_string(GoalFind find) noexcept {
    switch (find) {
        case GoalFind::target:
            return "target";
        case GoalFind::bonus:
            return "bonus";
        case GoalFind::already_found:
            return "already_found";
        case GoalFind::not_a_word:
            return "not_a_word";
    }
    return "unknown";
}

std::expected<GoalBoard, GoalError> make_goal_board(const GoalSources& sources, std::size_t size,
                                                    Level level, std::uint32_t seed,
                                                    const RecentTargets& recent) {
    auto zone = profiling::zone<"board.goal">();

    const DiceSet* const dice = sources.dice.find(size);
    if (size < smallest_goal_size || size > largest_goal_size || dice == nullptr) {
        return std::unexpected(GoalError::bad_size);
    }
    const WordSets standard = WordSets::standard(sources.dictionary);

    if (level == Level::open) {
        auto dealt = deal_standard_board(*dice, standard, seed);
        if (!dealt) {
            return std::unexpected(GoalError::bad_board);
        }
        return GoalBoard{std::move(dealt->board), level, {}, std::move(dealt->viable)};
    }

    std::vector<Candidate> candidates;
    for (const LexiconWord& entry : sources.lexicon.words()) {
        if (!may_be_target(level, entry) || !sources.dictionary.contains(entry.word) ||
            spells_blocked(entry.word, sources)) {
            continue;
        }
        std::string word = ascii::upper(entry.word);
        auto tiles = tiles_of(word);
        if (!tiles || tiles->size() > size * size) {
            continue;
        }
        std::optional<Category> category;
        if (!entry.categories.empty()) {
            category = entry.categories.front();
        }
        candidates.push_back({std::move(word), *std::move(tiles), category});
    }
    if (candidates.empty()) {
        return std::unexpected(GoalError::no_target_words);
    }

    for (std::size_t attempt = 0; attempt < clean_attempts; ++attempt) {
        if (auto board = try_board(sources, *dice, candidates, recent, size, level, seed)) {
            zone.Value(board->targets.size());
            return *std::move(board);
        }
        seed = next_deal_seed(seed);
    }
    return std::unexpected(GoalError::no_clean_board);
}

GoalTrace classify_goal_path(const GoalBoard& board, std::span<const Position> path,
                             const GoalSources& sources, const FoundWords& found) {
    Classification traced =
        classify_path(board.board, path, WordSets::standard(sources.dictionary));
    GoalTrace result;
    result.fault = traced.fault;
    if (traced.state != WordState::viable ||
        (board.level != Level::open && sources.lexicon.is_blocked(traced.word))) {
        return result;
    }
    result.word = std::move(traced.word);
    const auto goal = std::ranges::find(board.targets, result.word, &GoalTarget::word);
    if (goal != board.targets.end()) {
        result.target = static_cast<std::size_t>(goal - board.targets.begin());
    }
    if (found.contains(result.word)) {
        result.find = GoalFind::already_found;
    } else {
        result.find = result.target ? GoalFind::target : GoalFind::bonus;
    }
    return result;
}

bool is_goal_cleared(const GoalBoard& board, const FoundWords& found) {
    if (board.targets.empty()) {
        return is_cleared(board.words, found);
    }
    return std::ranges::all_of(
        board.targets, [&](const GoalTarget& target) { return found.contains(target.word); });
}

std::optional<GoalClue> goal_clue(const GoalBoard& board, std::size_t target,
                                  const FoundWords& found) {
    if (target >= board.targets.size() || found.contains(board.targets[target].word) ||
        board.targets[target].path.empty()) {
        return std::nullopt;
    }
    return clue_for(board, target);
}

std::optional<GoalClue> next_goal_clue(const GoalBoard& board, const FoundWords& found) {
    std::vector<FoundWord> goals;
    goals.reserve(board.targets.size());
    for (const GoalTarget& target : board.targets) {
        goals.push_back({target.word, target.path, 0});
    }
    const auto help = start_tile_help(goals, found);
    if (!help) {
        return std::nullopt;
    }
    const auto goal = std::ranges::find(board.targets, help->word, &GoalTarget::word);
    return clue_for(board, static_cast<std::size_t>(goal - board.targets.begin()));
}

}  // namespace sns
