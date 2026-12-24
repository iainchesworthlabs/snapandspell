// SPDX-License-Identifier: GPL-3.0-or-later
#include <catch2/catch_test_macros.hpp>
#include <string_view>
#include <vector>

#include "voice_choice.hpp"

// Which voice says the words (apps/app/src/feedback/voice_choice.*). The voices are
// written out as names and tags: no speech engine is asked.

namespace {

using sns::app::choose_voice;
using sns::app::VoiceCandidate;

// The index chosen, or -1 for no voice.
int pick(const std::vector<VoiceCandidate>& voices, std::string_view device,
         std::string_view language = "en") {
    const auto chosen = choose_voice(voices, language, device);
    return chosen ? static_cast<int>(*chosen) : -1;
}

}  // namespace

TEST_CASE("a voice for another language is never chosen to say an English word",
          "[app][feedback][voice]") {
    const std::vector<VoiceCandidate> voices{{"Hedda", "de-DE"}, {"Hortense", "fr-FR"}};
    CHECK_FALSE(choose_voice(voices, "en", "de-DE").has_value());
    CHECK_FALSE(choose_voice({}, "en", "en-GB").has_value());

    // The device's own language does not matter when it is not English: the words are.
    const std::vector<VoiceCandidate> mixed{{"Hedda", "de-DE"}, {"Hazel", "en-GB"}};
    CHECK(pick(mixed, "de-DE") == 1);
}

TEST_CASE("the voice for the device's own region comes first", "[app][feedback][voice]") {
    const std::vector<VoiceCandidate> voices{
        {"David", "en-US"}, {"Hazel", "en-GB"}, {"Catherine", "en-AU"}};
    CHECK(pick(voices, "en-GB") == 1);
    CHECK(pick(voices, "en-AU") == 2);
    CHECK(pick(voices, "en-US") == 0);

    // Either separator, either case: a platform spells its tags its own way.
    const std::vector<VoiceCandidate> underscored{{"David", "en_US"}, {"Hazel", "en_GB"}};
    CHECK(pick(underscored, "en-gb") == 1);
    CHECK(pick(underscored, "en_GB") == 1);
}

TEST_CASE("without a voice for the region the device's first English voice stands",
          "[app][feedback][voice]") {
    const std::vector<VoiceCandidate> voices{
        {"Hedda", "de-DE"}, {"David", "en-US"}, {"Hazel", "en-GB"}};
    CHECK(pick(voices, "en-IN") == 1);
    CHECK(pick(voices, "") == 1);
    CHECK(pick(voices, "en") == 1);
}

TEST_CASE("a natural voice is chosen over a plain one", "[app][feedback][voice]") {
    const std::vector<VoiceCandidate> voices{{"Microsoft David - English (United States)", "en-US"},
                                             {"Microsoft Aria Online (Natural) - English", "en-US"},
                                             {"Microsoft Zira - English (United States)", "en-US"}};
    CHECK(pick(voices, "en-US") == 1);

    const std::vector<VoiceCandidate> apple{{"Daniel", "en-GB"}, {"Daniel (Enhanced)", "en-GB"}};
    CHECK(pick(apple, "en-GB") == 1);
}

TEST_CASE("the child's own accent outweighs a better name", "[app][feedback][voice]") {
    const std::vector<VoiceCandidate> voices{{"Aria (Natural)", "en-US"}, {"Hazel", "en-GB"}};
    CHECK(pick(voices, "en-GB") == 1);
}

TEST_CASE("robot and novelty voices are the last resort", "[app][feedback][voice]") {
    const std::vector<VoiceCandidate> voices{{"Zarvox", "en-US"},
                                             {"English (Great Britain) espeak", "en-GB"},
                                             {"Fred", "en-US"},
                                             {"Samantha", "en-US"}};
    CHECK(pick(voices, "en-GB") == 3);

    // With nothing else, one of them is better than no voice at all.
    const std::vector<VoiceCandidate> only{{"Zarvox", "en-US"}, {"Fred", "en-US"}};
    CHECK(pick(only, "en-US") == 0);
}

TEST_CASE("a name that only begins like a novelty voice is not one", "[app][feedback][voice]") {
    // "Fred" must not catch "Winifred" or "Frederick"; "Organ" not "Organa".
    const std::vector<VoiceCandidate> voices{{"Zarvox", "en-US"}, {"Frederick", "en-US"}};
    CHECK(pick(voices, "en-US") == 1);
    const std::vector<VoiceCandidate> named{{"Winifred", "en-US"}, {"Fred", "en-US"}};
    CHECK(pick(named, "en-US") == 0);
    // A novelty voice with its locale after it is still one.
    const std::vector<VoiceCandidate> located{{"Fred (English (US))", "en-US"},
                                              {"Winifred", "en-US"}};
    CHECK(pick(located, "en-US") == 1);
}

TEST_CASE("Pip's sentences get a voice of the interface's language, and no other",
          "[app][feedback][voice]") {
    const std::vector<VoiceCandidate> voices{
        {"Daniel", "en-GB"}, {"Thomas", "fr-FR"},   {"Monica", "es-ES"}, {"Anna", "de-DE"},
        {"Carmit", "he-IL"}, {"Tingting", "zh-CN"}, {"Kyoko", "ja-JP"}};
    // Whatever the device's own language is.
    CHECK(pick(voices, "en-GB", "fr") == 1);
    CHECK(pick(voices, "en-GB", "es") == 2);
    CHECK(pick(voices, "ja-JP", "de") == 3);
    CHECK(pick(voices, "en-GB", "he") == 4);
    CHECK(pick(voices, "", "zh_CN") == 5);
    CHECK(pick(voices, "en-GB", "ja") == 6);
    // Yiddish is written as Hebrew is, and a Hebrew voice cannot read it.
    CHECK(pick(voices, "en-GB", "yi") == -1);
}

TEST_CASE("the interface language's own region comes before the device's",
          "[app][feedback][voice]") {
    const std::vector<VoiceCandidate> chinese{
        {"Meijia", "zh-TW"}, {"Sinji", "zh-HK"}, {"Tingting", "zh-CN"}};
    CHECK(pick(chinese, "zh-TW", "zh_CN") == 2);
    const std::vector<VoiceCandidate> spanish{{"Monica", "es-ES"}, {"Paulina", "es-MX"}};
    CHECK(pick(spanish, "es-MX", "es") == 1);
    CHECK(pick(spanish, "en-US", "es") == 0);
}

TEST_CASE("a script is not a region, and an old code for a language is the language",
          "[app][feedback][voice]") {
    const std::vector<VoiceCandidate> chinese{{"Meijia", "zh-Hant-TW"}, {"Tingting", "zh-Hans-CN"}};
    CHECK(pick(chinese, "", "zh_CN") == 1);
    CHECK(pick({{"Mandarin", "cmn-CN"}}, "", "zh_CN") == 0);
    CHECK(pick({{"Cantonese", "yue-HK"}}, "", "zh_CN") == -1);
    CHECK(pick({{"Carmit", "iw-IL"}}, "", "he") == 0);
    CHECK(pick({{"Yiddish", "ji"}}, "", "yi") == 0);
}

TEST_CASE("Apple's Eloquence voices are robots in every language", "[app][feedback][voice]") {
    const std::vector<VoiceCandidate> german{{"Eddy (German (Germany))", "de-DE"},
                                             {"Grandma (German (Germany))", "de-DE"},
                                             {"Anna", "de-DE"}};
    CHECK(pick(german, "de-DE", "de") == 2);
    // "Flo" must not catch "Florence".
    CHECK(pick({{"Flo", "fr-FR"}, {"Florence", "fr-FR"}}, "", "fr") == 1);
}
