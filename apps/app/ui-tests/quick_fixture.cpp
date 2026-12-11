// SPDX-License-Identifier: GPL-3.0-or-later
#include "quick_fixture.hpp"

#include <QDir>
#include <QQmlContext>
#include <array>
#include <filesystem>
#include <string_view>
#include <utility>

#include "../tests/unit/fake_camera.hpp"
#include "assist_game.hpp"
#include "camera_source.hpp"
#include "fake_solo_game.hpp"
#include "media_probe.hpp"
#include "sns/scan/reading.hpp"
#include "test_fonts.hpp"

namespace {

// The dictionary a confirmed Family Assistant board is played over in the
// suites: the five test words of apps/app/tests/unit/scan_ui/preview_main.cpp, so a typed
// 4x4 of SAT/PIN... holds a word and the tray has a jewel. TEST DATA.
void fill_test_dictionary(sns::Dictionary& dictionary) {
    for (const char* word : {"SAT", "SIT", "PIN", "NIP", "TAP"}) {
        static_cast<void>(dictionary.insert(word));
    }
}

}  // namespace

QuickFixture::QuickFixture(QObject* parent) : QObject(parent) {}

QuickFixture::~QuickFixture() = default;

void QuickFixture::applicationAvailable() {
    // The faces the screens name, as the application registers them before its engine loads.
    static_cast<void>(sns::app::test::load_house_fonts());
    // One manager for the run: apply() swaps the installed catalogue, and a
    // manager destroyed with a translator still installed would leave it behind
    // for every later suite. reset() applies English again.
    language_ = std::make_unique<sns::app::LanguageManager>();
    language_->apply(QStringLiteral("en"));
}

void QuickFixture::qmlEngineAvailable(QQmlEngine* engine) {
    engine_ = engine;
    setContextProperty("fixture", this);
    setContextProperty("languageManager", language_.get());
    reset();
}

void QuickFixture::reset() {
    clock_ = 1000;
    useLanguage(QStringLiteral("en"));
    resetSolo();
    resetParent(true);
    resetScan();
    resetAssist();
    goals_.reset();
    setContextProperty("goals", &goals_);
}

void QuickFixture::useLanguage(const QString& setting) {
    if (language_ != nullptr) {
        language_->apply(setting);
    }
    // The program's own window retranslates its engine when the language changes; the harness's
    // engine is told too, or a singleton (the wording files) keeps the first language it was read
    // in.
    if (engine_ != nullptr) {
        engine_->retranslate();
    }
}

void QuickFixture::advance(qint64 milliseconds) {
    clock_ += milliseconds;
}

void QuickFixture::resetSolo() {
    retired_solos_.push_back(std::move(solo_));
    solo_ = std::make_unique<sns::app::SoloModel>(std::make_unique<sns::app::FakeSoloGame>());
    setContextProperty("soloModel", solo_.get());
}

void QuickFixture::resetParent(bool busy) {
    auto data = std::make_unique<ParentData>();
    if (busy) {
        data->store = sns::app::demo::busy_store(today_);
    }
    data->controller.useCalendar([this] { return today_; }, 1);
    data->controller.useClock([this] { return clock_; });
    data->controller.useStore(&data->store);
    data->controller.usePhases(&data->phases);
    retired_parents_.push_back(std::move(parent_));
    parent_ = std::move(data);
    setContextProperty("parentController", &parent_->controller);
}

void QuickFixture::useSavedParentStore() {
    resetParent(false);
    const std::filesystem::path file(
        QDir::temp().filePath(QStringLiteral("sns-store-screenshots.json")).toStdU16String());
    std::error_code ignored;
    std::filesystem::remove(file, ignored);
    parent_->store = sns::Store::open(file).store;
    parent_->controller.useStore(&parent_->store);
}

void QuickFixture::resetParentWithEmptyStore() {
    resetParent(false);
}

void QuickFixture::useParentGoals(bool played) {
    // TEST DATA: the words of the design's own dashboard, and "zig", which is in no family.
    struct Word {
        sns::Category category;
        std::string_view word;
    };
    static constexpr std::array words{
        Word{sns::Category::animals, "ant"}, Word{sns::Category::animals, "cat"},
        Word{sns::Category::animals, "dog"}, Word{sns::Category::animals, "hen"},
        Word{sns::Category::animals, "pig"}, Word{sns::Category::animals, "rat"},
        Word{sns::Category::body, "arm"},    Word{sns::Category::body, "lip"},
        Word{sns::Category::clothes, "hat"}, Word{sns::Category::clothes, "pin"},
        Word{sns::Category::colors, "red"},  Word{sns::Category::family, "dad"},
        Word{sns::Category::family, "mum"},  Word{sns::Category::food, "egg"},
        Word{sns::Category::food, "jam"},    Word{sns::Category::food, "pea"},
        Word{sns::Category::food, "pie"},    Word{sns::Category::home, "bed"},
        Word{sns::Category::home, "cup"},    Word{sns::Category::home, "mop"},
        Word{sns::Category::home, "pan"},    Word{sns::Category::home, "tap"},
        Word{sns::Category::nature, "mud"},  Word{sns::Category::nature, "sea"},
        Word{sns::Category::nature, "sun"},  Word{sns::Category::transport, "van"},
    };
    for (const Word& entry : words) {
        static_cast<void>(parent_->lexicon.add(entry.category, entry.word));
    }
    if (played) {
        bool helped = true;
        for (const Word& entry : words) {
            parent_->goals.record_goal(entry.word, helped, today_);
            helped = false;
        }
        parent_->goals.record_goal("zig", false, today_);
        parent_->goals.record_bonus("tin", today_);
        parent_->goals.record_bonus("net", today_);
        parent_->goals.record_cleared(today_);
    }
    parent_->controller.useGoalProgress(&parent_->goals, &parent_->lexicon);
}

void QuickFixture::resetScan() {
    retired_scans_.push_back(std::move(scan_));
    scan_ = std::make_unique<sns::app::ScanModel>();
    setContextProperty("scanModel", scan_.get());
}

void QuickFixture::resetAssist() {
    auto data = std::make_shared<AssistData>();
    fill_test_dictionary(data->dictionary);
    assist_data_.push_back(data);

    // The maker the model asks for a round: the application installs one over
    // its dictionary and store in main.cpp, and this is the same seam. It holds
    // the data it makes rounds from for as long as a round can be alive.
    assist_maker_.reset();
    assist_maker_.emplace([data](sns::Board board) {
        return std::make_unique<sns::app::AssistGame>(std::move(board), data->dictionary,
                                                      data->store, [data] { return data->today; });
    });

    retired_assists_.push_back(std::move(assist_));
    assist_ = std::make_unique<sns::app::AssistModel>();
    setContextProperty("assistModel", assist_.get());
}

bool QuickFixture::readDoubtfulBoard() {
    if (scan_ == nullptr) {
        return false;
    }
    // What the reader makes of a frame whose middle tiles it could not trust: a
    // 2x2 with one letter seen, one seen with an alternative, one seen nothing
    // in, and one seen but doubted.
    sns::scan::BoardReading reading;
    reading.rows = 2;
    reading.columns = 2;
    reading.tiles.resize(4);
    reading.tiles[0] = {};
    reading.tiles[0].letters = "C";
    reading.tiles[0].confidence = 0.9;
    reading.tiles[0].doubtful = false;
    reading.tiles[1] = {};
    reading.tiles[1].letters = "A";
    reading.tiles[1].confidence = 0.4;
    reading.tiles[1].doubtful = true;
    reading.tiles[1].alternatives[0].letters = "O";
    reading.tiles[1].alternatives[0].score = 0.4;
    reading.tiles[2] = {};  // the reader saw nothing here
    reading.tiles[2].doubtful = true;
    reading.tiles[3] = {};
    reading.tiles[3].letters = "T";
    reading.tiles[3].confidence = 0.5;
    reading.tiles[3].doubtful = true;
    return scan_->useReading(reading);
}

QString QuickFixture::shotsDirectory() const {
    QDir directory(qEnvironmentVariable("SNS_SHOTS_DIR", QStringLiteral("screenshots")));
    directory.mkpath(QStringLiteral("."));
    return directory.absolutePath() + QLatin1Char('/');
}

bool QuickFixture::mediaBackendAvailable() const {
    return sns::app::test::mediaBackendAvailable();
}

void QuickFixture::useCamera() {
    auto backend = std::make_unique<sns::app::test::FakeCameraBackend>();
    backend->setAvailable(true);
    backend->setProblem(QString());
    // The source is kept for the fixture's lifetime: a model points at it, and
    // a destroyed screen's destruction still calls close() on the model.
    cameras_.push_back(std::make_unique<sns::app::CameraSource>(std::move(backend)));
    if (scan_ != nullptr) {
        scan_->setCameraSource(cameras_.back().get());
    }
}

void QuickFixture::setContextProperty(const char* name, QObject* object) {
    if (engine_ != nullptr && object != nullptr) {
        engine_->rootContext()->setContextProperty(QString::fromLatin1(name), object);
    }
}
