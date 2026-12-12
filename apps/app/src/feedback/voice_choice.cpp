// SPDX-License-Identifier: GPL-3.0-or-later
#include "voice_choice.hpp"

#include <algorithm>
#include <array>
#include <cctype>

namespace sns::app {
namespace {

// The scores. A region match outweighs a good name, so that the child's own accent
// wins over a better-sounding voice of another; a good name outweighs the order the
// device lists its voices in.
constexpr int region_match = 100;
constexpr int natural_name = 40;
constexpr int poor_name = -200;

[[nodiscard]] std::string lower(std::string_view text) {
    std::string out(text);
    std::ranges::transform(out, out.begin(),
                           [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    return out;
}

// "en_GB" and "en-gb" are both {"en", "gb"}. The script of a tag ("zh-Hans-CN") is
// not a region and is not read: only English matters here.
struct Tag {
    std::string language;
    std::string region;
};

[[nodiscard]] Tag parse(std::string_view text) {
    std::string tag = lower(text);
    std::ranges::replace(tag, '_', '-');
    Tag out;
    const auto first = tag.find('-');
    out.language = tag.substr(0, first);
    if (first != std::string::npos) {
        const auto second = tag.find('-', first + 1);
        out.region =
            tag.substr(first + 1, second == std::string::npos ? second : second - first - 1);
    }
    return out;
}

[[nodiscard]] bool contains(const std::string& haystack, std::string_view needle) {
    return haystack.find(needle) != std::string::npos;
}

// Voices that mark themselves as the modern kind: Microsoft "Natural" and "Online"
// voices, Apple "Premium" and "Enhanced", "Siri", Google's "Neural" and "Wavenet".
[[nodiscard]] bool natural(const std::string& name) {
    static constexpr std::array marks{"natural",  "neural", "premium",
                                      "enhanced", "siri",   "wavenet"};
    return std::ranges::any_of(marks, [&](std::string_view mark) { return contains(name, mark); });
}

// Voices that are known not to read a word the way a person does: the formant
// synthesisers (eSpeak, Festival, Flite, MBROLA's classics), the old compact
// voices, and the macOS novelty set, whose names are all that identifies them.
[[nodiscard]] bool poor(const std::string& name) {
    static constexpr std::array marks{"espeak", "festival", "flite", "mbrola", "compact"};
    if (std::ranges::any_of(marks, [&](std::string_view mark) { return contains(name, mark); })) {
        return true;
    }
    static constexpr std::array novelty{
        "albert",   "bad news", "bahh",     "bells",      "boing",     "bruce",
        "bubbles",  "cellos",   "deranged", "fred",       "good news", "hysterical",
        "jester",   "kathy",    "organ",    "pipe organ", "ralph",     "superstar",
        "trinoids", "whisper",  "wobble",   "zarvox"};
    // A novelty voice is named alone ("Zarvox") or with its locale after it
    // ("Zarvox (English (US))"), so its name starts with the mark. "Fred" must not
    // catch "Winifred", nor "Organ" a voice named "Organa".
    return std::ranges::any_of(novelty, [&](std::string_view mark) {
        if (!name.starts_with(mark)) {
            return false;
        }
        return name.size() == mark.size() ||
               !std::isalpha(static_cast<unsigned char>(name[mark.size()]));
    });
}

}  // namespace

std::optional<std::size_t> choose_english_voice(std::span<const VoiceCandidate> voices,
                                                std::string_view device_language) {
    const Tag device = parse(device_language);
    const bool device_is_english = device.language == "en";

    std::optional<std::size_t> best;
    int best_score = 0;
    for (std::size_t i = 0; i < voices.size(); ++i) {
        const Tag tag = parse(voices[i].language);
        if (tag.language != "en") {
            continue;
        }
        const std::string name = lower(voices[i].name);
        int score = 0;
        if (device_is_english && !device.region.empty() && tag.region == device.region) {
            score += region_match;
        }
        if (natural(name)) {
            score += natural_name;
        }
        if (poor(name)) {
            score += poor_name;
        }
        // Strictly greater: of equal voices the device's own order stands.
        if (!best || score > best_score) {
            best = i;
            best_score = score;
        }
    }
    return best;
}

}  // namespace sns::app
