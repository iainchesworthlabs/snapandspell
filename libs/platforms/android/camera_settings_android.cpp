// SPDX-License-Identifier: GPL-3.0-or-later
#include <QCoreApplication>
#include <QJniEnvironment>
#include <QJniObject>
#include <QString>

#include "sns/platform/camera.hpp"

namespace sns::platform::camera {

bool has_permission_settings() noexcept {
    return true;
}

// The system's page for this app (Settings, Apps, Snap and Spell), which leads to its
// permissions: startActivity(new Intent(ACTION_APPLICATION_DETAILS_SETTINGS,
// Uri.fromParts("package", <this package>, null))).
void open_permission_settings() {
    const QJniObject context = QNativeInterface::QAndroidApplication::context();
    if (!context.isValid()) {
        return;
    }
    const QJniObject package = context.callObjectMethod("getPackageName", "()Ljava/lang/String;");
    const QJniObject scheme = QJniObject::fromString(QStringLiteral("package"));
    const QJniObject page = QJniObject::callStaticObjectMethod(
        "android/net/Uri", "fromParts",
        "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;",
        scheme.object<jstring>(), package.object<jstring>(), static_cast<jstring>(nullptr));
    const QJniObject action =
        QJniObject::fromString(QStringLiteral("android.settings.APPLICATION_DETAILS_SETTINGS"));
    const QJniObject intent("android/content/Intent", "(Ljava/lang/String;Landroid/net/Uri;)V",
                            action.object<jstring>(), page.object());
    if (!intent.isValid()) {
        return;
    }
    // Intent.FLAG_ACTIVITY_NEW_TASK: the settings are a task of their own, and the flag
    // is needed when the context is not an activity.
    constexpr jint new_task = 0x10000000;
    intent.callObjectMethod("addFlags", "(I)Landroid/content/Intent;", new_task);
    context.callMethod<void>("startActivity", "(Landroid/content/Intent;)V", intent.object());
    // A device with no such page throws; the app stays as it was.
    QJniEnvironment().checkAndClearExceptions();
}

}  // namespace sns::platform::camera
