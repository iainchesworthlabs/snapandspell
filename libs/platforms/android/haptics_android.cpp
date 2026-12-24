// SPDX-License-Identifier: GPL-3.0-or-later
#include <QCoreApplication>
#include <QJniObject>
#include <QTimer>
#include <chrono>

#include "sns/platform/haptics.hpp"

// Android's haptics: the touch feedback of the window's own view
// (View.performHapticFeedback). It is used in place of the Vibrator service
// because it needs no permission, so the camera stays the only one the program
// asks for (packaging/package-source/AndroidManifest.xml), and because it follows
// the touch feedback setting of the device.

namespace sns::platform {
namespace {

// android.view.HapticFeedbackConstants, both older than the lowest level the
// program supports.
constexpr jint virtual_key = 1;    // a click
constexpr jint context_click = 6;  // a tick, lighter than a click

// Between the two taps of a double tap.
constexpr std::chrono::milliseconds double_tap_gap{120};

// A view is touched on Android's own main thread, which is not Qt's.
void perform(jint feedback) {
    QNativeInterface::QAndroidApplication::runOnAndroidMainThread([feedback] {
        if (!QNativeInterface::QAndroidApplication::isActivityContext()) {
            return;
        }
        const QJniObject activity = QNativeInterface::QAndroidApplication::context();
        const QJniObject window = activity.callObjectMethod("getWindow", "()Landroid/view/Window;");
        if (!window.isValid()) {
            return;
        }
        const QJniObject view = window.callObjectMethod("getDecorView", "()Landroid/view/View;");
        if (view.isValid()) {
            view.callMethod<jboolean>("performHapticFeedback", "(I)Z", feedback);
        }
    });
}

[[nodiscard]] bool has_vibrator() {
    const QJniObject context = QNativeInterface::QAndroidApplication::context();
    const QJniObject name = QJniObject::fromString(QStringLiteral("vibrator"));
    const QJniObject vibrator = context.callObjectMethod(
        "getSystemService", "(Ljava/lang/String;)Ljava/lang/Object;", name.object<jstring>());
    return vibrator.isValid() && vibrator.callMethod<jboolean>("hasVibrator", "()Z");
}

}  // namespace

bool can_vibrate() {
    static const bool supported = has_vibrator();
    return supported;
}

bool vibrate(HapticPattern pattern) {
    if (!can_vibrate()) {
        return false;
    }
    switch (pattern) {
        case HapticPattern::light:
            perform(context_click);
            return true;
        case HapticPattern::medium:
            perform(virtual_key);
            return true;
        case HapticPattern::double_tap:
            perform(context_click);
            QTimer::singleShot(double_tap_gap, [] { perform(context_click); });
            return true;
    }
    return false;
}

}  // namespace sns::platform
