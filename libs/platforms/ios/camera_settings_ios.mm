// SPDX-License-Identifier: GPL-3.0-or-later
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#include "sns/platform/camera.hpp"

namespace sns::platform::camera {

bool has_permission_settings() noexcept {
    return true;
}

// The Settings app at this app's own page, where the Camera switch is. iOS ends the
// app if the switch is changed, so the person comes back to a new start of it.
void open_permission_settings() {
    NSURL* page = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
    [UIApplication.sharedApplication openURL:page options:@{} completionHandler:nil];
}

}  // namespace sns::platform::camera
