// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <string>
#include <string_view>

// A platform's own voice, for a build whose Qt has no TextToSpeech (the browser's). Where the kit
// has Qt TextToSpeech the application uses that (apps/app/src/variants/speech-texttospeech); where
// it has not, the speech variant forwards here. There is exactly one definition per platform, named
// in its platform.cmake:
//
//   - the web: the browser's speech synthesis (libs/platforms/web/speech_output_web.cpp), through a
//     voice that runs on the device only: some browsers list voices that send the text to a server,
//     and the program sends nothing anywhere;
//   - the others: detail/speech_output_none.cpp, which has no voice and answers false.
//
// The word said is also on the screen, so a platform with no voice loses nothing.

namespace sns::platform {

// `language` is one of the interface's codes ("en", "zh_CN"): what is said is in it, and only a
// voice of that language says it.

// Whether there is an English voice, which is what the words of the board need, at this moment.
[[nodiscard]] bool speech_output_available();

// The name of the voice of a language, as the platform gives it ("Daniel (Enhanced)"), or an empty
// string where there is none. Shown to a parent so that a voice that sounds wrong can be named;
// nothing reads it back.
[[nodiscard]] std::string speech_voice_name(std::string_view language);

// Says `utf8` (a word or a sentence) at `volume` (0 to 1), in place of whatever is being said.
// Never blocks, says nothing where there is no voice, and is safe to call at any time.
void speak(std::string_view utf8, std::string_view language, double volume);

// Whether something is being said, or is about to be, at this moment.
[[nodiscard]] bool speaking();

// Stops whatever is being said. Safe when nothing is.
void stop_speaking();

}  // namespace sns::platform
