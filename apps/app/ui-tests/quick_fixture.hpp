// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QQmlEngine>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <memory>
#include <optional>
#include <vector>

#include "assist_game_factory.hpp"
#include "assist_model.hpp"
#include "demo_data.hpp"
#include "language_manager.hpp"
#include "parent_controller.hpp"
#include "quick_goals.hpp"
#include "scan_model.hpp"
#include "sns/calendar.hpp"
#include "sns/dictionary.hpp"
#include "sns/goal_store.hpp"
#include "sns/lexicon.hpp"
#include "sns/phase_data.hpp"
#include "sns/store.hpp"

namespace sns::app {
class CameraSource;
}
namespace sns::app::test {
class FakeCameraBackend;
}

// What the Qt Quick Test suites talk to: the application's own models, made the
// way the application makes them, and a reset for each test function.
//
// It is the C++ half of the harness (quicktest_main.cpp is the entry point). The
// `qmlEngineAvailable` hook, which Quick Test calls once per tst_*.qml file,
// registers these as context properties under the names the suites use:
//
//   parentController ParentController over an in-memory store and the demo phases
//   scanModel        ScanModel (no camera on these desktops)
//   assistModel      AssistModel, with a round maker over a test dictionary and store
//   languageManager  LanguageManager, so a suite can apply Hebrew or Yiddish
//   fixture          this object, for reset() and the few things only C++ can do
//   goals            makes goal-word games and knows their answers (quick_goals.hpp)
//
// The Feedback seam's engine (Feedback.qml) is left null here: the suites
// record the cue signal and nothing plays or speaks, which is the quiet engine
// a stub shell has. Main.qml is the only place that installs the real one.
//
// The models are the application's classes and nothing here changes them: a
// suite drives the screens exactly as the program does, with a store and a game
// that hold TEST DATA (apps/app/tests/unit/parent_ui/demo_data.hpp, the fake game's own
// header), never content for a child.
//
// A suite calls fixture.reset() from init() so that one test function's play is
// not the next one's. The old models are kept alive rather than destroyed: a
// context property that a QML object still holds must not dangle, and a
// destroyed screen's Component.onDestruction (AssistScreen calls assist.leave())
// runs after the reset that replaced its model.
class QuickFixture final : public QObject {
    Q_OBJECT

    // Whether Qt Multimedia has a backend on this machine (tests/media/media_probe.hpp). A suite
    // that shows the camera's live view skips its camera cases where it has none.
    Q_PROPERTY(bool mediaBackendAvailable READ mediaBackendAvailable CONSTANT)

public:
    explicit QuickFixture(QObject* parent = nullptr);
    ~QuickFixture() override;

public slots:
    // Quick Test's two hooks (quicktest.h): the first after QGuiApplication is
    // made, the second once per suite, before the tst_*.qml file is loaded.
    void applicationAvailable();
    void qmlEngineAvailable(QQmlEngine* engine);

public:
    // A fresh game, parent area, scan and assistant, the clock at its start and
    // the interface in English: what a test function begins from.
    Q_INVOKABLE void reset();

    // Applies one of the eight languages (or "" for the device's): the catalogue,
    // which turns the layout in Hebrew and Yiddish.
    Q_INVOKABLE void useLanguage(const QString& setting);

    // The gate's clock, in milliseconds: the screens read the controller's (its
    // now()), and a suite says how much time has passed.
    Q_INVOKABLE void advance(qint64 milliseconds);

    // A parent area with nothing played yet: the dashboard's empty case.
    Q_INVOKABLE void resetParentWithEmptyStore();
    // An empty parent area over a store in a file, so that it shows no "could not be saved" note:
    // for the app stores' screenshots (store_screens.qml).
    Q_INVOKABLE void useSavedParentStore();

    // Gives the parent area goal-word progress, kept in memory: none found yet, or, with `played`,
    // some words of most families, one in no family and a cleared board this week.
    Q_INVOKABLE void useParentGoals(bool played);

    // A draft as the reader would hand it to the check screen: a 2x2 with three
    // doubtful tiles. ScanModel::useReading() is the camera's path and is not
    // invokable from QML, so a suite asks for it here.
    Q_INVOKABLE bool readDoubtfulBoard();

    // A camera source over the test's fake backend, running at once: the scan
    // screen then shows its live view and Capture. No device is opened; the
    // fake's frames are made up or absent. A suite that does not call this gets
    // the no-camera screen, as the program on a desktop with no webcam does.
    Q_INVOKABLE void useCamera();

    // A camera the person refused, on a device with a settings page. Opening the page only
    // counts; returnFromSettings() is the person coming back, having allowed the camera or not.
    Q_INVOKABLE void useRefusedCamera();
    Q_INVOKABLE void returnFromSettings(bool allowed);
    Q_INVOKABLE int settingsOpened() const { return settings_opened_; }

    // What a screen reader is told of `item`: {available, role, name, description, focusable,
    // pressable, disabled, hidden, checked, checkable} (the Qt accessibility tree's own answer, so
    // what QML sets with Accessible.* and what a Qt Quick Controls item gives for itself are both
    // here). `available` is false for an item with no accessible interface.
    Q_INVOKABLE QVariantMap accessibleOf(QObject* item) const;

    // What the reader can reach of `root` (an item) and under it, depth first, each with `depth`
    // and `object` (the item, so a suite can compare it with what is on screen): the window's own
    // accessibility tree, as the platform's bridge walks it, cut to `root`. An item marked
    // Accessible.ignored is not in it and its children are the ignored item's parent's.
    Q_INVOKABLE QVariantList accessibleTree(QObject* root) const;

    // What a screen reader's "activate" does to `item`: the press action of its accessible
    // interface. False if it has none or it did not take.
    Q_INVOKABLE bool accessiblePress(QObject* item) const;

    // The sentences announced to a screen reader (Accessible.announce) since the last
    // clearAnnouncements(), oldest first.
    Q_INVOKABLE QStringList announcements() const;
    Q_INVOKABLE void clearAnnouncements();

    // The press a held key sends again and again, which QtTest has no call for.
    Q_INVOKABLE void repeatKey(QObject* item, int key) const;

    // The directory capture_screens.qml writes its pictures into: SNS_SHOTS_DIR, else `screenshots`
    // in the working directory. Made if it is not there.
    Q_INVOKABLE QString shotsDirectory() const;

    [[nodiscard]] bool mediaBackendAvailable() const;

private:
    // Everything one parent area is made of: the store, the phase data and the
    // controller over them. Held together because the controller points at the
    // other two by address.
    struct ParentData {
        sns::PhaseSet phases = sns::app::demo::phases();
        sns::Store store = sns::Store::in_memory();
        // Handed to the controller only by useParentGoals().
        sns::GoalStore goals = sns::GoalStore::in_memory();
        sns::Lexicon lexicon;
        sns::app::ParentController controller;
    };

    // The dictionary and store a confirmed Family Assistant board is played
    // over, for as long as the maker that hands them out is installed.
    struct AssistData {
        sns::Dictionary dictionary;
        sns::Store store = sns::Store::in_memory();
        // The day a round records its finds on (the suites' fixed Friday).
        sns::Day today = sns::day_from_civil(2026, 10, 16);
    };

    void resetParent(bool busy);
    void resetScan();
    void resetAssist();
    void setContextProperty(const char* name, QObject* object);

    std::unique_ptr<ParentData> parent_;
    std::vector<std::unique_ptr<ParentData>> retired_parents_;

    std::unique_ptr<sns::app::ScanModel> scan_;
    std::vector<std::unique_ptr<sns::app::ScanModel>> retired_scans_;
    // Declared before the scans so it is destroyed after them: a model's
    // destructor stops its camera, and the source has to outlive it.
    std::vector<std::unique_ptr<sns::app::CameraSource>> cameras_;

    std::unique_ptr<sns::app::AssistModel> assist_;
    std::vector<std::unique_ptr<sns::app::AssistModel>> retired_assists_;
    std::vector<std::shared_ptr<AssistData>> assist_data_;
    std::optional<sns::app::ScopedAssistGameMaker> assist_maker_;

    // The backend useRefusedCamera() made, owned by its source in cameras_.
    sns::app::test::FakeCameraBackend* refused_camera_ = nullptr;
    int settings_opened_ = 0;

    QuickGoals goals_;
    std::unique_ptr<sns::app::LanguageManager> language_;
    QQmlEngine* engine_ = nullptr;
    qint64 clock_ = 1000;
    sns::Day today_ = sns::day_from_civil(2026, 10, 16);
};
