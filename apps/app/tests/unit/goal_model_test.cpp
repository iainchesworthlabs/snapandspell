// SPDX-License-Identifier: GPL-3.0-or-later
//
// Goal-word play as the screens drive it (apps/app/src/goal): a whole board
// through GoalModel over the library and a progress file, the two ways of making
// a board, and what the parent area reads of it.
#include <QModelIndex>
#include <QVariantList>
#include <QVariantMap>
#include <algorithm>
#include <catch2/catch_test_macros.hpp>
#include <filesystem>
#include <fstream>
#include <memory>
#include <optional>
#include <string>
#include <vector>

#include "goal_model.hpp"
#include "parent_controller.hpp"
#include "test_support.hpp"

namespace {

using sns::app::GoalModel;
using sns::app::GoalSlotModel;
using sns::app::test::CoreApplication;
using sns::app::test::spin_until;
using sns::app::test::TempDirectory;

// The shipped lists and dice, with the lists' words as the dictionary: a Debug
// build takes a while to load the English one, and no case here is about it.
struct Data {
    sns::Lexicon lexicon;
    sns::DiceSets dice;
    sns::Dictionary dictionary;
};

const Data& data() {
    static const Data loaded = [] {
        const std::filesystem::path root{SNS_DATA_DIRECTORY};
        auto lexicon = sns::Lexicon::load_directory(root / "lexicon");
        REQUIRE(lexicon.has_value());
        auto dice = sns::DiceSets::load_directory(root / "dice");
        REQUIRE(dice.has_value());
        sns::Dictionary dictionary;
        for (const sns::LexiconWord& entry : lexicon->words()) {
            REQUIRE(dictionary.insert(entry.word));
        }
        return Data{*std::move(lexicon), *std::move(dice), std::move(dictionary)};
    }();
    return loaded;
}

sns::GoalSources sources() {
    return {data().dictionary, data().lexicon, data().dice};
}

// A seed whose 4x4 starter board has a bonus word to find.
std::uint32_t seed_with_a_bonus() {
    std::uint32_t with_one = 0;
    for (std::uint32_t seed = 1; seed < 50 && with_one == 0; ++seed) {
        const auto board = sns::make_goal_board(sources(), 4, sns::Level::starter, seed);
        REQUIRE(board.has_value());
        if (board->words.size() > board->targets.size()) {
            with_one = seed;
        }
    }
    REQUIRE(with_one != 0);
    return with_one;
}

struct Fixture {
    CoreApplication application;
    TempDirectory directory;
    sns::Store store = sns::Store::in_memory();
    sns::GoalOpenResult goals = sns::GoalStore::open(directory.path() / "goals.sns");
    sns::PlayOpenResult playing = sns::PlayStore::open(directory.path() / "playing.sns");

    // The program closed and opened again: what is not in the files is gone.
    void restart() {
        goals = sns::GoalStore::open(directory.path() / "goals.sns");
        playing = sns::PlayStore::open(directory.path() / "playing.sns");
    }

    [[nodiscard]] sns::app::GoalContext context(std::uint32_t seed) {
        return {.dictionary = &data().dictionary,
                .lexicon = &data().lexicon,
                .dice = &data().dice,
                .progress = &goals.store,
                .store = &store,
                .playing = &playing.store,
                .today = [] { return sns::Day{20800}; },
                .seed = seed};
    }
};

void trace(GoalModel& model, const std::vector<sns::Position>& path) {
    for (const sns::Position& position : path) {
        model.tapTile(static_cast<int>(position.row) * model.columns() +
                      static_cast<int>(position.column));
    }
    model.done();
}

void deal(GoalModel& model) {
    model.start();
    CHECK(model.state() == "making");
    REQUIRE(spin_until([&model] { return model.state() != "making"; }));
    REQUIRE(model.state() == "shaking");
    model.sceneSettled();
    REQUIRE(model.state() == "playing");
}

QVariant slot_value(GoalModel& model, int row, GoalSlotModel::Role role) {
    return model.goalSlots()->data(model.goalSlots()->index(row), role);
}

std::string board_text(const sns::GoalBoard& board) {
    std::string text;
    for (std::size_t row = 0; row < board.board.rows(); ++row) {
        for (std::size_t column = 0; column < board.board.columns(); ++column) {
            text += board.board.tile({row, column});
        }
    }
    return text;
}

}  // namespace

TEST_CASE("a goal board is played from the box to cleared through the model", "[app][goal]") {
    Fixture fixture;
    const std::uint32_t seed = seed_with_a_bonus();
    const auto expected = sns::make_goal_board(sources(), 4, sns::Level::starter, seed);
    REQUIRE(expected.has_value());

    GoalModel model(fixture.context(seed));
    int goals_found = 0;
    int bonuses = 0;
    int again = 0;
    int refused = 0;
    bool last_cleared = false;
    QObject::connect(&model, &GoalModel::goalFound, &model,
                     [&](int, const QString&, const QString&, const QVariantList&, bool cleared) {
                         ++goals_found;
                         last_cleared = cleared;
                     });
    QObject::connect(&model, &GoalModel::bonusFound, &model, [&] { ++bonuses; });
    QObject::connect(&model, &GoalModel::alreadyFound, &model, [&] { ++again; });
    QObject::connect(&model, &GoalModel::notAWord, &model, [&] { ++refused; });

    REQUIRE(model.available());
    CHECK(model.state() == "box");
    CHECK(model.level() == "starter");
    model.chooseSize(4);
    CHECK(fixture.store.settings().board_size == 4);
    deal(model);

    CHECK(model.rows() == 4);
    CHECK(model.tiles().size() == 16);
    CHECK(model.boardLevel() == "starter");
    const int targets = static_cast<int>(expected->targets.size());
    REQUIRE(model.targetCount() == targets);
    REQUIRE(model.goalSlots()->count() == targets);

    // Empty slots say how long the word is and its family, never the word.
    for (int row = 0; row < targets; ++row) {
        const sns::GoalTarget& target = expected->targets[static_cast<std::size_t>(row)];
        CHECK(slot_value(model, row, GoalSlotModel::lettersRole).toInt() ==
              static_cast<int>(target.word.size()));
        CHECK(slot_value(model, row, GoalSlotModel::foundRole).toBool() == false);
        CHECK(slot_value(model, row, GoalSlotModel::wordRole).toString().isEmpty());
    }

    // Two letters are not a word.
    trace(model, {expected->targets[0].path[0], expected->targets[0].path[1]});
    CHECK(refused == 1);

    const auto bonus = std::ranges::find_if(expected->words, [&](const sns::FoundWord& found) {
        return std::ranges::find(expected->targets, found.word, &sns::GoalTarget::word) ==
               expected->targets.end();
    });
    REQUIRE(bonus != expected->words.end());
    trace(model, bonus->path);
    CHECK(bonuses == 1);
    CHECK(model.stars() == 1);
    CHECK(model.jewels() == 0);
    CHECK(model.bonusWords().size() == 1);

    for (int row = 0; row < targets; ++row) {
        CHECK(model.state() == "playing");
        const sns::GoalTarget& target = expected->targets[static_cast<std::size_t>(row)];
        trace(model, target.path);
        CHECK(slot_value(model, row, GoalSlotModel::foundRole).toBool());
        CHECK(slot_value(model, row, GoalSlotModel::justFoundRole).toBool());
        CHECK(slot_value(model, row, GoalSlotModel::wordRole).toString() ==
              QString::fromStdString(target.word).toLower());
        if (row == 0 && targets > 1) {
            trace(model, target.path);
            CHECK(again == 1);
        }
    }
    CHECK(goals_found == targets);
    CHECK(last_cleared);
    CHECK(model.state() == "cleared");
    CHECK(model.foundCount() == targets);
    CHECK(model.jewels() == targets);
    CHECK(model.totalJewels() == targets);
    CHECK(model.totalStars() == 1);
    CHECK(model.collectionBonus().size() == 1);
    int on_shelves = 0;
    for (const QVariant& shelf : model.collection()) {
        on_shelves += static_cast<int>(shelf.toMap().value("words").toStringList().size());
    }
    CHECK(on_shelves == targets);

    model.celebrated();
    CHECK(model.state() == "resting");
    model.again();
    CHECK(model.state() == "box");

    // All of it is on disk for the next run.
    const auto reopened = sns::GoalStore::open(fixture.directory.path() / "goals.sns");
    CHECK(reopened.store.data().jewels == static_cast<std::uint64_t>(targets));
    CHECK(reopened.store.data().stars == 1);
    CHECK(reopened.store.data().boards_cleared == 1);
}

TEST_CASE("the boards left behind are listed, newest first, and kept for the next run",
          "[app][goal]") {
    Fixture fixture;
    const std::uint32_t seed = 11;
    const auto expected = sns::make_goal_board(sources(), 3, sns::Level::starter, seed);
    REQUIRE(expected.has_value());

    GoalModel model(fixture.context(seed));
    int changes = 0;
    QObject::connect(&model, &GoalModel::earlierBoardsChanged, &model, [&] { ++changes; });
    CHECK(model.earlierBoards().isEmpty());

    // A board with nothing found on it is not worth showing.
    model.chooseSize(3);
    deal(model);
    model.finish();
    CHECK(model.earlierBoards().isEmpty());
    model.again();

    GoalModel second(fixture.context(seed));
    QObject::connect(&second, &GoalModel::earlierBoardsChanged, &second, [&] { ++changes; });
    deal(second);
    trace(second, expected->targets[0].path);
    second.finish();
    REQUIRE(second.earlierBoards().size() == 1);
    CHECK(changes == 1);
    const QVariantMap board = second.earlierBoards().first().toMap();
    CHECK(board.value("rows").toInt() == 3);
    CHECK(board.value("columns").toInt() == 3);
    CHECK(board.value("tiles").toStringList() == second.tiles());
    CHECK(board.value("words").toInt() == 1);
    CHECK(board.value("found").toStringList().size() == 1);

    // Leaving a board half way keeps it too, ahead of the older one.
    second.again();
    deal(second);
    CHECK(second.earlierBoards().size() == 1);
    second.back();
    CHECK(second.earlierBoards().size() == 1);

    // Both models share the progress, so the first sees the board the second left too.
    CHECK(model.earlierBoards().size() == 1);

    // And the list is kept for the next run: the file is read again.
    sns::GoalOpenResult reopened = sns::GoalStore::open(fixture.directory.path() / "goals.sns");
    REQUIRE(reopened.status == sns::LoadStatus::loaded);
    sns::app::GoalContext context = fixture.context(seed);
    context.progress = &reopened.store;
    GoalModel next(context);
    REQUIRE(next.earlierBoards().size() == 1);
    CHECK(next.earlierBoards().first().toMap() == board);
}

TEST_CASE("the level chosen is the next run's", "[app][goal]") {
    Fixture fixture;
    {
        GoalModel model(fixture.context(1));
        model.setLevel("explorer");
        model.setLevel("nonsense");
        CHECK(model.level() == "explorer");
    }
    fixture.goals = sns::GoalStore::open(fixture.directory.path() / "goals.sns");
    GoalModel model(fixture.context(1));
    CHECK(model.level() == "explorer");
}

TEST_CASE("a goal board's faces are real dice that show it, or none", "[app][goal]") {
    Fixture fixture;
    GoalModel model(fixture.context(3));
    deal(model);
    const QVariantList faces = model.faces();
    if (!faces.isEmpty()) {
        REQUIRE(faces.size() == model.tiles().size());
        REQUIRE(model.up().size() == model.tiles().size());
        for (qsizetype tile = 0; tile < faces.size(); ++tile) {
            CHECK(faces[tile].toStringList().at(model.up()[tile].toInt()) == model.tiles()[tile]);
        }
    } else {
        CHECK(model.up().isEmpty());
    }
    // An open board is a roll, which the dice can always show.
    model.back();
    model.setLevel("open");
    deal(model);
    CHECK(model.faces().size() == model.tiles().size());
    CHECK(model.targetCount() == 0);
    CHECK(model.goalSlots()->count() == 0);
}

TEST_CASE("goal help goes a rung at a time and then away", "[app][goal]") {
    Fixture fixture;
    GoalModel model(fixture.context(5));
    deal(model);

    model.askHelp();
    CHECK(model.hintLevel() == 1);
    CHECK(model.hintTiles().size() == 1);
    CHECK(model.hintSlot() >= 0);
    CHECK(model.hintLetters() == 3);
    CHECK(slot_value(model, model.hintSlot(), GoalSlotModel::hintedRole).toBool());
    model.askHelp();
    CHECK(model.hintLevel() == 2);
    CHECK(model.hintTiles().size() == 2);
    model.askHelp();
    CHECK(model.hintLevel() == 0);
    CHECK(model.hintTiles().isEmpty());

    model.setHelpLevel("start");
    model.askAbout(1);
    CHECK(model.hintSlot() == 1);
    model.askHelp();
    CHECK(model.hintLevel() == 0);

    model.setHelpLevel("off");
    CHECK_FALSE(model.helpAllowed());
    model.askHelp();
    model.askAbout(0);
    CHECK(model.hintLevel() == 0);
}

namespace {

// A seed whose 4x4 starter board has at least six words that are no goal word.
std::uint32_t seed_with_many_bonus_words() {
    constexpr std::uint32_t seeds = 400;
    std::uint32_t seed = 1;
    for (; seed < seeds; ++seed) {
        const auto board = sns::make_goal_board(sources(), 4, sns::Level::starter, seed);
        REQUIRE(board.has_value());
        if (board->words.size() >= board->targets.size() + sns::rescue_after_bonus) {
            break;
        }
    }
    INFO("a 4x4 starter board with six bonus words, in the first 400 seeds");
    REQUIRE(seed < seeds);
    return seed;
}

// The paths of the words on the board that are not goals.
std::vector<std::vector<sns::Position>> bonus_paths(const sns::GoalBoard& board) {
    std::vector<std::vector<sns::Position>> paths;
    for (const sns::FoundWord& found : board.words) {
        if (std::ranges::find(board.targets, found.word, &sns::GoalTarget::word) ==
            board.targets.end()) {
            paths.push_back(found.path);
        }
    }
    return paths;
}

}  // namespace

TEST_CASE("the help comes by itself after three bonus words and not the goal word", "[app][goal]") {
    Fixture fixture;
    const std::uint32_t seed = seed_with_many_bonus_words();
    const auto expected = sns::make_goal_board(sources(), 4, sns::Level::starter, seed);
    REQUIRE(expected.has_value());
    const auto bonus = bonus_paths(*expected);
    REQUIRE(bonus.size() >= sns::rescue_after_bonus);

    GoalModel model(fixture.context(seed));
    model.chooseSize(4);
    deal(model);

    for (std::size_t i = 0; i < sns::nudge_after_bonus - 1; ++i) {
        trace(model, bonus[i]);
        CHECK(model.hintLevel() == 0);
    }
    trace(model, bonus[sns::nudge_after_bonus - 1]);
    CHECK(model.hintLevel() == 1);
    CHECK(model.hintSlot() >= 0);
    CHECK(model.state() == "playing");

    // A parent who has switched the help off has not asked for it to come.
    GoalModel quiet(fixture.context(seed));
    quiet.chooseSize(4);
    quiet.setHelpLevel("off");
    deal(quiet);
    for (std::size_t i = 0; i < sns::rescue_after_bonus; ++i) {
        trace(quiet, bonus[i]);
    }
    CHECK(quiet.hintLevel() == 0);
    CHECK(quiet.state() == "playing");
}

TEST_CASE("with one goal word left, Pip finishes the board after six bonus words", "[app][goal]") {
    Fixture fixture;
    const std::uint32_t seed = seed_with_many_bonus_words();
    const auto expected = sns::make_goal_board(sources(), 4, sns::Level::starter, seed);
    REQUIRE(expected.has_value());
    const auto bonus = bonus_paths(*expected);
    const std::size_t targets = expected->targets.size();
    REQUIRE(targets >= 2);

    GoalModel model(fixture.context(seed));
    model.chooseSize(4);
    deal(model);
    int rescued_slot = -1;
    QString rescued_word;
    int rescues = 0;
    QObject::connect(&model, &GoalModel::goalRescued, &model,
                     [&](int slot, const QString& word, const QString&) {
                         rescued_slot = slot;
                         rescued_word = word;
                         ++rescues;
                     });

    // Every goal word but the first.
    for (std::size_t row = 1; row < targets; ++row) {
        trace(model, expected->targets[row].path);
    }
    CHECK(model.state() == "playing");
    for (std::size_t i = 0; i + 1 < sns::rescue_after_bonus; ++i) {
        trace(model, bonus[i]);
        CHECK(model.state() == "playing");
    }
    CHECK(rescues == 0);
    trace(model, bonus[sns::rescue_after_bonus - 1]);

    CHECK(rescues == 1);
    CHECK(rescued_slot == 0);
    CHECK(rescued_word == QString::fromStdString(expected->targets[0].word).toLower());
    CHECK(model.state() == "cleared");
    CHECK(slot_value(model, 0, GoalSlotModel::foundRole).toBool());
    CHECK(slot_value(model, 0, GoalSlotModel::wordRole).toString() == rescued_word);

    // Pip's word is not the child's: no jewel for it, and it is not in the collection.
    CHECK(model.jewels() == static_cast<int>(targets) - 1);
    CHECK(model.totalJewels() == static_cast<int>(targets) - 1);
    CHECK(model.totalStars() == static_cast<int>(sns::rescue_after_bonus));
    for (const QVariant& shelf : model.collection()) {
        CHECK_FALSE(shelf.toMap().value("words").toStringList().contains(
            QString::fromStdString(expected->targets[0].word)));
    }
    // The slot says who filled it, and the earlier boards count the child's finds alone.
    CHECK(slot_value(model, 0, GoalSlotModel::rescuedRole).toBool());
    CHECK_FALSE(slot_value(model, 1, GoalSlotModel::rescuedRole).toBool());
    REQUIRE(model.earlierBoards().size() == 1);
    CHECK(model.earlierBoards().first().toMap().value("words").toInt() ==
          static_cast<int>(targets - 1 + sns::rescue_after_bonus));
    // And nothing more is counted once the board is cleared.
    trace(model, expected->targets[0].path);
    CHECK(model.totalJewels() == static_cast<int>(targets) - 1);
}

TEST_CASE("with one goal word left, the help has a last rung that shows every tile",
          "[app][goal]") {
    Fixture fixture;
    const std::uint32_t seed = seed_with_many_bonus_words();
    const auto expected = sns::make_goal_board(sources(), 4, sns::Level::starter, seed);
    REQUIRE(expected.has_value());
    GoalModel model(fixture.context(seed));
    model.chooseSize(4);
    deal(model);

    // With several words left the help stops at two tiles.
    model.askHelp();
    model.askHelp();
    CHECK(model.hintLevel() == 2);
    model.askHelp();
    CHECK(model.hintLevel() == 0);

    for (std::size_t row = 1; row < expected->targets.size(); ++row) {
        trace(model, expected->targets[row].path);
    }
    model.askHelp();
    CHECK(model.hintLevel() == 1);
    model.askHelp();
    CHECK(model.hintLevel() == 2);
    model.askHelp();
    CHECK(model.hintLevel() == 3);
    CHECK(model.hintTiles().size() == static_cast<qsizetype>(expected->targets[0].path.size()));
    model.askHelp();
    CHECK(model.hintLevel() == 0);

    // A parent who allows the start tile only has not allowed the whole word.
    model.setHelpLevel("start");
    model.askHelp();
    model.askHelp();
    CHECK(model.hintLevel() == 0);
}

TEST_CASE("the first game's guide lights a whole word, and no more than the parent allows",
          "[app][goal]") {
    Fixture fixture;
    GoalModel model(fixture.context(7));
    model.showFirstWord();
    CHECK(model.hintLevel() == 0);  // no board yet
    deal(model);
    model.showFirstWord();
    CHECK(model.hintLevel() == 3);
    REQUIRE(model.hintSlot() >= 0);
    CHECK(model.hintTiles().size() == model.hintLetters());
    // Help me puts it away, as it does the last rung.
    model.askHelp();
    CHECK(model.hintLevel() == 0);

    model.setHelpLevel("start");
    model.showFirstWord();
    CHECK(model.hintLevel() == 1);
    CHECK(model.hintTiles().size() == 1);
    model.setHelpLevel("off");
    model.showFirstWord();
    CHECK(model.hintLevel() == 0);
}

TEST_CASE("leaving while a board is being made gives it up", "[app][goal]") {
    Fixture fixture;
    GoalModel model(fixture.context(1));
    model.chooseSize(6);
    model.start();
    model.back();
    CHECK(model.state() == "box");
    sns::app::test::pause(200);
    CHECK(model.state() == "box");
    CHECK(model.rows() == 0);
    // And the next one is made.
    model.chooseSize(3);
    deal(model);
    CHECK(model.rows() == 3);
}

TEST_CASE("a board made on a thread and one made in slices are the same board", "[app][goal]") {
    const CoreApplication application;
    const auto expected = sns::make_goal_board(sources(), 5, sns::Level::explorer, 11);
    REQUIRE(expected.has_value());
    const sns::app::GoalBoardRequest request{
        .sources = sources(), .size = 5, .level = sns::Level::explorer, .seed = 11, .recent = {}};

    std::optional<std::string> platform;
    std::optional<std::string> sliced;
    const auto first = sns::app::start_goal_board_job(
        request, [&](sns::app::GoalBoardResult result) { platform = board_text(result.value()); });
    const auto second = sns::app::start_sliced_goal_board_job(
        request, [&](sns::app::GoalBoardResult result) { sliced = board_text(result.value()); }, 1);
    // Neither answers from inside the call that started it.
    CHECK_FALSE(platform.has_value());
    CHECK_FALSE(sliced.has_value());
    REQUIRE(spin_until([&] { return platform && sliced; }));
    CHECK(*platform == board_text(*expected));
    CHECK(*sliced == board_text(*expected));
}

TEST_CASE("a model with nothing to play with is not available", "[app][goal]") {
    const CoreApplication application;
    GoalModel model(sns::app::GoalContext{});
    CHECK_FALSE(model.available());
    model.start();
    model.setLevel("open");
    model.chooseSize(5);
    model.storeEdited();
    CHECK(model.state() == "box");
    CHECK(model.collection().isEmpty());
    CHECK(model.totalJewels() == 0);
}

TEST_CASE("the parent area sets the goal level, reads the families and resets them",
          "[app][goal][parent]") {
    Fixture fixture;
    fixture.goals.store.record_goal("cat", true, 20800);
    fixture.goals.store.record_bonus("tin", 20800);
    fixture.goals.store.record_cleared(20800);

    sns::app::ParentController parent;
    parent.useCalendar([] { return sns::Day{20800}; }, 1);
    CHECK_FALSE(parent.goalsAvailable());
    CHECK_FALSE(parent.setGoalLevel("open"));
    parent.useGoalProgress(&fixture.goals.store, &data().lexicon);
    REQUIRE(parent.goalsAvailable());
    CHECK(parent.goalLevel() == "starter");

    int edits = 0;
    QObject::connect(&parent, &sns::app::ParentController::storeEdited, &parent, [&] { ++edits; });
    CHECK(parent.setGoalLevel("explorer"));
    CHECK_FALSE(parent.setGoalLevel("harder"));
    CHECK(edits == 1);
    CHECK(fixture.goals.store.data().level == sns::Level::explorer);

    const QVariantMap animals = parent.goalFamilies().constFirst().toMap();
    CHECK(animals.value("family").toString() == "animals");
    CHECK(animals.value("count").toInt() == 1);
    CHECK(animals.value("examples").toStringList() == QStringList{"cat"});
    const QVariantMap week = parent.goalWeek();
    CHECK(week.value("boardsCleared").toInt() == 1);
    CHECK(week.value("jewels").toInt() == 1);
    CHECK(week.value("stars").toInt() == 1);
    CHECK(week.value("helped").toInt() == 1);
    CHECK(week.value("newWords").toInt() == 2);

    // "cat" is the first animal, and was found with the help shown.
    REQUIRE(parent.goalFirsts().size() == 1);
    const QVariantMap first = parent.goalFirsts().constFirst().toMap();
    CHECK(first.value("family").toString() == "animals");
    CHECK(first.value("word").toString() == "cat");
    const QVariantList ideas = parent.goalIdeas();
    REQUIRE(ideas.size() == 2);
    CHECK(ideas.at(0).toMap().value("kind").toString() == "family");
    CHECK(ideas.at(0).toMap().value("family").toString() == "animals");
    CHECK(ideas.at(1).toMap().value("kind").toString() == "spell");
    CHECK(ideas.at(1).toMap().value("word").toString() == "cat");

    parent.resetBoardsAndFinds();
    CHECK(parent.goalWeek().value("boardsCleared").toInt() == 0);
    CHECK(fixture.goals.store.data().jewels == 1);
    parent.resetStarsAndStickers();
    CHECK(fixture.goals.store.data().jewels == 0);
    CHECK(parent.goalFirsts().isEmpty());
    CHECK(parent.goalIdeas().isEmpty());
    CHECK(parent.goalLevel() == "explorer");
}

// ---------------------------------------------------------------------------
// A real board a grown-up confirmed (GoalModel::playBoard).

namespace {

//   C A T
//   D O G      CAT, DOG and PIG are rows of it, and all three are in the lists.
//   P I G
const QStringList real_tiles{"C", "A", "T", "D", "O", "G", "P", "I", "G"};

sns::GoalBoard on_real_tiles(sns::Level level) {
    const auto board = sns::Board::parse("C A T/D O G/P I G");
    REQUIRE(board.has_value());
    return sns::goal_board_on(sources(), *board, level);
}

}  // namespace

TEST_CASE("a real board is played with the goal words it holds, and kept", "[app][goal]") {
    Fixture fixture;
    const sns::GoalBoard expected = on_real_tiles(sns::Level::starter);
    REQUIRE(expected.targets.size() == 3);

    GoalModel model(fixture.context(1));
    int cleared_cues = 0;
    QObject::connect(&model, &GoalModel::cue, &model, [&](const QString& kind, const QString&) {
        if (kind == "cleared") {
            ++cleared_cues;
        }
    });
    REQUIRE(model.playBoard(3, 3, real_tiles));
    CHECK(model.state() == "playing");
    CHECK(model.tiles() == real_tiles);
    CHECK(model.boardLevel() == "starter");
    REQUIRE(model.targetCount() == 3);
    for (const sns::GoalTarget& target : expected.targets) {
        trace(model, target.path);
    }
    CHECK(model.foundCount() == 3);
    CHECK(model.state() == "cleared");
    CHECK(cleared_cues == 1);
    CHECK(model.earlierBoards().size() == 1);

    // The collection and the dashboard read what a made board would have left.
    CHECK(model.totalJewels() == 3);
    const auto reopened = sns::GoalStore::open(fixture.directory.path() / "goals.sns");
    CHECK(reopened.store.data().jewels == 3);
    CHECK(reopened.store.data().boards_cleared == 1);
    CHECK(reopened.store.data().words.size() >= 3);
}

TEST_CASE("a real board left half way is taken up again", "[app][goal]") {
    Fixture fixture;
    const sns::GoalBoard expected = on_real_tiles(sns::Level::starter);
    GoalModel model(fixture.context(1));
    REQUIRE(model.playBoard(3, 3, real_tiles));
    trace(model, expected.targets[0].path);
    REQUIRE(model.foundCount() == 1);

    const int version = model.boardVersion();
    REQUIRE(model.playBoard(3, 3, real_tiles));
    CHECK(model.boardVersion() == version);
    CHECK(model.foundCount() == 1);
    CHECK(model.totalJewels() == 1);

    // Another board takes its place, and the one left is among the earlier boards.
    QStringList other = real_tiles;
    other[0] = "B";
    REQUIRE(model.playBoard(3, 3, other));
    CHECK(model.foundCount() == 0);
    REQUIRE(model.earlierBoards().size() == 1);
    CHECK(model.earlierBoards().first().toMap().value("tiles").toStringList() == real_tiles);
}

TEST_CASE("a real board is played at the level the grown-up has chosen now", "[app][goal]") {
    Fixture fixture;
    GoalModel model(fixture.context(1));
    fixture.goals.store.set_level(sns::Level::open);
    REQUIRE(model.playBoard(3, 3, real_tiles));
    CHECK(model.boardLevel() == "open");
    CHECK(model.targetCount() == 0);
}

TEST_CASE("letters that are not a square board are not played", "[app][goal]") {
    Fixture fixture;
    GoalModel model(fixture.context(1));
    CHECK_FALSE(model.playBoard(3, 3, QStringList{"C", "A"}));
    CHECK_FALSE(model.playBoard(1, 9, real_tiles));
    CHECK_FALSE(model.playBoard(0, 0, {}));
    CHECK(model.state() == "box");

    GoalModel without{sns::app::GoalContext{}};
    CHECK_FALSE(without.playBoard(3, 3, real_tiles));
}

// ---------------------------------------------------------------------------
// The board in play, from one run to the next (sns::PlayStore).

TEST_CASE("a board in play is there when the program opens again", "[app][goal]") {
    Fixture fixture;
    const std::uint32_t seed = seed_with_a_bonus();
    const auto expected = sns::make_goal_board(sources(), 4, sns::Level::starter, seed);
    REQUIRE(expected.has_value());
    const auto bonus = std::ranges::find_if(expected->words, [&](const sns::FoundWord& word) {
        return !std::ranges::contains(expected->targets, word.word, &sns::GoalTarget::word);
    });
    REQUIRE(bonus != expected->words.end());
    QStringList tiles;
    {
        GoalModel model(fixture.context(seed));
        CHECK_FALSE(model.resume());
        model.chooseSize(4);
        deal(model);
        tiles = model.tiles();
        trace(model, expected->targets[0].path);
        trace(model, bonus->path);
        model.askHelp();
        REQUIRE(model.foundCount() == 1);
    }

    fixture.restart();
    GoalModel model(fixture.context(1));
    CHECK(model.state() == "box");
    REQUIRE(model.resume());
    CHECK(model.state() == "playing");
    CHECK(model.tiles() == tiles);
    CHECK(model.boardLevel() == "starter");
    CHECK(model.targetCount() == static_cast<int>(expected->targets.size()));
    CHECK(model.foundCount() == 1);
    CHECK(model.stars() == 1);
    CHECK(model.hintLevel() == 0);
    CHECK(slot_value(model, 0, GoalSlotModel::foundRole).toBool());
    CHECK_FALSE(slot_value(model, 1, GoalSlotModel::foundRole).toBool());
    CHECK_FALSE(model.resume());  // it is on the table already

    // What is found again earns nothing, and the rest clears the board.
    trace(model, expected->targets[0].path);
    CHECK(model.totalJewels() == 1);
    for (std::size_t i = 1; i < expected->targets.size(); ++i) {
        trace(model, expected->targets[i].path);
    }
    CHECK(model.state() == "cleared");
    CHECK(model.totalJewels() == static_cast<int>(expected->targets.size()));
    // The help shown before the program closed still counts.
    CHECK(fixture.goals.store.data().days.back().helped == 1);

    fixture.restart();
    GoalModel after(fixture.context(1));
    CHECK_FALSE(after.resume());
}

TEST_CASE("a board that was put away does not come back", "[app][goal]") {
    Fixture fixture;
    GoalModel model(fixture.context(7));
    deal(model);
    CHECK(fixture.playing.store.data().solo.has_value());
    SECTION("by Back") {
        model.back();
    }
    SECTION("by Finish") {
        model.finish();
    }
    SECTION("while it was shaken") {
        model.back();
        model.start();
        REQUIRE(spin_until([&model] { return model.state() == "shaking"; }));
        CHECK(fixture.playing.store.data().solo.has_value());
        model.back();
    }
    CHECK_FALSE(fixture.playing.store.data().solo.has_value());
    fixture.restart();
    GoalModel after(fixture.context(7));
    CHECK_FALSE(after.resume());
    CHECK(after.state() == "box");
}

TEST_CASE("a real board of the last run is taken up when it is set up again", "[app][goal]") {
    Fixture fixture;
    const sns::GoalBoard expected = on_real_tiles(sns::Level::starter);
    {
        GoalModel solo(fixture.context(7));
        deal(solo);
        GoalModel real(fixture.context(1));
        REQUIRE(real.playBoard(3, 3, real_tiles));
        trace(real, expected.targets[0].path);
        REQUIRE(real.foundCount() == 1);
    }
    fixture.restart();
    // Each of the two is kept apart from the other.
    CHECK(fixture.playing.store.data().solo.has_value());

    SECTION("the same letters") {
        GoalModel real(fixture.context(1));
        REQUIRE(real.playBoard(3, 3, real_tiles));
        CHECK(real.state() == "playing");
        CHECK(real.foundCount() == 1);
        CHECK(real.earlierBoards().isEmpty());
    }
    SECTION("other letters: the one left is among the earlier boards") {
        QStringList other = real_tiles;
        other[0] = "B";
        GoalModel real(fixture.context(1));
        REQUIRE(real.playBoard(3, 3, other));
        CHECK(real.tiles() == other);
        CHECK(real.foundCount() == 0);
        REQUIRE(real.earlierBoards().size() == 1);
        CHECK(real.earlierBoards().first().toMap().value("tiles").toStringList() == real_tiles);
    }
    CHECK(fixture.playing.store.data().solo.has_value());
}

TEST_CASE("clearing the boards takes away the one in play", "[app][goal][parent]") {
    Fixture fixture;
    GoalModel model(fixture.context(7));
    sns::app::ParentController parent;
    parent.useGoalProgress(&fixture.goals.store, &data().lexicon);
    parent.usePlaying(&fixture.playing.store);
    QObject::connect(&parent, &sns::app::ParentController::storeEdited, &model,
                     &GoalModel::storeEdited);
    deal(model);
    REQUIRE(parent.setGoalLevel("explorer"));
    CHECK(model.state() == "playing");  // only a reset ends it

    parent.resetStarsAndStickers();
    CHECK(model.state() == "playing");
    parent.resetBoardsAndFinds();
    CHECK(model.state() == "box");
    CHECK(model.earlierBoards().isEmpty());
    CHECK(fixture.playing.store.data() == sns::PlayData{});
}

TEST_CASE("the game and the parent area say when nothing is saved", "[app][goal][parent]") {
    Fixture fixture;
    const std::filesystem::path folder = fixture.directory.path() / "later";
    fixture.goals = sns::GoalStore::open(folder / "goals.sns");
    fixture.playing = sns::PlayStore::open(folder / "playing.sns");
    std::ofstream(folder) << "a file, where the directory should be";

    sns::OpenResult settings = sns::Store::open(fixture.directory.path() / "store.sns");
    sns::app::ParentController parent;
    parent.useStore(&settings.store, settings.status);
    parent.useGoalProgress(&fixture.goals.store, &data().lexicon);
    parent.usePlaying(&fixture.playing.store);
    CHECK(parent.storeNote().isEmpty());

    GoalModel model(fixture.context(7));
    QObject::connect(&parent, &sns::app::ParentController::storeEdited, &model,
                     &GoalModel::storeEdited);
    CHECK_FALSE(model.saveFailed());
    deal(model);
    CHECK(model.saveFailed());
    CHECK_FALSE(parent.retrySave());
    CHECK(parent.storeNote() == "unsaved");

    REQUIRE(std::filesystem::remove(folder));
    CHECK(parent.retrySave());
    CHECK(parent.storeNote().isEmpty());
    CHECK_FALSE(model.saveFailed());
    CHECK(model.state() == "playing");
    CHECK(sns::PlayStore::open(folder / "playing.sns").store.data().solo.has_value());
}
