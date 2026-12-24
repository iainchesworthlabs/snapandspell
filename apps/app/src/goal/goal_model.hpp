// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QtQml/qqmlregistration.h>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <cstdint>
#include <memory>
#include <optional>
#include <span>

#include "goal_board_job.hpp"
#include "goal_context.hpp"
#include "goal_slot_model.hpp"
#include "path_tracer.hpp"
#include "sns/goal_session.hpp"
#include "sns/settings.hpp"

namespace sns::app {

// What a goal-word play screen binds to (docs/architecture.md, "Goal-word
// play"). The rules are the library's (sns::GoalSession); what a find earns is
// kept in the goal-word progress (sns::GoalStore). It turns the touch input
// into paths and plays nothing: a moment that wants a sound is a
// `cue`.
//
//   box ──start()──▶ making ──(board made)──▶ shaking ──sceneSettled()──▶ playing
//    ▲                                                                      │
//    │                       last goal word ──▶ cleared ──celebrated()──▶ resting
//    └──────────────── again() ◀──────────────────── finish() ◀─────────────┘
//
// playBoard() puts a real board a grown-up confirmed on the table, with no box
// and no shake: any state -> playing. It is played and kept as a made one is.
//
// resume() puts back the board Solo Play had in play when the program last closed:
// box -> playing, with no box and no shake. A board in play is kept from when it is
// made until it is cleared, finished or left (sns/play_store.hpp).
//
// back() returns to the box from making, shaking or playing. Nothing waits for a
// word to be shown: a find is counted as the path is handed in, and the next
// path may begin at once.
//
// Tile indices are row * columns + column, from the top left.
class GoalModel : public QObject {
    Q_OBJECT
    QML_ELEMENT

    // False when the program has no children's lists to make a board from.
    Q_PROPERTY(bool available READ available CONSTANT)
    // "box", "making", "shaking", "playing", "cleared" or "resting".
    Q_PROPERTY(QString state READ state NOTIFY stateChanged)

    // "starter", "explorer" or "open": the parent's choice, kept between runs.
    // Setting it changes the next board, not one in play.
    Q_PROPERTY(QString level READ level WRITE setLevel NOTIFY levelChanged)
    Q_PROPERTY(QStringList levels READ levels CONSTANT)

    // The size of the next board, 3 to 6, and those offered.
    Q_PROPERTY(int boardSize READ boardSize NOTIFY sizeChanged)
    Q_PROPERTY(QVariantList sizes READ sizes CONSTANT)

    // The board on the table. `faces` (the six faces of the die on each tile) and
    // `up` are empty when the dice cannot show the board; the scene then draws
    // each tile's letters.
    Q_PROPERTY(int rows READ rows NOTIFY boardChanged)
    Q_PROPERTY(int columns READ columns NOTIFY boardChanged)
    Q_PROPERTY(QStringList tiles READ tiles NOTIFY boardChanged)
    Q_PROPERTY(QVariantList faces READ faces NOTIFY boardChanged)
    Q_PROPERTY(QVariantList up READ up NOTIFY boardChanged)
    Q_PROPERTY(uint seed READ seed NOTIFY boardChanged)
    Q_PROPERTY(int boardVersion READ boardVersion NOTIFY boardChanged)
    // The level of the board on the table, which `level` may since have left.
    Q_PROPERTY(QString boardLevel READ boardLevel NOTIFY boardChanged)

    // The path being made.
    Q_PROPERTY(QVariantList path READ path NOTIFY pathChanged)
    Q_PROPERTY(bool pointerDown READ pointerDown NOTIFY pointerDownChanged)

    // The slot row (GoalSlotModel's roles), and how far the board has got. A
    // board earns a jewel for each goal word and a star for each bonus word.
    Q_PROPERTY(sns::app::GoalSlotModel* goalSlots READ goalSlots CONSTANT)
    Q_PROPERTY(int targetCount READ targetCount NOTIFY progressChanged)
    Q_PROPERTY(int foundCount READ foundCount NOTIFY progressChanged)
    Q_PROPERTY(QStringList bonusWords READ bonusWords NOTIFY progressChanged)
    Q_PROPERTY(int jewels READ jewels NOTIFY progressChanged)
    Q_PROPERTY(int stars READ stars NOTIFY progressChanged)

    // The help. `helpLevel` is the parent's "off", "start" or "two". `hintLevel`
    // is the rung showing: 0 none, 1 the start tile and the clue, 2 the first
    // two tiles, 3 every tile of the word (only with one word left, or in showFirstWord). The help
    // also comes by itself after a few bonus words, and a board with one word
    // left is finished with the child after a few more (askHelp, bringHelp);
    // neither happens when the parent has help off. The clue is `hintFamily` ("" is "a word") and
    // `hintLetters`; `hintSlot` is -1 on an Open board.
    Q_PROPERTY(QString helpLevel READ helpLevel WRITE setHelpLevel NOTIFY helpChanged)
    Q_PROPERTY(bool helpAllowed READ helpAllowed NOTIFY helpChanged)
    Q_PROPERTY(int hintLevel READ hintLevel NOTIFY helpChanged)
    Q_PROPERTY(QVariantList hintTiles READ hintTiles NOTIFY helpChanged)
    Q_PROPERTY(int hintSlot READ hintSlot NOTIFY helpChanged)
    Q_PROPERTY(QString hintFamily READ hintFamily NOTIFY helpChanged)
    Q_PROPERTY(int hintLetters READ hintLetters NOTIFY helpChanged)

    // Everything ever found, for the collection's shelves: one map for each
    // family in the library's order, `family` and `words`, and a last one with
    // family "" for goal words in none. `collectionBonus` is the bonus words.
    Q_PROPERTY(QVariantList collection READ collection NOTIFY collectionChanged)
    Q_PROPERTY(QStringList collectionBonus READ collectionBonus NOTIFY collectionChanged)
    Q_PROPERTY(int totalJewels READ totalJewels NOTIFY collectionChanged)
    Q_PROPERTY(int totalStars READ totalStars NOTIFY collectionChanged)

    // The last boards left behind, newest first, for the earlier-boards sheet:
    // `rows`, `columns`, `tiles`, `words` (how many were found), `found` (each
    // find's family, "" for a goal word in none and "bonus" for a bonus word) and
    // `order`, which is larger for a board left later. They are kept in the goal
    // progress file (sns/goal_store.hpp) and so are the same for every GoalModel
    // that shares it, made boards and real ones, and survive a restart. A board
    // with nothing found on it is not listed.
    Q_PROPERTY(QVariantList earlierBoards READ earlierBoards NOTIFY earlierBoardsChanged)

    // The progress, or the board in play, could not be written to its file.
    Q_PROPERTY(bool saveFailed READ saveFailed NOTIFY saveFailedChanged)

public:
    explicit GoalModel(QObject* parent = nullptr);
    explicit GoalModel(GoalContext context, QObject* parent = nullptr);
    ~GoalModel() override;

    [[nodiscard]] bool available() const noexcept { return context_.complete(); }
    [[nodiscard]] QString state() const;
    [[nodiscard]] QString level() const;
    void setLevel(const QString& level);
    [[nodiscard]] QStringList levels() const;
    [[nodiscard]] int boardSize() const noexcept { return size_; }
    [[nodiscard]] QVariantList sizes() const;
    [[nodiscard]] int rows() const;
    [[nodiscard]] int columns() const;
    [[nodiscard]] QStringList tiles() const { return tiles_; }
    [[nodiscard]] QVariantList faces() const { return faces_; }
    [[nodiscard]] QVariantList up() const { return up_; }
    [[nodiscard]] uint seed() const noexcept { return board_seed_; }
    [[nodiscard]] int boardVersion() const noexcept { return board_version_; }
    [[nodiscard]] QString boardLevel() const;
    [[nodiscard]] QVariantList path() const;
    [[nodiscard]] bool pointerDown() const { return tracer_.pointerDown(); }
    [[nodiscard]] GoalSlotModel* goalSlots() noexcept { return &slot_model_; }
    [[nodiscard]] int targetCount() const;
    [[nodiscard]] int foundCount() const;
    [[nodiscard]] QStringList bonusWords() const;
    [[nodiscard]] int jewels() const { return foundCount(); }
    [[nodiscard]] int stars() const;
    [[nodiscard]] QString helpLevel() const;
    void setHelpLevel(const QString& level);
    [[nodiscard]] bool helpAllowed() const noexcept { return help_level_ != sns::HelpLevel::off; }
    [[nodiscard]] int hintLevel() const noexcept { return hint_level_; }
    [[nodiscard]] QVariantList hintTiles() const;
    [[nodiscard]] int hintSlot() const;
    [[nodiscard]] QString hintFamily() const;
    [[nodiscard]] int hintLetters() const;
    [[nodiscard]] QVariantList collection() const;
    [[nodiscard]] QStringList collectionBonus() const;
    [[nodiscard]] int totalJewels() const;
    [[nodiscard]] int totalStars() const;
    [[nodiscard]] QVariantList earlierBoards() const;
    [[nodiscard]] bool saveFailed() const noexcept { return save_failed_; }

    // --- the box
    // 3 to 6; kept in the settings as the size to offer next. Only in the box.
    Q_INVOKABLE void chooseSize(int size);
    // Makes a board at `level` and `boardSize`. From the box, or from resting
    // (Play again). The state is `making` until the board is ready, then
    // `shaking` and boardReady(); boardFailed() and the box if it cannot be.
    Q_INVOKABLE void start();
    // The scene's dice are still: shaking -> playing.
    Q_INVOKABLE void sceneSettled();

    // Puts back the board that was in play when the program last closed, with
    // what was found on it. Only in the box; false when there is none.
    Q_INVOKABLE bool resume();

    // --- a real board
    // Plays the board of these letters, at the parent's level, with the goal
    // words it holds (sns::goal_board_on). The board already being played, in this
    // run or the last, is taken up where it was left. False, and nothing changed, when the model is
    // not available or the letters are not a square board.
    Q_INVOKABLE bool playBoard(int rows, int columns, const QStringList& letters);

    // --- making a word. Pixels from the board's top left.
    Q_INVOKABLE void setGeometry(qreal tile, qreal gap);
    Q_INVOKABLE void pressAt(qreal x, qreal y);
    Q_INVOKABLE void moveTo(qreal x, qreal y);
    Q_INVOKABLE void releaseAt(qreal x, qreal y, bool inside);
    Q_INVOKABLE void tapTile(int index);
    Q_INVOKABLE void done();
    Q_INVOKABLE void removeLast();
    Q_INVOKABLE void clearPath();

    // --- help
    // The next rung: the start tile and clue of the next word, then (when the
    // parent allows two letters) the second tile, then put away.
    Q_INVOKABLE void askHelp();
    // The first game's guide: the whole of the next word lit at once (rung 3), with the start
    // tile alone where the parent allows no more. Nothing with help off or no word to find.
    Q_INVOKABLE void showFirstWord();
    // The clue for one empty slot, which the child has tapped.
    Q_INVOKABLE void askAbout(int slot);

    // --- the ways on and out
    // The celebration is over: cleared -> resting.
    Q_INVOKABLE void celebrated();
    // The child has had enough of this board: playing -> resting.
    Q_INVOKABLE void finish();
    // resting -> box.
    Q_INVOKABLE void again();
    // Leaves the board: making, shaking or playing -> box.
    Q_INVOKABLE void back();

    // The parent changed a setting or reset what is kept
    // (ParentController::storeEdited): reads the level, help and size again. A
    // board in play that the reset took away goes back to the box.
    Q_INVOKABLE void storeEdited();

signals:
    void stateChanged();
    void levelChanged();
    void sizeChanged();
    void boardChanged();
    void pathChanged();
    void pointerDownChanged();
    void progressChanged();
    void helpChanged();
    void collectionChanged();
    void earlierBoardsChanged();
    void saveFailedChanged();

    // A new board is on the table (the state is `shaking`).
    void boardReady();
    void boardFailed();

    // What a path handed in did. `path` is its tiles; words are lower-case.
    // A goal word: `slot` fills; `cleared` when it was the last.
    void goalFound(int slot, const QString& word, const QString& family, const QVariantList& path,
                   bool cleared);
    // Another real word: a star. `cleared` only on an Open board.
    void bonusFound(const QString& word, const QVariantList& path, bool cleared);
    // Found before on this board. `slot` is -1 for a bonus word.
    void alreadyFound(const QString& word, int slot, const QVariantList& path);
    // Pip filled the last slot with the child after many bonus words and no goal
    // word: the board is cleared, no jewel is earned and nothing is added to the
    // collection.
    void goalRescued(int slot, const QString& word, const QString& family);
    void notAWord(const QVariantList& path);

    // "rattle", "tile" (detail: its letters), "word" (a goal word), "bonus" (a
    // bonus word), "cleared".
    void cue(const QString& kind, const QString& detail);

private:
    enum class State { box, making, shaking, playing, cleared, resting };

    void setState(State state);
    void boardMade(GoalBoardResult result);
    // The board's session, tiles and slots; the caller says what happens next.
    void putOnTable(sns::GoalSession session);
    // The board of the last run, made or real, back on the table. False when none is kept.
    bool putBack(bool real);
    // Keeps the board on the table as it stands, for the next run.
    void keepBoard();
    // The board on the table is no longer in play.
    void dropBoard();
    [[nodiscard]] const std::optional<sns::BoardInPlay>& keptBoard() const;
    void applyEvent(PathTracer::Event event);
    void submitPath();
    void resetTracer();
    void clearHelp();
    void showHint(int level);
    // After a bonus word: brings the help (or the rescue) when it is due.
    void bringHelp();
    void rescue();
    void readStores();
    // Puts the board on the table at the head of `earlierBoards`.
    void rememberBoard();
    void refreshSaveStatus();
    [[nodiscard]] QVariantList indices(std::span<const Position> path) const;
    [[nodiscard]] QString lettersAt(Position position) const;
    [[nodiscard]] sns::GoalSources sources() const;

    GoalContext context_;
    GoalSlotModel slot_model_;
    State state_ = State::box;
    sns::Level level_ = sns::Level::starter;
    int size_ = 3;
    sns::HelpLevel help_level_ = sns::HelpLevel::two_letters;
    int hint_level_ = 0;

    std::uint32_t next_seed_ = 1;
    std::uint32_t board_seed_ = 0;
    int board_version_ = 0;
    sns::RecentTargets recent_;
    std::unique_ptr<GoalBoardJob> job_;
    // Which job is the one waited for.
    std::uint64_t job_serial_ = 0;
    std::optional<sns::GoalSession> session_;

    // The board on the table is a real one.
    bool real_ = false;
    // It is among the boards in play that are kept (context_.playing).
    bool kept_ = false;
    QStringList tiles_;
    QVariantList faces_;
    QVariantList up_;
    PathTracer tracer_;
    std::size_t last_path_size_ = 0;
    bool save_failed_ = false;
};

}  // namespace sns::app
