// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <memory>
#include <vector>

#include "goal_model.hpp"

// Goal-word play for the Qt Quick Test suites: a GoalModel as the program makes
// it, over the shipped children's lists and dice (the lists' words are also the
// dictionary, which a Debug build loads far faster than the English one) and
// stores that are never written. The QML name is `goals`.
//
//   const game = goals.make(7, "starter", 3)   // a seed, a level, a size
//   game.start()
//   for (const answer of goals.answers(game))  // the goal words and their paths
//       ...
class QuickGoals final : public QObject {
    Q_OBJECT

public:
    explicit QuickGoals(QObject* parent = nullptr);
    ~QuickGoals() override;

    // Forgets the settings and progress of the last test function. The models
    // already made are kept: a screen being destroyed may still hold one.
    void reset();

    // A new game in the box, whose first board is the one the seed makes.
    Q_INVOKABLE sns::app::GoalModel* make(int seed, const QString& level, int size);

    // The program closed and opened again: a new game over what `game` kept. It is
    // in the box until resume() is called, as Main.qml does.
    Q_INVOKABLE sns::app::GoalModel* reopened(sns::app::GoalModel* game);

    // A starter game of size 3 whose progress cannot be saved.
    Q_INVOKABLE sns::app::GoalModel* makeUnsaved(int seed);

    // The first board of a game made here: its goal words in slot order, each a
    // map of `word` (lower-case), `family` ("" for none) and `path` (tile
    // indices), and the other words of the board, `word` and `path`.
    Q_INVOKABLE QVariantList answers(sns::app::GoalModel* game) const;
    Q_INVOKABLE QVariantList bonusAnswers(sns::app::GoalModel* game) const;

    // The first seed from 1 to `last` whose board of that level and size has at least `goalWords`
    // goal words and `bonusWords` other words, or -1: a search over the library alone, for a test
    // that needs a board that is not every board's.
    Q_INVOKABLE int seedWith(const QString& level, int size, int goalWords, int bonusWords,
                             int last = 400) const;

    // The goal words of the real board on the table (GoalModel::playBoard), as
    // `answers` gives them.
    Q_INVOKABLE QVariantList answersOn(sns::app::GoalModel* game) const;

private:
    struct Game;
    sns::app::GoalModel* add(std::unique_ptr<Game> game, int seed);

    std::vector<std::unique_ptr<Game>> games_;
};
