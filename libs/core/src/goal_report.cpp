// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/goal_report.hpp"

#include <algorithm>
#include <array>
#include <functional>
#include <map>
#include <string_view>

namespace sns {

namespace {

inline constexpr std::array<std::string_view, 3> letter_pairs = {"ch", "sh", "th"};

[[nodiscard]] bool in_week(Day day, Day week_first) noexcept {
    return day >= week_first && day < week_first + 7;
}

// The earliest word of one kind (a length or a family).
struct Earliest {
    std::string_view word;
    Day day = 0;
};

// Keeps the earlier of two words, and of one day's the first alphabetically.
template <typename Key, typename Order>
void meet(std::map<Key, Earliest, Order>& kinds, const Key& kind, std::string_view word, Day day) {
    const auto [at, added] = kinds.try_emplace(kind, Earliest{.word = word, .day = day});
    if (added) {
        return;
    }
    Earliest& held = at->second;
    if (day < held.day || (day == held.day && word < held.word)) {
        held = {.word = word, .day = day};
    }
}

// The words of one kind found this week: how many, and the one to name.
struct Group {
    std::size_t count = 0;
    const GoalWord* latest = nullptr;

    // The words come in alphabetical order, so the first of a day's is kept.
    void add(const GoalWord& word) noexcept {
        ++count;
        if (latest == nullptr || word.last_day > latest->last_day) {
            latest = &word;
        }
    }
};

}  // namespace

std::vector<GoalFirst> goal_firsts(const GoalData& data, std::span<const VaultWord> vault,
                                   const Lexicon& lexicon, Day week_first) {
    std::vector<GoalFirst> firsts;
    if (data.words.size() >= max_goal_words || vault.size() >= max_vault_words) {
        return firsts;
    }

    std::map<std::size_t, Earliest, std::greater<>> lengths;  // the longest first
    std::map<Category, Earliest, std::less<>> families;
    const auto meet_length = [&](std::string_view word, Day day) {
        if (word.size() >= fewest_first_letters && !lexicon.is_blocked(word)) {
            meet(lengths, word.size(), word, day);
        }
    };
    for (const VaultWord& word : vault) {
        meet_length(word.word, word.first_day);
    }
    for (const GoalWord& word : data.words) {
        meet_length(word.word, word.first_day);
        if (word.as_goal == 0) {
            continue;
        }
        if (const auto family = category_of(word.word, lexicon)) {
            meet(families, *family, word.word, word.first_day);
        }
    }

    for (const auto& [letters, first] : lengths) {
        if (in_week(first.day, week_first)) {
            firsts.push_back({.category = std::nullopt, .word = std::string(first.word)});
        }
    }
    for (const Category category : categories) {
        const auto at = families.find(category);
        if (at != families.end() && in_week(at->second.day, week_first)) {
            firsts.push_back({.category = category, .word = std::string(at->second.word)});
        }
    }
    if (firsts.size() > max_goal_firsts) {
        firsts.resize(max_goal_firsts);
    }
    return firsts;
}

GoalIdeas goal_ideas(const GoalData& data, const Lexicon& lexicon, Day week_first) {
    std::array<Group, categories.size()> families;
    std::array<Group, letter_pairs.size()> pairs;
    Group helped_only;
    for (const GoalWord& word : data.words) {
        if (word.as_goal == 0 || !in_week(word.last_day, week_first)) {
            continue;
        }
        if (const auto family = category_of(word.word, lexicon)) {
            const auto at = std::ranges::find(categories, *family);
            families[static_cast<std::size_t>(at - categories.begin())].add(word);
        }
        for (std::size_t i = 0; i < letter_pairs.size(); ++i) {
            if (word.word.starts_with(letter_pairs[i])) {
                pairs[i].add(word);
            }
        }
        // A word also found as a bonus word was found with no help.
        if (word.helped >= word.as_goal && word.as_bonus == 0) {
            helped_only.add(word);
        }
    }

    GoalIdeas ideas;
    // max_element keeps the first of equals: the order of `categories` and of the pairs.
    const auto family = std::ranges::max_element(families, {}, &Group::count);
    if (family->latest != nullptr) {
        ideas.family =
            FamilyIdea{.category = categories[static_cast<std::size_t>(family - families.begin())],
                       .word = family->latest->word};
    }
    const auto pair = std::ranges::max_element(pairs, {}, &Group::count);
    if (pair->latest != nullptr) {
        ideas.letters = LettersIdea{
            .letters = std::string(letter_pairs[static_cast<std::size_t>(pair - pairs.begin())]),
            .word = pair->latest->word};
    }
    if (helped_only.latest != nullptr) {
        ideas.spell = helped_only.latest->word;
    }
    return ideas;
}

}  // namespace sns
