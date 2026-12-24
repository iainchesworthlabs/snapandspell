// SPDX-License-Identifier: GPL-3.0-or-later
#include "parent_controller.hpp"

#include <QDate>
#include <QFile>
#include <QGuiApplication>
#include <QLocale>
#include <QMetaType>
#include <algorithm>
#include <cmath>
#include <limits>
#include <optional>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

#include "qt_text.hpp"
#include "sns/dashboard.hpp"
#include "sns/game_rules.hpp"
#include "sns/goal_report.hpp"
#include "sns/profiling.hpp"
#include "sns/scoring.hpp"
#include "sns/settings.hpp"
#include "sns/version.hpp"

namespace sns::app {
namespace {

using std::chrono::milliseconds;

using sns::app::to_qstring;
using sns::app::to_utf8;

[[nodiscard]] QStringList list(const std::vector<std::string>& values) {
    QStringList result;
    result.reserve(static_cast<qsizetype>(values.size()));
    for (const std::string& value : values) {
        result.append(to_qstring(value));
    }
    return result;
}

[[nodiscard]] bool is_bool(const QVariant& value) {
    return value.typeId() == QMetaType::Bool;
}

[[nodiscard]] bool is_string(const QVariant& value) {
    return value.typeId() == QMetaType::QString;
}

// A whole number from QML, which hands over integers as doubles when it likes. A
// double that is not one (NaN, infinite, fractional) or does not fit an int is
// not a whole number: converting one that does not fit is undefined, so the
// range is checked before the cast.
[[nodiscard]] std::optional<int> whole_number(const QVariant& value) {
    switch (value.typeId()) {
        case QMetaType::Int:
            return value.toInt();
        case QMetaType::Double: {
            const double number = value.toDouble();
            constexpr double lowest = static_cast<double>(std::numeric_limits<int>::min());
            constexpr double highest = static_cast<double>(std::numeric_limits<int>::max());
            if (!std::isfinite(number) || number < lowest || number > highest) {
                return std::nullopt;
            }
            const int whole = static_cast<int>(number);
            return static_cast<double>(whole) == number ? std::optional<int>{whole} : std::nullopt;
        }
        default:
            return std::nullopt;
    }
}

const QString unsaved_note = QStringLiteral("unsaved");

// What the parent is told of a file that was opened with `status` and is saved, or not.
[[nodiscard]] QString note_for(sns::LoadStatus status, bool persistent,
                               const std::optional<sns::SaveError>& save_error) {
    switch (status) {
        case sns::LoadStatus::unreadable:
            return QStringLiteral("unreadable");
        case sns::LoadStatus::newer_version:
            return QStringLiteral("newer");
        case sns::LoadStatus::cannot_read:
            return unsaved_note;
        case sns::LoadStatus::created:
        case sns::LoadStatus::loaded:
        case sns::LoadStatus::migrated:
            break;
    }
    return !persistent || save_error.has_value() ? unsaved_note : QString{};
}

// Goal-word progress, or boards in play, never meant for a file say nothing of their own:
// the store beside them is in memory too, and its note says so.
[[nodiscard]] bool kept_in_file(const auto& store) {
    return !store.file().empty();
}

[[nodiscard]] QString tier_name(std::size_t letters) {
    switch (sns::tier_for_letters(letters).value_or(sns::Tier::spark)) {
        case sns::Tier::spark:
            return QStringLiteral("spark");
        case sns::Tier::power:
            return QStringLiteral("power");
        case sns::Tier::mega:
            return QStringLiteral("mega");
    }
    return QStringLiteral("spark");
}

[[nodiscard]] QVariantMap dashboard_map(const sns::Dashboard& d) {
    QVariantMap map;
    map.insert(QStringLiteral("empty"), d.empty);
    map.insert(QStringLiteral("hasPhaseData"), d.has_phase_data);
    map.insert(QStringLiteral("phase"), to_qstring(d.phase));

    QVariantMap week;
    week.insert(QStringLiteral("played"), d.week.played());
    week.insert(QStringLiteral("boardsCleared"), d.week.boards_cleared);
    week.insert(QStringLiteral("stars"), d.week.stars);
    week.insert(QStringLiteral("newWords"), d.week.new_words);
    week.insert(QStringLiteral("longestWord"), to_qstring(d.week.longest_word));
    QVariantList stars_by_day;
    for (const int stars : d.week.stars_by_day) {
        stars_by_day.append(stars);
    }
    week.insert(QStringLiteral("starsByDay"), stars_by_day);
    week.insert(QStringLiteral("firstWeekday"), d.week.first_iso_weekday);
    week.insert(QStringLiteral("finds"), d.week.finds);
    week.insert(QStringLiteral("startTilesShown"), d.week.start_tiles_shown);
    map.insert(QStringLiteral("week"), week);

    QVariantList sounds;
    for (const sns::SoundRow& row : d.sounds) {
        QVariantMap sound;
        sound.insert(QStringLiteral("letters"), to_qstring(row.letters));
        sound.insert(QStringLiteral("wordsInPhase"), static_cast<qulonglong>(row.words_in_phase));
        sound.insert(QStringLiteral("boardsMet"), row.boards_met);
        sound.insert(QStringLiteral("boardsFound"), row.boards_found);
        sound.insert(QStringLiteral("wordsFound"), row.words_found);
        sound.insert(QStringLiteral("wordsUnassisted"), row.words_unassisted);
        sound.insert(QStringLiteral("oftenFound"), row.often_found);
        sound.insert(QStringLiteral("focus"), row.focus);
        sound.insert(QStringLiteral("fewWords"), row.few_words);
        sounds.append(sound);
    }
    map.insert(QStringLiteral("sounds"), sounds);

    QVariantList vault;
    for (const sns::StickerRow& row : d.vault) {
        QVariantMap sticker;
        sticker.insert(QStringLiteral("word"), to_qstring(row.word));
        vault.append(sticker);
    }
    map.insert(QStringLiteral("vault"), vault);

    QVariantList best;
    for (const sns::BestRow& row : d.best) {
        QVariantMap one;
        one.insert(QStringLiteral("size"), row.size);
        one.insert(QStringLiteral("stars"), row.stars);
        best.append(one);
    }
    map.insert(QStringLiteral("best"), best);
    return map;
}

[[nodiscard]] QVariantMap settings_map(const sns::Settings& s) {
    QVariantMap map;
    map.insert(QStringLiteral("help"), to_qstring(to_string(s.help)));
    map.insert(QStringLiteral("board"), to_qstring(to_string(s.board)));
    map.insert(QStringLiteral("phase"), to_qstring(s.phase));
    map.insert(QStringLiteral("focusSounds"), list(s.focus_sounds));
    map.insert(QStringLiteral("boardSize"), s.board_size);
    map.insert(QStringLiteral("soundItOut"), to_qstring(to_string(s.sound_it_out)));
    map.insert(QStringLiteral("celebrationSounds"), to_qstring(to_string(s.celebration_sounds)));
    map.insert(QStringLiteral("sound"), s.sound);
    map.insert(QStringLiteral("music"), s.music);
    map.insert(QStringLiteral("vibration"), s.vibration);
    map.insert(QStringLiteral("shake"), s.shake);
    map.insert(QStringLiteral("motion"), to_qstring(to_string(s.motion)));
    map.insert(QStringLiteral("colourScheme"), to_qstring(to_string(s.colour_scheme)));
    map.insert(QStringLiteral("timer"), to_qstring(to_string(s.solo_clock)));
    map.insert(QStringLiteral("timerLength"), s.solo_clock_minutes);
    map.insert(QStringLiteral("textSizePercent"), s.text_size_percent);
    map.insert(QStringLiteral("schoolFont"), to_qstring(s.school_font));
    map.insert(QStringLiteral("language"), to_qstring(s.language));
    return map;
}

// One scope for every edit a grown-up makes: the slots that change the store are
// timed under one name, so a profile shows what a tap in the settings or a reset
// costs, whichever it was. The zone is made in the constructor, once, so there is
// one place for the name.
class EditScope {
public:
    EditScope() = default;
    EditScope(const EditScope&) = delete;
    EditScope& operator=(const EditScope&) = delete;

private:
    sns::profiling::Zone zone_ = sns::profiling::zone<"parent.edit">();
};

}  // namespace

ParentController::ParentController(QObject* parent)
    : QObject(parent), gate_(sns::gate_layout(1024.0, 768.0, 48.0)) {
    // Until the program hands it the real one, the screens have a store that
    // keeps nothing, so that none of them has to ask whether there is one.
    owned_.emplace(sns::Store::in_memory());
    store_ = &*owned_;
    // Not qGuiApp, which casts whatever application there is without asking what it is.
    if (const auto* app = qobject_cast<QGuiApplication*>(QCoreApplication::instance())) {
        connect(app, &QGuiApplication::applicationStateChanged, this,
                &ParentController::applicationStateChanged);
    }
    refresh();
}

ParentController::~ParentController() = default;

void ParentController::useStore(sns::Store* store, sns::LoadStatus status) {
    if (store == nullptr) {
        return;
    }
    store_ = store;
    owned_.reset();
    status_ = status;
    refresh();
}

void ParentController::useGoalProgress(sns::GoalStore* progress, const sns::Lexicon* lexicon,
                                       sns::LoadStatus status) {
    goals_ = lexicon != nullptr ? progress : nullptr;
    goals_status_ = status;
    lexicon_ = lexicon;
    emit goalsChanged();
    updateNote();
}

void ParentController::usePlaying(sns::PlayStore* playing) {
    playing_ = playing;
    updateNote();
}

QString ParentController::goalLevel() const {
    return goals_ != nullptr ? to_qstring(sns::to_string(goals_->data().level)) : QString{};
}

bool ParentController::setGoalLevel(const QString& level) {
    const auto parsed = sns::level_from_string(to_utf8(level));
    if (!parsed || goals_ == nullptr) {
        return false;
    }
    if (*parsed != goals_->data().level) {
        const EditScope edit_scope;
        goals_->set_level(*parsed);
        updateNote();
        emit goalsChanged();
        emit storeEdited();
    }
    return true;
}

QVariantList ParentController::goalFamilies() const {
    QVariantList list;
    if (goals_ == nullptr) {
        return list;
    }
    for (const sns::GoalShelf& shelf : sns::goal_shelves(goals_->data(), *lexicon_)) {
        QStringList examples;
        for (std::size_t i = 0; i < shelf.words.size() && i < 3; ++i) {
            examples.append(to_qstring(shelf.words[i]));
        }
        QVariantMap map;
        map.insert(QStringLiteral("family"),
                   shelf.category ? to_qstring(sns::to_string(*shelf.category)) : QString{});
        map.insert(QStringLiteral("count"), static_cast<int>(shelf.words.size()));
        map.insert(QStringLiteral("examples"), examples);
        list.append(map);
    }
    return list;
}

sns::Day ParentController::weekFirst() const {
    const sns::Day today =
        today_ ? today_() : static_cast<sns::Day>(QDate::currentDate().toJulianDay() - 2440588);
    const int first_day =
        first_day_of_week_ > 0 ? first_day_of_week_ : static_cast<int>(QLocale().firstDayOfWeek());
    return sns::week_start(today, first_day);
}

QVariantList ParentController::goalFirsts() const {
    QVariantList list;
    if (goals_ == nullptr) {
        return list;
    }
    for (const sns::GoalFirst& first :
         sns::goal_firsts(goals_->data(), store_->data().vault, *lexicon_, weekFirst())) {
        QVariantMap map;
        map.insert(QStringLiteral("word"), to_qstring(first.word));
        map.insert(QStringLiteral("letters"), static_cast<int>(first.word.size()));
        map.insert(QStringLiteral("family"),
                   first.category ? to_qstring(sns::to_string(*first.category)) : QString{});
        list.append(map);
    }
    return list;
}

QVariantList ParentController::goalIdeas() const {
    QVariantList list;
    if (goals_ == nullptr) {
        return list;
    }
    const auto idea = [](const QString& kind, const std::string& word) {
        QVariantMap map;
        map.insert(QStringLiteral("kind"), kind);
        map.insert(QStringLiteral("word"), to_qstring(word));
        map.insert(QStringLiteral("family"), QString{});
        map.insert(QStringLiteral("letters"), QString{});
        return map;
    };
    const sns::GoalIdeas ideas = sns::goal_ideas(goals_->data(), *lexicon_, weekFirst());
    if (ideas.family) {
        QVariantMap map = idea(QStringLiteral("family"), ideas.family->word);
        map.insert(QStringLiteral("family"), to_qstring(sns::to_string(ideas.family->category)));
        list.append(map);
    }
    if (ideas.letters) {
        QVariantMap map = idea(QStringLiteral("letters"), ideas.letters->word);
        map.insert(QStringLiteral("letters"), to_qstring(ideas.letters->letters));
        list.append(map);
    }
    if (!ideas.spell.empty()) {
        list.append(idea(QStringLiteral("spell"), ideas.spell));
    }
    return list;
}

QVariantMap ParentController::goalWeek() const {
    if (goals_ == nullptr) {
        return {};
    }
    const sns::Day start = weekFirst();
    const auto this_week = [start](sns::Day day) { return day >= start && day < start + 7; };

    int boards = 0;
    int jewels = 0;
    int stars = 0;
    int helped = 0;
    for (const sns::GoalDay& day : goals_->data().days) {
        if (this_week(day.day)) {
            boards += static_cast<int>(day.boards_cleared);
            jewels += static_cast<int>(day.jewels);
            stars += static_cast<int>(day.stars);
            helped += static_cast<int>(day.helped);
        }
    }
    const auto new_words = std::ranges::count_if(
        goals_->data().words, [&](const sns::GoalWord& word) { return this_week(word.first_day); });

    QVariantMap map;
    map.insert(QStringLiteral("boardsCleared"), boards);
    map.insert(QStringLiteral("jewels"), jewels);
    map.insert(QStringLiteral("stars"), stars);
    map.insert(QStringLiteral("helped"), helped);
    map.insert(QStringLiteral("newWords"), static_cast<int>(new_words));
    return map;
}

void ParentController::usePhases(const sns::PhaseSet* phases) {
    phases_ = phases;
    refresh();
}

void ParentController::useCalendar(std::function<sns::Day()> today, int first_day_of_week) {
    today_ = std::move(today);
    first_day_of_week_ = first_day_of_week;
    refresh();
}

void ParentController::useClock(std::function<qint64()> now) {
    clock_ = std::move(now);
}

qint64 ParentController::now() const {
    if (clock_) {
        return clock_();
    }
    return static_cast<qint64>(std::chrono::duration_cast<milliseconds>(
                                   std::chrono::steady_clock::now().time_since_epoch())
                                   .count());
}

void ParentController::openStore(const std::filesystem::path& file) {
    sns::OpenResult opened = sns::Store::open(file);
    status_ = opened.status;
    owned_.emplace(std::move(opened.store));
    store_ = &*owned_;
    refresh();
}

// ---------------------------------------------------------------------------
// The gate

QVariantList ParentController::gateSpots() const {
    QVariantList spots;
    for (const sns::Spot& spot : {gate_.layout().first, gate_.layout().second}) {
        QVariantMap one;
        one.insert(QStringLiteral("x"), spot.centre.x);
        one.insert(QStringLiteral("y"), spot.centre.y);
        one.insert(QStringLiteral("r"), spot.radius);
        spots.append(one);
    }
    return spots;
}

void ParentController::afterGateEvent(milliseconds now) {
    const bool holding = gate_.state() == sns::GateState::holding;
    const double progress = gate_.progress(now);
    if (holding != holding_ || progress != progress_) {
        holding_ = holding;
        progress_ = progress;
        emit gateProgressChanged();
    }
    // The hold done is the first half when a question follows it.
    const bool held = gate_.is_open();
    const bool asking = ask_ && held && !answered_;
    if (asking != asking_) {
        asking_ = asking;
        if (asking) {
            question_seed_ = next_question_seed();
            question_ = sns::make_gate_question(question_seed_);
        }
        emit gateQuestionChanged();
    }
    const bool open = held && (!ask_ || answered_);
    if (open != unlocked_) {
        unlocked_ = open;
        if (open) {
            // The dashboard is worked out when it is opened, as of this moment.
            refresh();
        }
        emit unlockedChanged();
    }
}

void ParentController::layoutGate(double width, double height, double minRadius) {
    gate_.set_layout(sns::gate_layout(width, height, minRadius));
    emit gateSpotsChanged();
    afterGateEvent(milliseconds{0});
}

void ParentController::gateTouchDown(int id, double x, double y, qint64 ms) {
    gate_.touch_down(id, {x, y}, milliseconds{ms});
    afterGateEvent(milliseconds{ms});
}

void ParentController::gateTouchMove(int id, double x, double y, qint64 ms) {
    gate_.touch_move(id, {x, y}, milliseconds{ms});
    afterGateEvent(milliseconds{ms});
}

void ParentController::gateTouchUp(int id, qint64 ms) {
    gate_.touch_up(id, milliseconds{ms});
    afterGateEvent(milliseconds{ms});
}

void ParentController::gateTick(qint64 ms) {
    gate_.tick(milliseconds{ms});
    afterGateEvent(milliseconds{ms});
}

void ParentController::unlockForAssistiveTechnology() {
    gate_.unlock_for_assistive_technology();
    afterGateEvent(milliseconds{0});
}

void ParentController::lock() {
    answered_ = false;
    gate_.relock();
    afterGateEvent(milliseconds{0});
}

void ParentController::useGateQuestion(bool on, std::uint32_t seed) {
    ask_ = on;
    fixed_seed_ = seed;
    lock();
}

std::uint32_t ParentController::next_question_seed() {
    // A fixed seed walks on, so a test sees one question after another; otherwise the clock.
    if (fixed_seed_ != 0) {
        return fixed_seed_ = fixed_seed_ * 1664525U + 1013904223U;
    }
    return static_cast<std::uint32_t>(now()) ^ 0x5bd1e995U;
}

QVariantMap ParentController::gateQuestion() const {
    QVariantMap map;
    if (!asking_) {
        return map;
    }
    map.insert(QStringLiteral("left"), question_.left);
    map.insert(QStringLiteral("right"), question_.right);
    QVariantList choices;
    for (const int choice : question_.choices) {
        choices.append(choice);
    }
    map.insert(QStringLiteral("choices"), choices);
    return map;
}

bool ParentController::answerGateQuestion(int choice) {
    if (!asking_) {
        return false;
    }
    if (question_.is_right(choice)) {
        answered_ = true;
        afterGateEvent(milliseconds{0});
        return true;
    }
    // Wrong: another question, so that the answer cannot be had by pressing each in turn.
    question_seed_ = next_question_seed();
    question_ = sns::make_gate_question(question_seed_);
    emit gateQuestionChanged();
    return false;
}

void ParentController::applicationStateChanged(Qt::ApplicationState state) {
    if (state == Qt::ApplicationHidden || state == Qt::ApplicationSuspended) {
        lock();
    }
}

// ---------------------------------------------------------------------------
// What the screens show

const sns::PhaseIndex* ParentController::activeIndex() const {
    return phases_ != nullptr ? phases_->find(store_->settings().phase) : nullptr;
}

QStringList ParentController::focusChoices() const {
    const sns::PhaseIndex* index = activeIndex();
    return index != nullptr ? list(sns::focus_sound_choices(*index)) : QStringList{};
}

QStringList ParentController::phases() const {
    if (phases_ == nullptr) {
        // Generic names; what each holds is the reviewer's (dashboard.md).
        return {QStringLiteral("A"), QStringLiteral("B")};
    }
    QStringList names;
    for (const sns::PhaseIndex& index : phases_->phases()) {
        names.append(to_qstring(index.phase()));
    }
    return names;
}

bool ParentController::retrySave() {
    // update_settings writes the file and records how the write went, which
    // save() alone does not: a save that works must also take "unsaved" away.
    store_->update_settings(store_->settings());
    const bool goals_saved = goals_ == nullptr || !kept_in_file(*goals_) || goals_->retry_save();
    const bool playing_saved =
        playing_ == nullptr || !kept_in_file(*playing_) || playing_->retry_save();
    updateNote();
    // The game says on its own screens when it is not saved.
    emit storeEdited();
    return store_->persistent() && !store_->last_save_error().has_value() && goals_saved &&
           playing_saved;
}

void ParentController::refresh() {
    // The device's own calendar: Qt's Julian day of 1970-01-01 is 2440588.
    const sns::Day today =
        today_ ? today_() : static_cast<sns::Day>(QDate::currentDate().toJulianDay() - 2440588);
    const int first_day =
        first_day_of_week_ > 0 ? first_day_of_week_ : static_cast<int>(QLocale().firstDayOfWeek());
    dashboard_ =
        dashboard_map(sns::build_dashboard(store_->data(), activeIndex(), today, first_day));
    settings_ = settings_map(store_->settings());
    emit dashboardChanged();
    emit settingsChanged();
    emit goalsChanged();
    updateNote();
}

void ParentController::updateNote() {
    // The settings and the goal-word progress are two files, and the parent is told of
    // either. "unsaved" first: it is the one Retry can do something about.
    const QString kept = note_for(status_, store_->persistent(), store_->last_save_error());
    const QString goals =
        goals_ != nullptr && kept_in_file(*goals_)
            ? note_for(goals_status_, goals_->persistent(), goals_->last_save_error())
            : QString{};
    QString note = kept.isEmpty() || goals == unsaved_note ? goals : kept;
    // A board in play that could not be read is only a board: nothing is said of it.
    if (playing_ != nullptr && kept_in_file(*playing_) &&
        (!playing_->persistent() || playing_->last_save_error().has_value())) {
        note = unsaved_note;
    }
    if (note != note_) {
        note_ = note;
        emit storeNoteChanged();
    }
}

QString ParentController::storeNote() const {
    return note_;
}

int ParentController::lifetimeStars() const {
    return static_cast<int>(store_->data().stars);
}

int ParentController::lifetimePoints() const {
    int total = 0;
    for (const sns::VaultWord& word : store_->data().vault) {
        total += sns::word_points(word.word) * static_cast<int>(word.found);
    }
    return total;
}

int ParentController::lifetimeWords() const {
    return static_cast<int>(store_->data().vault.size());
}

QString ParentController::longestWord() const {
    std::string longest;
    for (const sns::VaultWord& word : store_->data().vault) {
        if (word.word.size() > longest.size() ||
            (word.word.size() == longest.size() && word.word < longest)) {
            longest = word.word;
        }
    }
    return to_qstring(longest);
}

int ParentController::boardsKept() const {
    return static_cast<int>(store_->data().boards.size());
}

QVariantList ParentController::recentBoards() const {
    QVariantList list;
    const sns::StoreData& data = store_->data();
    for (auto board = data.boards.rbegin(); board != data.boards.rend(); ++board) {
        QVariantMap map;
        map.insert(QStringLiteral("rows"), board->size);
        map.insert(QStringLiteral("columns"), board->size);
        map.insert(QStringLiteral("stars"), board->stars);
        map.insert(QStringLiteral("found"), board->found);
        map.insert(QStringLiteral("cleared"), board->cleared);
        map.insert(QStringLiteral("day"), static_cast<qint64>(board->day));

        // The tiles are kept "A,B/C,D"; BoardThumb wants them row-major.
        QStringList tiles;
        const QString packed = to_qstring(board->tiles);
        const QStringList rows = packed.split(QLatin1Char('/'), Qt::SkipEmptyParts);
        for (const QString& row : rows) {
            const QStringList faces = row.split(QLatin1Char(','), Qt::SkipEmptyParts);
            for (const QString& face : faces) {
                tiles.append(face);
            }
        }
        map.insert(QStringLiteral("tiles"), tiles);

        QVariantList words;
        for (const sns::FindRecord& find : data.finds) {
            if (find.board != board->serial) {
                continue;
            }
            QVariantMap word;
            word.insert(QStringLiteral("word"), to_qstring(find.word));
            word.insert(QStringLiteral("stars"), find.stars);
            word.insert(QStringLiteral("points"), sns::word_points(find.word));
            word.insert(QStringLiteral("assisted"), find.start_tile_used);
            word.insert(QStringLiteral("tier"), tier_name(find.word.size()));
            words.append(word);
        }
        map.insert(QStringLiteral("words"), words);
        list.append(map);
    }
    return list;
}

QString ParentController::motion() const {
    return to_qstring(to_string(store_->settings().motion));
}

QString ParentController::colourScheme() const {
    return to_qstring(to_string(store_->settings().colour_scheme));
}

QString ParentController::language() const {
    return to_qstring(store_->settings().language);
}

QString ParentController::helpLevel() const {
    return to_qstring(to_string(store_->settings().help));
}

QString ParentController::soloClock() const {
    return to_qstring(to_string(store_->settings().solo_clock));
}

int ParentController::soloClockMinutes() const {
    return store_->settings().solo_clock_minutes;
}

QVariantList ParentController::timerLengthChoices() const {
    QVariantList list;
    for (const int minutes : sns::solo_clock_minutes_choices) {
        list.append(minutes);
    }
    return list;
}

bool ParentController::reducedMotion() const {
    return store_->settings().motion == sns::MotionSetting::reduced;
}

double ParentController::textScale() const {
    return static_cast<double>(store_->settings().text_size_percent) / 100.0;
}

QString ParentController::version() const {
    return to_qstring(sns::project_version);
}

QString ParentController::versionDetails() const {
    return to_qstring(sns::version_details());
}

void ParentController::setLanguageDetails(const QString& details) {
    if (details != language_details_) {
        language_details_ = details;
        emit languageDetailsChanged();
    }
}

// The notice is not one of the parent area's sentences: it is a legal text, in
// English, the same in every language, and it comes from the file rather than
// from ParentWording.qml. A build without the resource - the app tests compile
// this controller without the application's resources - says where the file is
// instead of showing nothing.
QString ParentController::licenceNotices() const {
    QFile file(QStringLiteral(":/notices/NOTICES.txt"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return QStringLiteral(
            "The licence notices are installed as NOTICES.txt beside this program.");
    }
    return QString::fromUtf8(file.readAll());
}

void ParentController::applySettings(sns::Settings settings) {
    settings = settings.normalized();
    // Only sounds of the phase can be ticked: held to it whenever it is known.
    if (const sns::PhaseIndex* index =
            phases_ != nullptr ? phases_->find(settings.phase) : nullptr) {
        settings = sns::restrict_focus_sounds(std::move(settings), *index);
    }
    const bool changed = !(settings == store_->settings());
    // A setting that is already what it is asks nothing of the file.
    if (changed) {
        store_->update_settings(settings);
    }
    refresh();
    if (changed) {
        emit storeEdited();
    }
}

bool ParentController::setSetting(const QString& key, const QVariant& value) {
    const EditScope edit_scope;
    sns::Settings s = store_->settings();

    if (key == QLatin1String("help") && is_string(value)) {
        const auto level = sns::help_level_from_string(to_utf8(value.toString()));
        if (!level) {
            return false;
        }
        s.help = *level;
    } else if (key == QLatin1String("board") && is_string(value)) {
        const auto mode = sns::board_mode_from_string(to_utf8(value.toString()));
        // The Phonics board needs a phase's words.
        if (!mode || (*mode == sns::BoardMode::phonics && !phonicsAvailable())) {
            return false;
        }
        s.board = *mode;
    } else if (key == QLatin1String("phase") && is_string(value)) {
        if (!phases().contains(value.toString())) {
            return false;
        }
        s.phase = to_utf8(value.toString());
    } else if (key == QLatin1String("boardSize")) {
        const auto size = whole_number(value);
        // The standard board plays 3x3 to 6x6; the phonics board 3x3 and 4x4.
        const int largest = s.board == sns::BoardMode::standard ? sns::largest_standard_board_size
                                                                : sns::largest_default_board_size;
        if (!size || *size < sns::smallest_default_board_size || *size > largest) {
            return false;
        }
        s.board_size = *size;
    } else if (key == QLatin1String("soundItOut") && is_string(value)) {
        const auto parsed = sns::sound_it_out_from_string(to_utf8(value.toString()));
        if (!parsed) {
            return false;
        }
        s.sound_it_out = *parsed;
    } else if (key == QLatin1String("celebrationSounds") && is_string(value)) {
        const auto parsed = sns::celebration_sounds_from_string(to_utf8(value.toString()));
        if (!parsed) {
            return false;
        }
        s.celebration_sounds = *parsed;
    } else if (key == QLatin1String("sound") && is_bool(value)) {
        s.sound = value.toBool();
    } else if (key == QLatin1String("music") && is_bool(value)) {
        s.music = value.toBool();
    } else if (key == QLatin1String("vibration") && is_bool(value)) {
        s.vibration = value.toBool();
    } else if (key == QLatin1String("shake") && is_bool(value)) {
        s.shake = value.toBool();
    } else if (key == QLatin1String("motion") && is_string(value)) {
        const auto parsed = sns::motion_from_string(to_utf8(value.toString()));
        if (!parsed) {
            return false;
        }
        s.motion = *parsed;
    } else if (key == QLatin1String("colourScheme") && is_string(value)) {
        const auto parsed = sns::colour_scheme_from_string(to_utf8(value.toString()));
        if (!parsed) {
            return false;
        }
        s.colour_scheme = *parsed;
    } else if (key == QLatin1String("timer") && is_string(value)) {
        const auto parsed = sns::solo_clock_from_string(to_utf8(value.toString()));
        if (!parsed) {
            return false;
        }
        s.solo_clock = *parsed;
    } else if (key == QLatin1String("timerLength")) {
        const auto minutes = whole_number(value);
        if (!minutes || std::find(std::begin(sns::solo_clock_minutes_choices),
                                  std::end(sns::solo_clock_minutes_choices),
                                  *minutes) == std::end(sns::solo_clock_minutes_choices)) {
            return false;
        }
        s.solo_clock_minutes = *minutes;
    } else if (key == QLatin1String("textSizePercent")) {
        const auto percent = whole_number(value);
        if (!percent ||
            std::find(std::begin(sns::text_size_percents), std::end(sns::text_size_percents),
                      *percent) == std::end(sns::text_size_percents)) {
            return false;
        }
        s.text_size_percent = *percent;
    } else if (key == QLatin1String("schoolFont") && is_string(value)) {
        // Only a font that can be bundled can be named, and none is bundled.
        if (!value.toString().isEmpty() && !schoolFonts().contains(value.toString())) {
            return false;
        }
        s.school_font = to_utf8(value.toString());
    } else if (key == QLatin1String("language") && is_string(value)) {
        // One of the eight, in any case, kept as the library writes it ("zh_CN"),
        // or empty for the device's own.
        const std::string code = to_utf8(value.toString());
        const std::string_view known = sns::canonical_language(code);
        if (!code.empty() && known.empty()) {
            return false;
        }
        s.language = std::string{known};
    } else {
        return false;
    }

    applySettings(std::move(s));
    return true;
}

bool ParentController::toggleFocusSound(const QString& sound) {
    const EditScope edit_scope;
    if (!focusChoices().contains(sound)) {
        return false;
    }
    sns::Settings s = store_->settings();
    const std::string name = to_utf8(sound);
    const auto ticked = std::find(s.focus_sounds.begin(), s.focus_sounds.end(), name);
    if (ticked != s.focus_sounds.end()) {
        s.focus_sounds.erase(ticked);
    } else {
        s.focus_sounds.push_back(name);
    }
    applySettings(std::move(s));
    return true;
}

void ParentController::resetBoardsAndFinds() {
    const EditScope edit_scope;
    store_->reset_boards_and_finds();
    if (goals_ != nullptr) {
        goals_->reset_boards();
    }
    if (playing_ != nullptr) {
        playing_->clear();
    }
    refresh();
    emit storeEdited();
}

void ParentController::resetStarsAndStickers() {
    const EditScope edit_scope;
    store_->reset_stars_and_stickers();
    if (goals_ != nullptr) {
        goals_->reset_collection();
    }
    refresh();
    emit storeEdited();
}

}  // namespace sns::app
