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

// The same for an Open board, which is a roll of the dice and nothing keeps a
// blocked word out of it: about seven 6x6 rolls in eight hold one, so twenty
// would leave one deal in seventeen with no board.
constexpr std::size_t clean_open_attempts = 250;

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
        // The dictionary last: it is the dear one, and few words get that far.
        return blocked.size() >= min_word_letters &&
               (word.contains(blocked) || backwards.contains(blocked)) &&
               sources.dictionary.contains(blocked);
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

// Two targets of which one is inside the other (HIGH, THIGH) are one find asked
// for twice.
[[nodiscard]] bool nests(std::string_view a, std::string_view b) {
    return a.contains(b) || b.contains(a);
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
        const std::string& word = candidates[order[i]].word;
        const bool nested = std::ranges::any_of(planting.targets, [&](std::size_t chosen) {
            return nests(word, candidates[chosen].word);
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

// The order of the slots: shortest first, then alphabetically.
void order_slots(std::vector<GoalTarget>& targets) {
    std::ranges::sort(targets, [](const GoalTarget& a, const GoalTarget& b) {
        return a.word.size() != b.word.size() ? a.word.size() < b.word.size() : a.word < b.word;
    });
}

// The board and its targets from a filled grid. Nullopt when it holds a blocked
// word.
[[nodiscard]] std::optional<GoalBoard> finish_board(const GoalSources& sources,
                                                    const std::vector<Candidate>& candidates,
                                                    const Planting& planting, Level level) {
    auto board = Board::parse(board_text(planting.grid));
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
    for (const std::size_t index : planting.targets) {
        const Candidate& candidate = candidates[index];
        const auto found = std::ranges::find(words, candidate.word, &FoundWord::word);
        // A planted word is on the board, so the solver finds it.
        if (found != words.end()) {
            targets.push_back({candidate.word, found->path, candidate.category});
        }
    }
    order_slots(targets);
    return GoalBoard{*std::move(board), level, std::move(targets), std::move(words)};
}

// The words of the lists that may be a target on a board of this size and level.
[[nodiscard]] std::vector<Candidate> target_candidates(const GoalSources& sources, std::size_t size,
                                                       Level level) {
    std::vector<Candidate> candidates;
    for (const LexiconWord& entry : sources.lexicon.words()) {
        if (!may_be_target(level, size, entry) || !sources.dictionary.contains(entry.word) ||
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
    return candidates;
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

// Where the making of a board has got to. A Starter or Explorer board is the
// candidates, then for each attempt: the plantings one at a time, the filler one
// letter tried at a time, and the finished board. The draws are made in the same
// order however the steps are spread, so a seed is one board.
struct GoalBoardMaker::Work {
    enum class Stage { prepare, plant, fill, finish, done };

    GoalSources sources;
    std::size_t size;
    Level level;
    std::uint32_t seed;
    RecentTargets recent;

    Work(const GoalSources& from, std::size_t side, Level at_level, std::uint32_t first_seed,
         RecentTargets played)
        : sources(from), size(side), level(at_level), seed(first_seed), recent(std::move(played)) {}

    Stage stage = Stage::prepare;
    std::expected<GoalBoard, GoalError> result = std::unexpected(GoalError::no_clean_board);

    const DiceSet* dice = nullptr;
    std::vector<Candidate> candidates;
    std::size_t attempt = 0;

    // The attempt in hand. start_attempt() seeds the draws.
    Draw draw{0};
    std::vector<std::size_t> order;
    std::size_t planted = 0;
    Planting best;  // of the `planted` so far; empty while that is 0

    // The filler: the tiles still open, the one being filled, the next letter to
    // try in it and what each tried so far would leave on the board.
    std::array<std::size_t, 26> weights{};
    std::vector<std::size_t> open;
    std::size_t at = 0;
    char letter = 'A';
    std::vector<std::pair<char, Unwanted>> trials;

    void prepare();
    void plant();
    void fill();
    void finish();
    void start_attempt();
    void next_attempt();
    void done(std::expected<GoalBoard, GoalError> outcome) {
        result = std::move(outcome);
        stage = Stage::done;
    }
};

void GoalBoardMaker::Work::prepare() {
    dice = sources.dice.find(size);
    if (size < smallest_goal_size || size > largest_goal_size || dice == nullptr) {
        done(std::unexpected(GoalError::bad_size));
        return;
    }

    if (level == Level::open) {
        // The standard board of the seed, or of the next seed when it spells a blocked word
        // (the block list applies at every level), up to clean_open_attempts boards.
        for (std::size_t tried = 0; tried < clean_open_attempts;
             ++tried, seed = next_deal_seed(seed)) {
            auto dealt = deal_standard_board(*dice, WordSets::standard(sources.dictionary), seed);
            if (!dealt) {
                done(std::unexpected(GoalError::bad_board));
                return;
            }
            if (std::ranges::none_of(dealt->viable, [&](const FoundWord& found) {
                    return sources.lexicon.is_blocked(found.word);
                })) {
                done(GoalBoard{std::move(dealt->board), level, {}, std::move(dealt->viable)});
                return;
            }
        }
        done(std::unexpected(GoalError::no_clean_board));
        return;
    }

    candidates = target_candidates(sources, size, level);
    if (candidates.empty()) {
        done(std::unexpected(GoalError::no_target_words));
        return;
    }
    weights = letter_weights(*dice);
    start_attempt();
}

void GoalBoardMaker::Work::start_attempt() {
    draw = Draw(seed);
    order = offering_order(candidates, recent, draw);
    planted = 0;
    best = Planting{};
    stage = Stage::plant;
}

void GoalBoardMaker::Work::next_attempt() {
    if (++attempt >= clean_attempts) {
        done(std::unexpected(GoalError::no_clean_board));
        return;
    }
    seed = next_deal_seed(seed);
    start_attempt();
}

// One planting. After the last, the tiles the best of them left are put in the
// order they are to be filled.
void GoalBoardMaker::Work::plant() {
    Planting planting = plant_targets(candidates, order, size, target_count(level, size), draw);
    planting.unwanted = unwanted_words(planting.grid, sources);
    if (planted == 0 || better(planting, best)) {
        best = std::move(planting);
    }
    if (++planted < plantings) {
        return;
    }
    // A candidate fits an empty board, so every planting holds at least one.
    if (best.targets.empty() || best.unwanted.blocked > 0) {
        next_attempt();
        return;
    }
    open.clear();
    for (std::size_t i = 0; i < best.grid.cells.size(); ++i) {
        if (best.grid.cells[i] == '\0') {
            open.push_back(i);
        }
    }
    draw.shuffle(std::span(open));
    at = 0;
    letter = 'A';
    trials.clear();
    stage = Stage::fill;
}

// The tiles the targets left are filled one at a time in a random order, each
// with one of the letters that add the fewest unlisted words, or nearly, and no
// blocked word. One step tries one letter in one tile.
void GoalBoardMaker::Work::fill() {
    if (at >= open.size()) {
        stage = Stage::finish;
        return;
    }
    Grid& grid = best.grid;
    const std::size_t cell = open[at];
    while (letter <= 'Z' && (weights[static_cast<std::size_t>(letter - 'A')] == 0 ||
                             never_filled.contains(letter))) {
        ++letter;
    }
    if (letter <= 'Z') {
        // What this letter would leave on the board.
        grid.cells[cell] = letter;
        trials.emplace_back(letter, unwanted_words(grid, sources));
        grid.cells[cell] = '\0';
        ++letter;
        return;
    }

    // Every letter has been tried. Dice with no face but the letters never
    // filled with: an E will do.
    grid.cells[cell] = 'E';
    if (!trials.empty()) {
        const Unwanted fewest =
            std::ranges::min(trials, {}, &std::pair<char, Unwanted>::second).second;
        if (fewest.blocked > 0) {
            // Every letter for this tile would spell a blocked word.
            next_attempt();
            return;
        }
        const auto good = [&](const Unwanted& count) {
            return count.blocked == 0 && count.unlisted <= fewest.unlisted + filler_slack;
        };

        std::size_t total = 0;
        for (const auto& [tried, count] : trials) {
            if (good(count)) {
                total += weights[static_cast<std::size_t>(tried - 'A')];
            }
        }
        std::size_t pick = draw.below(total);
        for (const auto& [tried, count] : trials) {
            if (!good(count)) {
                continue;
            }
            const std::size_t weight = weights[static_cast<std::size_t>(tried - 'A')];
            if (pick < weight) {
                grid.cells[cell] = tried;
                break;
            }
            pick -= weight;
        }
    }
    ++at;
    letter = 'A';
    trials.clear();
}

void GoalBoardMaker::Work::finish() {
    if (auto board = finish_board(sources, candidates, best, level)) {
        done(*std::move(board));
        return;
    }
    next_attempt();
}

GoalBoardMaker::GoalBoardMaker(const GoalSources& sources, std::size_t size, Level level,
                               std::uint32_t seed, const RecentTargets& recent)
    : work_(std::make_unique<Work>(sources, size, level, seed, recent)) {}

GoalBoardMaker::GoalBoardMaker(GoalBoardMaker&&) noexcept = default;
GoalBoardMaker& GoalBoardMaker::operator=(GoalBoardMaker&&) noexcept = default;
GoalBoardMaker::~GoalBoardMaker() = default;

bool GoalBoardMaker::step() {
    switch (work_->stage) {
        case Work::Stage::prepare:
            work_->prepare();
            break;
        case Work::Stage::plant:
            work_->plant();
            break;
        case Work::Stage::fill:
            work_->fill();
            break;
        case Work::Stage::finish:
            work_->finish();
            break;
        case Work::Stage::done:
            break;
    }
    return work_->stage == Work::Stage::done;
}

std::expected<GoalBoard, GoalError> GoalBoardMaker::take() {
    while (!step()) {
    }
    return std::move(work_->result);
}

std::expected<GoalBoard, GoalError> make_goal_board(const GoalSources& sources, std::size_t size,
                                                    Level level, std::uint32_t seed,
                                                    const RecentTargets& recent) {
    auto zone = profiling::zone<"board.goal">();
    auto board = GoalBoardMaker(sources, size, level, seed, recent).take();
    if (board) {
        zone.Value(board->targets.size());
    }
    return board;
}

GoalBoard goal_board_on(const GoalSources& sources, Board board, Level level) {
    std::vector<FoundWord> words = viable_words(board, WordSets::standard(sources.dictionary));
    std::erase_if(words,
                  [&](const FoundWord& found) { return sources.lexicon.is_blocked(found.word); });
    if (level == Level::open) {
        return {std::move(board), level, {}, std::move(words)};
    }

    // The words of the lists that are on this board, best first.
    struct Held {
        const FoundWord* found;
        bool core;
        std::optional<Category> category;
    };
    // The board's shorter side, held to the sizes of a goal board: it says how long the words may
    // be and how many are asked for.
    const std::size_t side =
        std::clamp(std::min(board.rows(), board.columns()), smallest_goal_size, largest_goal_size);
    std::vector<Held> held;
    for (const LexiconWord& entry : sources.lexicon.words()) {
        if (!may_be_target(level, side, entry) || spells_blocked(entry.word, sources)) {
            continue;
        }
        const auto found = std::ranges::find(words, ascii::upper(entry.word), &FoundWord::word);
        if (found == words.end()) {
            continue;
        }
        std::optional<Category> category;
        if (!entry.categories.empty()) {
            category = entry.categories.front();
        }
        held.push_back({&*found, entry.core, category});
    }
    std::ranges::sort(held, [](const Held& a, const Held& b) {
        if (a.found->word.size() != b.found->word.size()) {
            return a.found->word.size() < b.found->word.size();
        }
        if (a.category.has_value() != b.category.has_value()) {
            return a.category.has_value();
        }
        if (a.core != b.core) {
            return a.core;
        }
        return a.found->word < b.found->word;
    });

    const std::size_t wanted = target_count(level, side);
    std::vector<GoalTarget> targets;
    for (const Held& word : held) {
        if (targets.size() >= wanted) {
            break;
        }
        if (std::ranges::none_of(targets, [&](const GoalTarget& taken) {
                return nests(word.found->word, taken.word);
            })) {
            targets.push_back({word.found->word, word.found->path, word.category});
        }
    }
    order_slots(targets);
    return {std::move(board), level, std::move(targets), std::move(words)};
}

GoalTrace classify_goal_path(const GoalBoard& board, std::span<const Position> path,
                             const GoalSources& sources, const FoundWords& found) {
    Classification traced =
        classify_path(board.board, path, WordSets::standard(sources.dictionary));
    GoalTrace result;
    result.fault = traced.fault;
    if (traced.state != WordState::viable || sources.lexicon.is_blocked(traced.word)) {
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
