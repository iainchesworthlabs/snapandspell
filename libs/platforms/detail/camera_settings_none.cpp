// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/platform/camera.hpp"

namespace sns::platform::camera {

// A platform with no settings page for one app's camera: a desktop whose programs are
// not asked about the camera, and a web page, which cannot open its browser's settings.

bool has_permission_settings() noexcept {
    return false;
}

void open_permission_settings() {}

}  // namespace sns::platform::camera
