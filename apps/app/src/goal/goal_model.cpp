// SPDX-License-Identifier: GPL-3.0-or-later
#include "goal_model.hpp"

#include <QVariantMap>
#include <algorithm>
#include <cctype>
#include <random>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

#include "board_from_tiles.hpp"
#include "qt_text.hpp"
#include "sns/deal.hpp"
#include "sns/dice.hpp"

namespace sns::app {
namespace {

// A goal word in no family is "_" in the file, which cannot hold an empty word.
constexpr std::string_view no_family_in_file = "_";
constexpr std::string_view bonus_in_file = "bonus";

[[nodiscard]] QStringList tiles_of(const sns::Board& board) {
    QStringList tiles;
    for (std::size_t row = 0; row < board.rows(); ++row) {
        for (std::size_t column = 0; column < board.columns(); ++column) {
            tiles.append(to_qstring(board.tile({row, column})));
        }
    }
    return tiles;
}

// A word as the screens show it: the library's are upper-case.
[[nodiscard]] QString shown(std::string_view word) {
    return to_qstring(word).toLower();
}

[[nodiscard]] QString family_key(const std::optional<sns::Category>& category) {
    return category ? to_qstring(sns::to_string(*category)) : QString{};
}

[[nodiscard]] QStringList string_list(const std::vector<std::string>& words) {
    QStringList list;
    list.reserve(static_cast<qsizetype>(words.size()));
    for (const std::string& word : words) {
        list.append(to_qstring(word));
    }
    return list;
}

}  // namespace

GoalModel::GoalModel(QObject* parent) : GoalModel(installed_goal_context(), parent) {}

GoalModel::GoalModel(GoalContext context, QObject* parent)
    : QObject(parent), context_(std::move(context)) {
    if (!available()) {
        return;
    }
    next_seed_ = context_.seed ? *context_.seed : std::random_device{}();
    readStores();
    refreshSaveStatus();
}

GoalModel::~GoalModel() = default;

sns::GoalSources GoalModel::sources() const {
    return {*context_.dictionary, *context_.lexicon, *context_.dice};
}

QString GoalModel::state() const {
    switch (state_) {
        case State::box:
            return QStringLiteral("box");
        case State::making:
            return QStringLiteral("making");
        case State::shaking:
            return QStringLiteral("shaking");
        case State::playing:
            return QStringLiteral("playing");
        case State::cleared:
            return QStringLiteral("cleared");
        case State::resting:
            return QStringLiteral("resting");
    }
    return QStringLiteral("box");
}

void GoalModel::setState(State state) {
    if (state != state_) {
        state_ = state;
        emit stateChanged();
    }
}

void GoalModel::readStores() {
    const sns::Level level = context_.progress->data().level;
    if (level != level_) {
        level_ = level;
        emit levelChanged();
    }
    const sns::Settings& settings = context_.store->settings();
    const int size = std::clamp(settings.board_size, static_cast<int>(sns::smallest_goal_size),
                                static_cast<int>(sns::largest_goal_size));
    if (size != size_) {
        size_ = size;
        emit sizeChanged();
    }
    if (settings.help != help_level_) {
        help_level_ = settings.help;
        if (help_level_ == sns::HelpLevel::off) {
            clearHelp();
        }
        emit helpChanged();
    }
}

void GoalModel::storeEdited() {
    if (!available()) {
        return;
    }
    readStores();
    if (kept_ && !keptBoard() && (state_ == State::shaking || state_ == State::playing)) {
        kept_ = false;
        clearHelp();
        clearPath();
        setState(State::box);
    }
    // The parent may have reset what is kept, and the earlier boards go with the collection.
    emit earlierBoardsChanged();
    emit collectionChanged();
    refreshSaveStatus();
}

QString GoalModel::level() const {
    return to_qstring(sns::to_string(level_));
}

void GoalModel::setLevel(const QString& level) {
    const auto parsed = sns::level_from_string(to_utf8(level));
    if (!parsed || *parsed == level_ || !available()) {
        return;
    }
    level_ = *parsed;
    context_.progress->set_level(level_);
    emit levelChanged();
    refreshSaveStatus();
}

QStringList GoalModel::levels() const {
    return {to_qstring(sns::to_string(sns::Level::starter)),
            to_qstring(sns::to_string(sns::Level::explorer)),
            to_qstring(sns::to_string(sns::Level::open))};
}

QVariantList GoalModel::sizes() const {
    QVariantList list;
    for (std::size_t size = sns::smallest_goal_size; size <= sns::largest_goal_size; ++size) {
        list.append(static_cast<int>(size));
    }
    return list;
}

void GoalModel::chooseSize(int size) {
    if (!available() || state_ != State::box || size == size_ ||
        size < static_cast<int>(sns::smallest_goal_size) ||
        size > static_cast<int>(sns::largest_goal_size)) {
        return;
    }
    size_ = size;
    sns::Settings settings = context_.store->settings();
    settings.board_size = size;
    context_.store->update_settings(settings);
    emit sizeChanged();
    refreshSaveStatus();
}

// --- making a board -----------------------------------------------------------

void GoalModel::start() {
    if (!available() || (state_ != State::box && state_ != State::resting)) {
        return;
    }
    clearHelp();
    clearPath();
    board_seed_ = next_seed_;
    next_seed_ = sns::next_deal_seed(next_seed_);
    const std::uint64_t serial = ++job_serial_;
    job_ = start_goal_board_job({.sources = sources(),
                                 .size = static_cast<std::size_t>(size_),
                                 .level = level_,
                                 .seed = board_seed_,
                                 .recent = recent_},
                                [this, serial](GoalBoardResult result) {
                                    if (serial == job_serial_) {
                                        boardMade(std::move(result));
                                    }
                                });
    setState(State::making);
}

void GoalModel::boardMade(GoalBoardResult result) {
    // The job is not destroyed here, from inside its own call; the next start
    // or the model's end does that.
    if (state_ != State::making) {
        return;
    }
    if (!result) {
        setState(State::box);
        emit boardFailed();
        return;
    }
    real_ = false;
    std::vector<std::string> targets;
    for (const sns::GoalTarget& target : result->targets) {
        targets.push_back(target.word);
    }
    recent_.record(targets);

    // The dice that show this board, for the scene to tumble. A goal board was
    // not rolled, and not every one can be shown by the dice: then there are no
    // faces, and none are made up.
    faces_.clear();
    up_.clear();
    if (const sns::DiceSet* dice = context_.dice->find(result->board.rows())) {
        if (const auto placements = sns::place_dice(*dice, result->board, board_seed_)) {
            for (const sns::Placement& placement : *placements) {
                faces_.append(QVariant(string_list(dice->die(placement.die))));
                up_.append(static_cast<int>(placement.face));
            }
        }
    }

    putOnTable({sources(), *std::move(result)});
    keepBoard();
    refreshSaveStatus();
    setState(State::shaking);
    emit boardReady();
    emit cue(QStringLiteral("rattle"), {});
}

void GoalModel::putOnTable(sns::GoalSession session) {
    session_.emplace(std::move(session));
    const sns::GoalBoard& made = session_->board();

    std::vector<GoalSlotModel::Slot> slots_made;
    for (std::size_t slot = 0; slot < made.targets.size(); ++slot) {
        const sns::GoalTarget& target = made.targets[slot];
        slots_made.push_back(
            {shown(target.word), family_key(target.category), session_->found(slot)});
    }
    tiles_ = tiles_of(made.board);
    ++board_version_;
    resetTracer();
    slot_model_.reset(std::move(slots_made));
    emit boardChanged();
    emit progressChanged();
}

const std::optional<sns::BoardInPlay>& GoalModel::keptBoard() const {
    static const std::optional<sns::BoardInPlay> none;
    if (context_.playing == nullptr) {
        return none;
    }
    const sns::PlayData& kept = context_.playing->data();
    return real_ ? kept.real : kept.solo;
}

void GoalModel::keepBoard() {
    if (context_.playing == nullptr || !session_) {
        return;
    }
    sns::BoardInPlay board = sns::board_in_play(*session_);
    if (real_) {
        context_.playing->keep_real(std::move(board));
    } else {
        context_.playing->keep_solo(std::move(board));
    }
    kept_ = keptBoard().has_value();
}

void GoalModel::dropBoard() {
    if (context_.playing == nullptr) {
        return;
    }
    if (real_) {
        context_.playing->keep_real(std::nullopt);
    } else {
        context_.playing->keep_solo(std::nullopt);
    }
    kept_ = false;
}

bool GoalModel::putBack(bool real) {
    real_ = real;
    if (!keptBoard()) {
        return false;
    }
    std::optional<sns::GoalSession> session = sns::resume_board(sources(), *keptBoard());
    if (!session) {
        dropBoard();
        refreshSaveStatus();
        return false;
    }
    board_seed_ = 0;
    faces_.clear();
    up_.clear();
    kept_ = true;
    putOnTable(*std::move(session));
    setState(State::playing);
    return true;
}

bool GoalModel::resume() {
    if (!available() || state_ != State::box || !putBack(false)) {
        return false;
    }
    std::vector<std::string> targets;
    for (const sns::GoalTarget& target : session_->board().targets) {
        targets.push_back(target.word);
    }
    recent_.record(targets);
    return true;
}

bool GoalModel::playBoard(int rows, int columns, const QStringList& letters) {
    if (!available() || rows != columns) {
        return false;
    }
    std::optional<sns::Board> board = board_from_tiles(rows, columns, letters);
    if (!board) {
        return false;
    }
    readStores();
    // A real board of the last run is on the table as if it had never left it.
    if (state_ != State::playing) {
        putBack(true);
    }
    if (state_ == State::playing) {
        if (real_ && session_ && session_->board().level == level_ && tiles_ == tiles_of(*board)) {
            clearPath();
            return true;
        }
        rememberBoard();
        dropBoard();
    }
    // A board being made is no longer waited for.
    ++job_serial_;
    job_.reset();
    clearHelp();
    clearPath();
    real_ = true;
    board_seed_ = 0;
    faces_.clear();
    up_.clear();
    putOnTable({sources(), sns::goal_board_on(sources(), std::move(*board), level_)});
    keepBoard();
    refreshSaveStatus();
    setState(State::playing);
    return true;
}

void GoalModel::sceneSettled() {
    if (state_ == State::shaking) {
        setState(State::playing);
    }
}

int GoalModel::rows() const {
    return session_ ? static_cast<int>(session_->board().board.rows()) : 0;
}

int GoalModel::columns() const {
    return session_ ? static_cast<int>(session_->board().board.columns()) : 0;
}

QString GoalModel::boardLevel() const {
    return session_ ? to_qstring(sns::to_string(session_->board().level)) : QString{};
}

// --- making a word ------------------------------------------------------------

QVariantList GoalModel::indices(std::span<const Position> path) const {
    QVariantList list;
    const auto width = static_cast<std::size_t>(columns());
    for (const Position& position : path) {
        list.append(static_cast<int>(position.row * width + position.column));
    }
    return list;
}

QString GoalModel::lettersAt(Position position) const {
    if (!session_ || !session_->board().board.contains(position)) {
        return {};
    }
    return to_qstring(session_->board().board.tile(position));
}

QVariantList GoalModel::path() const {
    return indices(tracer_.path());
}

void GoalModel::resetTracer() {
    const auto height = static_cast<std::size_t>(rows());
    const auto width = static_cast<std::size_t>(columns());
    tracer_.setBoard(height, width, std::vector<bool>(height * width, true));
    last_path_size_ = 0;
    emit pathChanged();
}

void GoalModel::setGeometry(qreal tile, qreal gap) {
    tracer_.setGeometry(tile, gap);
}

void GoalModel::applyEvent(PathTracer::Event event) {
    switch (event) {
        case PathTracer::Event::none:
            return;
        case PathTracer::Event::changed:
        case PathTracer::Event::cancelled: {
            // Each tile that joined sounds its letter.
            const std::size_t length = tracer_.path().size();
            for (std::size_t i = last_path_size_; i < length; ++i) {
                emit cue(QStringLiteral("tile"), lettersAt(tracer_.path()[i]));
            }
            last_path_size_ = length;
            emit pathChanged();
            return;
        }
        case PathTracer::Event::submit:
            submitPath();
            return;
    }
}

void GoalModel::submitPath() {
    const std::vector<Position> path = tracer_.path();
    const QVariantList traced = indices(path);
    tracer_.clear();
    last_path_size_ = 0;
    emit pathChanged();
    if (!session_) {
        return;
    }

    const sns::GoalPlay play = session_->trace(path);
    const QString word = shown(play.word);
    const int slot = play.target ? static_cast<int>(*play.target) : -1;
    switch (play.find) {
        case sns::GoalFind::not_a_word:
            // One tile is a second tap on it, not a try at a word: it is put back
            // and nothing is said.
            if (path.size() > 1) {
                emit notAWord(traced);
            }
            return;
        case sns::GoalFind::already_found:
            emit alreadyFound(word, slot, traced);
            return;
        case sns::GoalFind::target:
        case sns::GoalFind::bonus:
            break;
    }

    // Counted and kept as it is handed in, before anything is drawn.
    const sns::Day today = context_.today();
    if (play.find == sns::GoalFind::target) {
        context_.progress->record_goal(play.word, play.helped, today);
        slot_model_.fill(slot);
    } else {
        context_.progress->record_bonus(play.word, today);
    }
    if (play.cleared) {
        context_.progress->record_cleared(today);
        dropBoard();
    } else {
        keepBoard();
    }
    refreshSaveStatus();
    // A find answers the help it was for.
    if (!session_->lit()) {
        clearHelp();
    }
    emit progressChanged();
    emit collectionChanged();
    if (play.find == sns::GoalFind::target) {
        const sns::GoalTarget& target = session_->board().targets[*play.target];
        emit goalFound(slot, word, family_key(target.category), traced, play.cleared);
    } else {
        emit bonusFound(word, traced, play.cleared);
    }
    // A bonus word has a sound of its own, which says the word too.
    emit cue(play.find == sns::GoalFind::bonus ? QStringLiteral("bonus") : QStringLiteral("word"),
             word);
    if (play.cleared) {
        rememberBoard();
        setState(State::cleared);
        emit cue(QStringLiteral("cleared"), {});
        return;
    }
    // Real words found and the word asked for still not: the help comes to the
    // child, and in the end Pip finishes the board with her.
    if (play.find == sns::GoalFind::bonus) {
        bringHelp();
    }
}

void GoalModel::pressAt(qreal x, qreal y) {
    if (state_ != State::playing) {
        return;
    }
    const bool was_down = tracer_.pointerDown();
    applyEvent(tracer_.press({x, y}));
    if (tracer_.pointerDown() != was_down) {
        emit pointerDownChanged();
    }
}

void GoalModel::moveTo(qreal x, qreal y) {
    if (state_ == State::playing) {
        applyEvent(tracer_.move({x, y}));
    }
}

void GoalModel::releaseAt(qreal x, qreal y, bool inside) {
    const bool was_down = tracer_.pointerDown();
    applyEvent(tracer_.release({x, y}, inside && state_ == State::playing));
    if (tracer_.pointerDown() != was_down) {
        emit pointerDownChanged();
    }
}

void GoalModel::tapTile(int index) {
    const int width = columns();
    if (state_ != State::playing || index < 0 || width == 0) {
        return;
    }
    const auto at = static_cast<std::size_t>(index);
    applyEvent(
        tracer_.tap({at / static_cast<std::size_t>(width), at % static_cast<std::size_t>(width)}));
}

void GoalModel::done() {
    if (state_ == State::playing) {
        applyEvent(tracer_.submit());
    }
}

void GoalModel::removeLast() {
    applyEvent(tracer_.removeLast());
}

void GoalModel::clearPath() {
    const bool was_down = tracer_.pointerDown();
    applyEvent(tracer_.clear());
    if (tracer_.pointerDown() != was_down) {
        emit pointerDownChanged();
    }
}

// --- progress -----------------------------------------------------------------

int GoalModel::targetCount() const {
    return session_ ? static_cast<int>(session_->board().targets.size()) : 0;
}

int GoalModel::foundCount() const {
    return session_ ? static_cast<int>(session_->targets_found()) : 0;
}

QStringList GoalModel::bonusWords() const {
    QStringList list;
    if (session_) {
        for (const std::string& word : session_->bonus_words()) {
            list.append(shown(word));
        }
    }
    return list;
}

int GoalModel::stars() const {
    return session_ ? static_cast<int>(session_->stars()) : 0;
}

QVariantList GoalModel::collection() const {
    QVariantList list;
    if (!available()) {
        return list;
    }
    for (const sns::GoalShelf& shelf :
         sns::goal_shelves(context_.progress->data(), *context_.lexicon)) {
        QVariantMap map;
        map.insert(QStringLiteral("family"), family_key(shelf.category));
        map.insert(QStringLiteral("words"), string_list(shelf.words));
        list.append(map);
    }
    return list;
}

QStringList GoalModel::collectionBonus() const {
    return available() ? string_list(sns::goal_bonus_words(context_.progress->data()))
                       : QStringList{};
}

int GoalModel::totalJewels() const {
    return available() ? static_cast<int>(context_.progress->data().jewels) : 0;
}

int GoalModel::totalStars() const {
    return available() ? static_cast<int>(context_.progress->data().stars) : 0;
}

void GoalModel::refreshSaveStatus() {
    const auto unsaved = [](const auto& store) {
        return store.last_save_error().has_value() ||
               (!store.persistent() && !store.file().empty());
    };
    const bool failed =
        unsaved(*context_.progress) || (context_.playing != nullptr && unsaved(*context_.playing));
    if (failed != save_failed_) {
        save_failed_ = failed;
        emit saveFailedChanged();
    }
}

void GoalModel::rememberBoard() {
    if (!session_ || context_.progress == nullptr) {
        return;
    }
    sns::EarlierBoard board;
    board.rows = static_cast<std::size_t>(rows());
    board.columns = static_cast<std::size_t>(columns());
    for (const QString& tile : tiles_) {
        board.tiles.push_back(to_utf8(tile));
    }
    for (int row = 0; row < slot_model_.count(); ++row) {
        const QModelIndex at = slot_model_.index(row);
        // The word Pip filled in is not one of the child's finds.
        if (slot_model_.data(at, GoalSlotModel::foundRole).toBool() &&
            !slot_model_.data(at, GoalSlotModel::rescuedRole).toBool()) {
            const QString family = slot_model_.data(at, GoalSlotModel::familyRole).toString();
            board.found.push_back(family.isEmpty() ? std::string{no_family_in_file}
                                                   : to_utf8(family));
        }
    }
    for (std::size_t i = 0; i < session_->bonus_words().size(); ++i) {
        board.found.push_back(std::string{bonus_in_file});
    }
    // A board with nothing found on it is not listed.
    if (board.found.empty()) {
        return;
    }
    context_.progress->record_board(std::move(board));
    refreshSaveStatus();
    emit earlierBoardsChanged();
}

QVariantList GoalModel::earlierBoards() const {
    QVariantList boards;
    if (context_.progress == nullptr) {
        return boards;
    }
    const std::vector<sns::EarlierBoard>& kept = context_.progress->data().boards;
    for (std::size_t i = 0; i < kept.size(); ++i) {
        const sns::EarlierBoard& each = kept[i];
        QStringList tiles;
        for (const std::string& tile : each.tiles) {
            tiles.append(to_qstring(tile));
        }
        QStringList found;
        for (const std::string& find : each.found) {
            found.append(find == no_family_in_file ? QString{} : to_qstring(find));
        }
        QVariantMap board;
        board.insert(QStringLiteral("rows"), static_cast<int>(each.rows));
        board.insert(QStringLiteral("columns"), static_cast<int>(each.columns));
        board.insert(QStringLiteral("tiles"), tiles);
        board.insert(QStringLiteral("words"), static_cast<int>(found.size()));
        board.insert(QStringLiteral("found"), found);
        // The newest has the largest.
        board.insert(QStringLiteral("order"), static_cast<int>(kept.size() - i));
        boards.append(board);
    }
    return boards;
}

// --- help ---------------------------------------------------------------------

QString GoalModel::helpLevel() const {
    return to_qstring(sns::to_string(help_level_));
}

void GoalModel::setHelpLevel(const QString& level) {
    const auto parsed = sns::help_level_from_string(to_utf8(level));
    if (!parsed || *parsed == help_level_) {
        return;
    }
    help_level_ = *parsed;
    if (help_level_ == sns::HelpLevel::off) {
        clearHelp();
    }
    emit helpChanged();
}

QVariantList GoalModel::hintTiles() const {
    if (hint_level_ == 0 || !session_ || !session_->lit()) {
        return {};
    }
    if (hint_level_ >= 3) {
        return indices(session_->lit()->path);
    }
    return indices(session_->lit()->tiles).mid(0, hint_level_);
}

int GoalModel::hintSlot() const {
    if (hint_level_ == 0 || !session_ || !session_->lit() || !session_->lit()->target) {
        return -1;
    }
    return static_cast<int>(*session_->lit()->target);
}

QString GoalModel::hintFamily() const {
    if (hint_level_ == 0 || !session_ || !session_->lit()) {
        return {};
    }
    return family_key(session_->lit()->category);
}

int GoalModel::hintLetters() const {
    if (hint_level_ == 0 || !session_ || !session_->lit()) {
        return 0;
    }
    return static_cast<int>(session_->lit()->letters);
}

void GoalModel::showHint(int level) {
    hint_level_ = level;
    slot_model_.setHinted(hintSlot());
    if (level > 0) {
        // The next run must know that the word was helped.
        keepBoard();
        refreshSaveStatus();
    }
    emit helpChanged();
}

void GoalModel::clearHelp() {
    if (session_) {
        session_->dismiss_help();
    }
    if (hint_level_ != 0) {
        showHint(0);
    }
}

void GoalModel::askHelp() {
    if (state_ != State::playing || !session_ || !helpAllowed()) {
        return;
    }
    if (hint_level_ == 0) {
        if (session_->help()) {
            showHint(1);
        }
        return;
    }
    if (hint_level_ == 1 && help_level_ == sns::HelpLevel::two_letters && session_->lit() &&
        session_->lit()->tiles.size() >= 2) {
        showHint(2);
        return;
    }
    // With one word left the help has a last rung: every tile of the word.
    if (hint_level_ == 2 && help_level_ == sns::HelpLevel::two_letters &&
        session_->targets_left() == 1 && session_->lit() && session_->lit()->path.size() > 2) {
        showHint(3);
        return;
    }
    clearHelp();
}

void GoalModel::showFirstWord() {
    if (state_ != State::playing || !session_ || !helpAllowed() || targetCount() == 0 ||
        hint_level_ != 0) {
        return;
    }
    if (session_->help()) {
        showHint(help_level_ == sns::HelpLevel::two_letters ? 3 : 1);
    }
}

void GoalModel::bringHelp() {
    if (!helpAllowed() || !session_ || session_->cleared()) {
        return;
    }
    if (session_->rescue_due()) {
        rescue();
    } else if (session_->nudge_due() && hint_level_ == 0 && session_->help()) {
        showHint(1);
    }
}

void GoalModel::rescue() {
    const auto filled = session_->rescue();
    if (!filled) {
        return;
    }
    // Pip's find, not the child's: no jewel, nothing for the collection, and the
    // board is cleared all the same.
    const int slot = static_cast<int>(filled->target);
    const QString word = shown(filled->word);
    clearHelp();
    slot_model_.fillRescued(slot);
    context_.progress->record_cleared(context_.today());
    dropBoard();
    refreshSaveStatus();
    emit progressChanged();
    emit goalRescued(slot, word, family_key(filled->category));
    emit cue(QStringLiteral("word"), word);
    rememberBoard();
    setState(State::cleared);
    emit cue(QStringLiteral("cleared"), {});
}

void GoalModel::askAbout(int slot) {
    if (state_ != State::playing || !session_ || !helpAllowed() || slot < 0) {
        return;
    }
    if (session_->help(static_cast<std::size_t>(slot))) {
        showHint(1);
    }
}

// --- the ways on and out ------------------------------------------------------

void GoalModel::celebrated() {
    if (state_ == State::cleared) {
        setState(State::resting);
    }
}

void GoalModel::finish() {
    if (state_ != State::playing) {
        return;
    }
    clearHelp();
    clearPath();
    rememberBoard();
    dropBoard();
    refreshSaveStatus();
    setState(State::resting);
}

void GoalModel::again() {
    if (state_ == State::resting) {
        setState(State::box);
    }
}

void GoalModel::back() {
    if (state_ != State::making && state_ != State::shaking && state_ != State::playing) {
        return;
    }
    if (state_ == State::playing) {
        rememberBoard();
    }
    if (state_ != State::making) {
        dropBoard();
        refreshSaveStatus();
    }
    ++job_serial_;
    job_.reset();
    clearHelp();
    clearPath();
    setState(State::box);
}

}  // namespace sns::app
