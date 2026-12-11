// SPDX-License-Identifier: GPL-3.0-or-later
#include "test_fonts.hpp"

#include <QDir>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QString>
#include <QtLogging>
#include <array>

namespace sns::app::test {

bool load_house_fonts() {
    static const bool loaded = [] {
        // The same fourteen files as SNS_FONT_FILES in apps/app/CMakeLists.txt.
        constexpr std::array<const char*, 14> files = {
            "PixelifySans-Medium.ttf",    "PixelifySans-Bold.ttf",   "Silkscreen-Regular.ttf",
            "Andika-Regular.ttf",         "Andika-Bold.ttf",         "NotoSansSC-Regular.ttf",
            "NotoSansSC-Bold.ttf",        "NotoSansJP-Regular.ttf",  "NotoSansJP-Bold.ttf",
            "NotoSansHebrew-Regular.ttf", "NotoSansHebrew-Bold.ttf", "Fredoka-Medium.ttf",
            "Fredoka-SemiBold.ttf",       "Fredoka-Bold.ttf"};
        const QDir directory(QStringLiteral(SNS_TEST_FONTS_DIRECTORY));
        bool all = true;
        for (const char* file : files) {
            const QString path = directory.filePath(QString::fromLatin1(file));
            if (QFontDatabase::addApplicationFont(path) < 0) {
                qWarning() << "The test font" << path << "could not be loaded.";
                all = false;
            }
        }
        QGuiApplication::setFont(QFont(QStringLiteral("Andika")));
        return all;
    }();
    return loaded;
}

}  // namespace sns::app::test
