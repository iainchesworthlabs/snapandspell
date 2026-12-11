// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QList>
#include <QMetaObject>
#include <QObject>
#include <QSize>
#include <QtGlobal>
#include <functional>
#include <memory>
#include <optional>

#include "camera_backend.hpp"

// What the Qt Multimedia camera backend lets a test reach. Only the multimedia
// variant has this header (apps/app/src/variants/camera-multimedia); the shared
// interface, camera_backend.hpp, names no Qt Multimedia type, and a kit without
// the module never sees this file.

class QVideoSink;

namespace sns::app {

// What the backend asks the platform about the camera permission: its state now,
// and a question to the person. The seam exists so that a test can answer for the
// platform: the real answers come from the application (Qt's QCameraPermission),
// which a test run cannot be made to ask.
struct CameraPermission {
    std::function<Qt::PermissionStatus()> status;
    // Asks. `answered` is called later, with the answer, as long as `context`
    // lives; never from inside this call.
    std::function<void(const QObject* context, std::function<void(Qt::PermissionStatus)> answered)>
        request;
};

// The application's: Qt's QCameraPermission, or "granted" when there is no
// application to ask through (a camera made before one).
[[nodiscard]] CameraPermission application_camera_permission();

// A backend that asks `permission` rather than the application.
[[nodiscard]] std::unique_ptr<CameraBackend> make_camera_backend(CameraPermission permission);

// Which of a camera's formats to ask for, by their sizes: the smallest whose long side is at least
// `wanted_long_side` (enough letters in the picture for the reader, and not more than it can use),
// or the largest there is when none reaches it. The first of equals. Nullopt for no formats.
[[nodiscard]] std::optional<qsizetype> preferred_format_index(const QList<QSize>& sizes,
                                                              int wanted_long_side = 1280);

// Shows `from`'s frames in the QML VideoOutput `video_output`. A VideoOutput
// owns its sink and its "videoSink" property is read-only: it is read here, and
// the frames are forwarded into it. The result is the connection, which is
// invalid (and nothing is shown) when the item has no video sink. The forward
// ends when `context` or the item's sink is destroyed, or the connection is
// disconnected.
[[nodiscard]] QMetaObject::Connection forward_frames(QVideoSink& from, QObject* video_output,
                                                     const QObject* context);

}  // namespace sns::app
