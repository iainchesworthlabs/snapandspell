// SPDX-License-Identifier: GPL-3.0-or-later
#include <array>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>
#include <chrono>
#include <cstddef>
#include <filesystem>
#include <fstream>
#include <string>
#include <string_view>
#include <system_error>

#include "sns/settings.hpp"
#include "sns/store.hpp"
#include "solo_game_setup.hpp"

// What the program's data is loaded into (apps/app/src/solo/solo_game_setup.*): the English word
// list, the standard board's dice and the phases of a directory, and the sentence it says when one
// cannot be loaded. The goal-word boards, the parent area's Sounds card and the feedback engine are
// all made from it.
//
// TEST DATA. Two phases written for these tests (placeholder sounds) and a word list that holds
// them and a few real words that are in neither. None of it is a phase of the application or
// content for a child; the real phase files have to be written and reviewed by a person qualified
// to do it, and the repository has none.

namespace {

constexpr std::string_view graphemes_a =
    "# phase: A\n"
    "a  /t1/  clip:t1\n"
    "i  /t2/  clip:t2\n"
    "n  /t3/  clip:t3\n"
    "p  /t4/  clip:t4\n"
    "s  /t5/  clip:t5\n"
    "t  /t6/  clip:t6\n";
constexpr std::string_view graphemes_b = "# phase: B\nai  /t7/  clip:t7\n";
constexpr std::string_view words_a =
    "# phase: A\n"
    "nip  n i p\n"
    "pan  p a n\n"
    "pat  p a t\n"
    "pin  p i n\n"
    "sat  s a t\n"
    "sit  s i t\n"
    "tap  t a p\n";
constexpr std::string_view words_b =
    "# phase: B\n"
    "pain  p ai n\n"
    "paint  p ai n t\n"
    "saint  s ai n t\n"
    "stain  s t ai n\n";

// Real words of the word list that no phase has.
constexpr std::array<std::string_view, 9> extra_words = {"tip", "pit", "nap", "ant", "tan",
                                                         "at",  "in",  "it",  "tab"};
constexpr std::array<std::string_view, 11> phase_words = {
    "nip", "pan", "pat", "pin", "sat", "sit", "tap", "pain", "paint", "saint", "stain"};

class TempDirectory {
public:
    TempDirectory() {
        static int counter = 0;
        const auto stamp = std::chrono::steady_clock::now().time_since_epoch().count();
        path_ = std::filesystem::temp_directory_path() /
                ("sns_solo_setup_test_" + std::to_string(stamp) + "_" + std::to_string(++counter));
        std::filesystem::create_directories(path_);
    }
    TempDirectory(const TempDirectory&) = delete;
    TempDirectory& operator=(const TempDirectory&) = delete;
    ~TempDirectory() {
        std::error_code error;
        std::filesystem::remove_all(path_, error);
    }
    [[nodiscard]] const std::filesystem::path& path() const { return path_; }

private:
    std::filesystem::path path_;
};

void write(const std::filesystem::path& file, std::string_view text) {
    std::filesystem::create_directories(file.parent_path());
    std::ofstream out(file, std::ios::binary);
    out << text;
}

// The standard board's dice of this file, as a directory holds them.
void write_dice(const TempDirectory& directory) {
    for (std::size_t side = 3; side <= 6; ++side) {
        const std::string name = std::to_string(side) + "x" + std::to_string(side) + ".txt";
        std::string dice;
        for (std::size_t die = 0; die < side * side; ++die) {
            dice += "p a t i n s\n";
        }
        write(directory.path() / "dice" / name, dice);
    }
}

// The phases, the word list and the dice of this file, as a directory holds them.
void write_data(const TempDirectory& directory) {
    write(directory.path() / "phonics" / "phase-a.graphemes.txt", graphemes_a);
    write(directory.path() / "phonics" / "phase-a.words.txt", words_a);
    write(directory.path() / "phonics" / "phase-b.graphemes.txt", graphemes_b);
    write(directory.path() / "phonics" / "phase-b.words.txt", words_b);
    std::string list;
    for (const auto word : phase_words) {
        list += std::string(word) + "\n";
    }
    for (const auto word : extra_words) {
        list += std::string(word) + "\n";
    }
    write(directory.path() / "en.txt", list);
    write_dice(directory);
}

sns::app::SoloGameOptions options_in(const TempDirectory& directory) {
    sns::app::SoloGameOptions options;
    options.phase_directory = directory.path() / "phonics";
    options.dictionary = directory.path() / "en.txt";
    options.dice_directory = directory.path() / "dice";
    options.seed = 5;
    return options;
}

}  // namespace

TEST_CASE("the setup loads a phase from a directory", "[app][setup]") {
    const TempDirectory directory;
    write_data(directory);

    sns::Store store = sns::Store::in_memory();
    auto opened = sns::app::SoloGameSetup::open(options_in(directory), store);
    REQUIRE(opened.has_value());
    auto& setup = **opened;

    // The files carry no review header: test data, and said so.
    CHECK_FALSE(setup.reviewed());
    CHECK(setup.unreviewed_files().size() == 4);
    // With no phase named, the settings' phase: "A" on a new device.
    REQUIRE(setup.phase() != nullptr);
    CHECK(setup.phase()->phase() == "A");
    CHECK(setup.phases().phases().size() == 2);
    CHECK(setup.dictionary().contains("pat"));
}

TEST_CASE("the setup takes the phase from the parent's settings, or the command line",
          "[app][setup]") {
    const TempDirectory directory;
    write_data(directory);
    sns::Store store = sns::Store::in_memory();
    sns::Settings settings = store.settings();
    settings.phase = "B";
    store.update_settings(settings);

    auto options = options_in(directory);
    auto opened = sns::app::SoloGameSetup::open(options, store);
    REQUIRE(opened.has_value());
    REQUIRE((*opened)->phase() != nullptr);
    CHECK((*opened)->phase()->phase() == "B");

    // A phase named on the command line wins over the settings.
    options.phase = "A";
    auto named = sns::app::SoloGameSetup::open(options, store);
    REQUIRE(named.has_value());
    CHECK((*named)->phase()->phase() == "A");
}

TEST_CASE("a phase the settings name that the directory lacks falls back to the first",
          "[app][setup]") {
    const TempDirectory directory;
    write_data(directory);
    sns::Store store = sns::Store::in_memory();
    sns::Settings settings = store.settings();
    settings.phase = "Z";  // chosen once, from files that have since changed
    store.update_settings(settings);

    auto options = options_in(directory);
    options.phase.clear();  // nothing asked on the command line
    const auto opened = sns::app::SoloGameSetup::open(options, store);

    // The program starts, on the first phase it has, and does not stay out of the
    // game for a stale setting; a phase asked for by name that is not there is
    // still an error (below).
    REQUIRE(opened.has_value());
    REQUIRE(!(*opened)->phases().phases().empty());
    CHECK((*opened)->phase() == &(*opened)->phases().phases().front());
}

TEST_CASE("the setup says why it cannot load", "[app][setup]") {
    using Catch::Matchers::ContainsSubstring;
    const TempDirectory directory;
    write_data(directory);
    sns::Store store = sns::Store::in_memory();

    SECTION("no word list") {
        auto options = options_in(directory);
        options.dictionary = directory.path() / "missing.txt";
        const auto opened = sns::app::SoloGameSetup::open(options, store);
        REQUIRE_FALSE(opened.has_value());
        CHECK_THAT(opened.error(), ContainsSubstring("could not be read"));
        CHECK_THAT(opened.error(), ContainsSubstring("--dictionary"));
    }
    SECTION("no phase directory") {
        auto options = options_in(directory);
        options.phase_directory = directory.path() / "nowhere";
        const auto opened = sns::app::SoloGameSetup::open(options, store);
        REQUIRE_FALSE(opened.has_value());
        CHECK_THAT(opened.error(), ContainsSubstring("no such directory"));
    }
    SECTION("a file with a problem names it") {
        write(directory.path() / "phonics" / "phase-a.words.txt", "# phase: A\npat  p a x\n");
        const auto opened = sns::app::SoloGameSetup::open(options_in(directory), store);
        REQUIRE_FALSE(opened.has_value());
        CHECK_THAT(opened.error(), ContainsSubstring("phase-a.words.txt"));
    }
    SECTION("a phase that is not there") {
        auto options = options_in(directory);
        options.phase = "Z";
        const auto opened = sns::app::SoloGameSetup::open(options, store);
        REQUIRE_FALSE(opened.has_value());
        CHECK_THAT(opened.error(), ContainsSubstring("no phase Z"));
        CHECK_THAT(opened.error(), ContainsSubstring("A B"));
    }
    SECTION("a phase that uses every letter cannot make a board") {
        std::string graphemes = "# phase: A\n";
        std::string words = "# phase: A\n";
        std::string list;
        const std::array<std::string_view, 9> triples = {"abc", "def", "ghi", "jkl", "mno",
                                                         "pqr", "stu", "vwx", "yza"};
        for (char letter = 'a'; letter <= 'z'; ++letter) {
            graphemes += std::string(1, letter) + "  /x/  clip:" + std::string(1, letter) + "\n";
        }
        for (const std::string_view word : triples) {
            words += std::string(word) + "  ";
            words += std::string(1, word[0]) + " " + std::string(1, word[1]) + " " +
                     std::string(1, word[2]) + "\n";
            list += std::string(word) + "\n";
        }
        const TempDirectory every;
        write(every.path() / "phonics" / "phase-a.graphemes.txt", graphemes);
        write(every.path() / "phonics" / "phase-a.words.txt", words);
        write(every.path() / "en.txt", list);
        write_dice(every);
        const auto opened = sns::app::SoloGameSetup::open(options_in(every), store);
        REQUIRE_FALSE(opened.has_value());
        CHECK_THAT(opened.error(), ContainsSubstring("cannot be played"));
    }
    SECTION("no dice") {
        auto options = options_in(directory);
        options.dice_directory = directory.path() / "nowhere";
        const auto opened = sns::app::SoloGameSetup::open(options, store);
        REQUIRE_FALSE(opened.has_value());
        CHECK_THAT(opened.error(), ContainsSubstring("dice"));
    }
}

TEST_CASE("the setup without a phase directory has no phase to offer", "[app][setup]") {
    const TempDirectory directory;
    write_data(directory);
    auto options = options_in(directory);
    options.phase_directory.clear();

    sns::Store store = sns::Store::in_memory();
    auto opened = sns::app::SoloGameSetup::open(options, store);
    REQUIRE(opened.has_value());
    auto& setup = **opened;

    // No phase: the parent area has none to choose from.
    CHECK(setup.phases().phases().empty());
    CHECK(setup.phase() == nullptr);
    CHECK(setup.reviewed());
    // The block list takes words out of what counts, and not out of the word list.
    setup.applyBlockList({"tip"});
    CHECK(setup.dictionary().contains("tip"));
    CHECK_FALSE(setup.counted().contains("tip"));
}

TEST_CASE("the shipped dice and dictionary load", "[app][setup]") {
    sns::app::SoloGameOptions options;
    options.dice_directory = std::filesystem::path{SNS_DATA_DIRECTORY} / "dice";
    options.dictionary = std::filesystem::path{SNS_DATA_DIRECTORY} / "dictionaries" / "en.txt";
    options.seed = 7;
    sns::Store store = sns::Store::in_memory();
    auto opened = sns::app::SoloGameSetup::open(options, store);
    REQUIRE(opened.has_value());
    CHECK((*opened)->phases().phases().empty());
    CHECK((*opened)->dictionary().contains("cat"));
}
