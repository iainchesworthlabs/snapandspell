// SPDX-License-Identifier: GPL-3.0-or-later
#import <CoreHaptics/CoreHaptics.h>
#import <UIKit/UIKit.h>

#include "sns/platform/haptics.hpp"

// The iPhone's haptics: UIKit's feedback generators, which follow the System
// Haptics switch in the device's settings and need no permission. An iPad has no
// haptic engine; UIKit accepts the call there and does nothing, so Core Haptics
// is asked first whether there is one.
//
// UIKit wants its main thread, which is the thread Qt runs the interface on. The
// generators are made once and kept for the life of the program, so the code is
// the same with and without automatic reference counting.

namespace sns::platform {

bool can_vibrate() {
    static const bool supported = [CHHapticEngine capabilitiesForHardware].supportsHaptics == YES;
    return supported;
}

bool vibrate(HapticPattern pattern) {
    if (!can_vibrate()) {
        return false;
    }
    switch (pattern) {
        case HapticPattern::light: {
            static UIImpactFeedbackGenerator* const light =
                [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
            [light impactOccurred];
            return true;
        }
        case HapticPattern::medium: {
            static UIImpactFeedbackGenerator* const medium =
                [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
            [medium impactOccurred];
            return true;
        }
        case HapticPattern::double_tap: {
            // The system's "success" is two taps.
            static UINotificationFeedbackGenerator* const success =
                [[UINotificationFeedbackGenerator alloc] init];
            [success notificationOccurred:UINotificationFeedbackTypeSuccess];
            return true;
        }
    }
    return false;
}

}  // namespace sns::platform
