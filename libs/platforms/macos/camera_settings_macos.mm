// SPDX-License-Identifier: GPL-3.0-or-later
#import <AppKit/AppKit.h>
#import <Foundation/Foundation.h>

#include "sns/platform/camera.hpp"

namespace sns::platform::camera {

bool has_permission_settings() noexcept {
    return true;
}

// System Settings, Privacy & Security, Camera: the list of apps with a switch each.
void open_permission_settings() {
    NSURL* page = [NSURL
        URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_Camera"];
    [NSWorkspace.sharedWorkspace openURL:page];
}

}  // namespace sns::platform::camera
