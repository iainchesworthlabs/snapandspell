// SPDX-License-Identifier: GPL-3.0-or-later
// The Lagoon gallery in a window (docs/testing.md, "The Lagoon gallery"). A developer's program: it
// shows every component of apps/app/qml/lagoon in every state.
//
//   sns_lagoon_gallery [--phone] [--page <name>] [--night] [--reduced] [--demo]
//
// --demo plays the motion of the board page once, prints how long the frames took and leaves.
#include <QElapsedTimer>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QVariant>
#include <algorithm>
#include <cstddef>
#include <cstdio>
#include <vector>

int main(int argc, char* argv[]) {
    QGuiApplication application(argc, argv);
    for (const char* font :
         {":/fonts/Andika-Regular.ttf", ":/fonts/Andika-Bold.ttf", ":/fonts/Fredoka-Medium.ttf",
          ":/fonts/Fredoka-SemiBold.ttf", ":/fonts/Fredoka-Bold.ttf"}) {
        if (QFontDatabase::addApplicationFont(QString::fromLatin1(font)) < 0) {
            std::fprintf(stderr, "The font %s could not be loaded.\n", font);
        }
    }

    const QStringList arguments = application.arguments();
    const qsizetype page_at = arguments.indexOf(QStringLiteral("--page"));
    const bool demo = arguments.contains(QStringLiteral("--demo"));

    QQmlApplicationEngine engine;
    engine.setInitialProperties({
        {QStringLiteral("phone"), arguments.contains(QStringLiteral("--phone"))},
        {QStringLiteral("night"), arguments.contains(QStringLiteral("--night"))},
        {QStringLiteral("reducedMotion"), arguments.contains(QStringLiteral("--reduced"))},
        {QStringLiteral("demo"), demo},
        {QStringLiteral("page"), page_at >= 0 && page_at + 1 < arguments.size()
                                     ? arguments.at(page_at + 1)
                                     : QStringLiteral("board")},
    });
    engine.loadFromModule("SnapAndSpell.LagoonGallery", "LagoonGalleryWindow");
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }

    QElapsedTimer since_last;
    std::vector<double> intervals;
    auto* window = qobject_cast<QQuickWindow*>(engine.rootObjects().constFirst());
    if (demo && window != nullptr) {
        // The window asks for a frame all the time while the demo runs, so the gaps between
        // presented frames are the frame times.
        QObject::connect(
            window, &QQuickWindow::frameSwapped, &application,
            [&since_last, &intervals] {
                if (since_last.isValid()) {
                    intervals.push_back(static_cast<double>(since_last.nsecsElapsed()) / 1.0e6);
                }
                since_last.start();
            },
            Qt::QueuedConnection);
        QObject::connect(window, SIGNAL(demoFinished()), &application, SLOT(quit()));
    }

    const int result = QGuiApplication::exec();
    if (demo && !intervals.empty()) {
        std::ranges::sort(intervals);
        const auto at = [&intervals](double share) {
            return intervals[static_cast<std::size_t>(share *
                                                      static_cast<double>(intervals.size() - 1))];
        };
        std::printf("frames %zu, interval ms: median %.1f, 95th %.1f, 99th %.1f, longest %.1f\n",
                    intervals.size(), at(0.5), at(0.95), at(0.99), intervals.back());
    }
    return result;
}
