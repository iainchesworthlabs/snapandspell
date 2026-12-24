// SPDX-License-Identifier: GPL-3.0-or-later
#include "quick_goals.hpp"

#include <QQmlEngine>
#include <QVariantMap>
#include <algorithm>
#include <filesystem>
#include <span>
#include <utility>

#include "goal_context.hpp"
#include "qt_text.hpp"
#include "sns/calendar.hpp"
#include "sns/goal_board.hpp"

namespace {

struct Data {
    sns::Lexicon lexicon;
    sns::DiceSets dice;
    sns::Dictionary dictionary;
};

// The shipped lists and dice, loaded once. A suite cannot run without them.
const Data& data() {
    static const Data loaded = [] {
        const std::filesystem::path root{SNS_QUICK_DATA_DIRECTORY};
        auto lexicon = sns::Lexicon::load_directory(root / "lexicon");
        auto dice = sns::DiceSets::load_directory(root / "dice");
        if (!lexicon || !dice) {
            qFatal("The children's lists or the dice could not be read from the source tree.");
        }
        sns::Dictionary dictionary;
        for (const sns::LexiconWord& entry : lexicon->words()) {
            static_cast<void>(dictionary.insert(entry.word));
        }
        return Data{*std::move(lexicon), *std::move(dice), std::move(dictionary)};
    }();
    return loaded;
}

sns::GoalSources sources() {
    return {data().dictionary, data().lexicon, data().dice};
}

QVariantList indices(std::span<const sns::Position> path, int columns) {
    QVariantList list;
    for (const sns::Position& position : path) {
        list.append(static_cast<int>(position.row) * columns + static_cast<int>(position.column));
    }
    return list;
}

QVariantList goal_answers(const std::vector<sns::GoalTarget>& targets, int columns) {
    QVariantList list;
    for (const sns::GoalTarget& target : targets) {
        QVariantMap answer;
        answer.insert(QStringLiteral("word"), sns::app::to_qstring(target.word).toLower());
        answer.insert(
            QStringLiteral("family"),
            target.category ? sns::app::to_qstring(sns::to_string(*target.category)) : QString{});
        answer.insert(QStringLiteral("path"), indices(target.path, columns));
        list.append(answer);
    }
    return list;
}

}  // namespace

struct QuickGoals::Game {
    sns::Store store = sns::Store::in_memory();
    sns::GoalStore progress = sns::GoalStore::in_memory();
    sns::PlayStore playing = sns::PlayStore::in_memory();
    std::unique_ptr<sns::app::GoalModel> model;
};

QuickGoals::QuickGoals(QObject* parent) : QObject(parent) {}

QuickGoals::~QuickGoals() = default;

void QuickGoals::reset() {}

sns::app::GoalModel* QuickGoals::make(int seed, const QString& level, int size) {
    sns::app::GoalModel* model = add(std::make_unique<Game>(), seed);
    model->setLevel(level);
    model->chooseSize(size);
    return model;
}

sns::app::GoalModel* QuickGoals::reopened(sns::app::GoalModel* game) {
    const auto from =
        std::ranges::find(games_, game, [](const auto& each) { return each->model.get(); });
    if (from == games_.end()) {
        return nullptr;
    }
    auto next = std::make_unique<Game>();
    next->store = (*from)->store;
    next->progress = (*from)->progress;
    next->playing = (*from)->playing;
    return add(std::move(next), 1);
}

sns::app::GoalModel* QuickGoals::makeUnsaved(int seed) {
    auto game = std::make_unique<Game>();
    // A directory is no file to write, wherever the suite runs.
    game->progress =
        sns::GoalStore::open(std::filesystem::path{SNS_QUICK_DATA_DIRECTORY} / "lexicon").store;
    return add(std::move(game), seed);
}

sns::app::GoalModel* QuickGoals::add(std::unique_ptr<Game> game, int seed) {
    const sns::app::GoalContext context{.dictionary = &data().dictionary,
                                        .lexicon = &data().lexicon,
                                        .dice = &data().dice,
                                        .progress = &game->progress,
                                        .store = &game->store,
                                        .playing = &game->playing,
                                        .today = [] { return sns::day_from_civil(2026, 10, 16); },
                                        .seed = static_cast<std::uint32_t>(seed)};
    game->model = std::make_unique<sns::app::GoalModel>(context);
    sns::app::GoalModel* model = game->model.get();
    QQmlEngine::setObjectOwnership(model, QQmlEngine::CppOwnership);
    games_.push_back(std::move(game));
    return model;
}

QVariantList QuickGoals::answers(sns::app::GoalModel* game) const {
    const auto level = sns::level_from_string(sns::app::to_utf8(game->boardLevel()));
    if (!level) {
        return {};
    }
    const auto board = sns::make_goal_board(sources(), static_cast<std::size_t>(game->columns()),
                                            *level, game->seed());
    if (!board) {
        return {};
    }
    return goal_answers(board->targets, game->columns());
}

int QuickGoals::seedWith(const QString& level, int size, int goalWords, int bonusWords,
                         int last) const {
    const auto parsed = sns::level_from_string(sns::app::to_utf8(level));
    if (!parsed || size < 1) {
        return -1;
    }
    for (int seed = 1; seed <= last; ++seed) {
        const auto board = sns::make_goal_board(sources(), static_cast<std::size_t>(size), *parsed,
                                                static_cast<std::uint32_t>(seed));
        if (!board || board->targets.size() < static_cast<std::size_t>(goalWords)) {
            continue;
        }
        const auto bonus =
            std::ranges::count_if(board->words, [&board](const sns::FoundWord& found) {
                return std::ranges::find(board->targets, found.word, &sns::GoalTarget::word) ==
                       board->targets.end();
            });
        if (bonus >= bonusWords) {
            return seed;
        }
    }
    return -1;
}

QVariantList QuickGoals::answersOn(sns::app::GoalModel* game) const {
    const auto level = sns::level_from_string(sns::app::to_utf8(game->boardLevel()));
    if (!level) {
        return {};
    }
    std::string letters;
    const QStringList tiles = game->tiles();
    for (qsizetype i = 0; i < tiles.size(); ++i) {
        if (i > 0) {
            letters += i % game->columns() == 0 ? '/' : ' ';
        }
        letters += sns::app::to_utf8(tiles.at(i));
    }
    const auto board = sns::Board::parse(letters);
    if (!board) {
        return {};
    }
    return goal_answers(sns::goal_board_on(sources(), *board, *level).targets, game->columns());
}

QVariantList QuickGoals::bonusAnswers(sns::app::GoalModel* game) const {
    QVariantList list;
    const auto level = sns::level_from_string(sns::app::to_utf8(game->boardLevel()));
    if (!level) {
        return list;
    }
    const auto board = sns::make_goal_board(sources(), static_cast<std::size_t>(game->columns()),
                                            *level, game->seed());
    if (!board) {
        return list;
    }
    for (const sns::FoundWord& found : board->words) {
        if (std::ranges::find(board->targets, found.word, &sns::GoalTarget::word) !=
            board->targets.end()) {
            continue;
        }
        QVariantMap answer;
        answer.insert(QStringLiteral("word"), sns::app::to_qstring(found.word).toLower());
        answer.insert(QStringLiteral("path"), indices(found.path, game->columns()));
        list.append(answer);
    }
    return list;
}
