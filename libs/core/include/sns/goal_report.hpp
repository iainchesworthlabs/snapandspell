// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstddef>
#include <optional>
#include <span>
#include <string>
#include <vector>

#include "sns/calendar.hpp"
#include "sns/goal_store.hpp"
#include "sns/lexicon.hpp"
#include "sns/store.hpp"

// What the parent dashboard adds to the week of goal-word play
// (docs/design/dashboard.md, "Firsts and ideas"): the firsts of the week, such
// as the first word with five letters, and ideas for a parent and a child to do
// together, chosen from the words found this week.
//
// Both are worked out from the words the stores already keep and the day each
// was found; nothing is saved for them. Like sns/dashboard.hpp this computes and
// does not word: the sentences are LagoonParentWording.qml's. Neither says
// anything of a week without play, or of what was not found.

namespace sns {

// A word with this many letters or more can be a first: three letters is the
// shortest word there is to find, so a first one says nothing.
inline constexpr std::size_t fewest_first_letters = 4;

// The most firsts shown for a week. In a player's first week nearly every find
// is the first of something.
inline constexpr std::size_t max_goal_firsts = 3;

struct GoalFirst {
    // The family it is the first goal word of; nullopt for the first word with
    // so many letters.
    std::optional<Category> category;
    std::string word;  // lower case; its size is the number of letters

    friend bool operator==(const GoalFirst&, const GoalFirst&) = default;
};

// The firsts of the week that starts on `week_first`: the first word of each
// length, the longest first, and then the first goal word of each family, in the
// order of `categories`. At most max_goal_firsts.
//
// A length counts every word found, on a goal-word board or a real one (`vault`,
// StoreData::vault). A list that is full has dropped its oldest words, so it can
// no longer tell what is a first, and there are then none. A word on the block
// list is never named.
[[nodiscard]] std::vector<GoalFirst> goal_firsts(const GoalData& data,
                                                 std::span<const VaultWord> vault,
                                                 const Lexicon& lexicon, Day week_first);

struct FamilyIdea {
    Category category = Category::animals;
    std::string word;

    friend bool operator==(const FamilyIdea&, const FamilyIdea&) = default;
};

struct LettersIdea {
    std::string letters;  // "ch", "sh" or "th"
    std::string word;     // starts with them

    friend bool operator==(const LettersIdea&, const LettersIdea&) = default;
};

// Each part is empty when no goal word found this week gives rise to it.
struct GoalIdeas {
    // The family with the most goal words found this week.
    std::optional<FamilyIdea> family;
    // The two letters most of this week's goal words start with.
    std::optional<LettersIdea> letters;
    // A word found this week that has only been found with the help shown.
    std::string spell;

    friend bool operator==(const GoalIdeas&, const GoalIdeas&) = default;
};

// The ideas for the week that starts on `week_first`. Of several words that would
// do, the one found last is named, and of those the first alphabetically.
[[nodiscard]] GoalIdeas goal_ideas(const GoalData& data, const Lexicon& lexicon, Day week_first);

}  // namespace sns
