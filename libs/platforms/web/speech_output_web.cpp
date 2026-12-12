// SPDX-License-Identifier: GPL-3.0-or-later
#include <emscripten.h>

#include <algorithm>
#include <cstddef>
#include <string>

#include "sns/platform/speech_output.hpp"

// The JavaScript in EM_JS is the browser's, not C++: the formatter must not touch it.
// clang-format off
namespace {

// Whether the browser has a local English voice. A browser loads its voice list after the page starts,
// so the list is asked for here and again when it announces a change. A voice whose `localService` is
// false is spoken by a server and is never used: the program sends nothing anywhere.
//
// Which English voice is the same choice the other builds make (apps/app/src/feedback/voice_choice.cpp;
// keep the two in step): the voice for the device's own region first, then one whose name marks it as a
// natural one, and a robot or novelty voice only when nothing else is there. The browser lists voices in
// no useful order, and taking the first is how a child got the worst one.
EM_JS(int, sns_web_speech_available, (), {
    if (typeof window === 'undefined' || !window.speechSynthesis) {
        return 0;
    }
    const sns = (Module.snsWebSpeech = Module.snsWebSpeech || {voice: null, listening: false});
    const natural = /natural|neural|premium|enhanced|siri|wavenet/;
    const robot = /espeak|festival|flite|mbrola|compact/;
    const novelty = /^(albert|bad news|bahh|bells|boing|bruce|bubbles|cellos|deranged|fred|good news|hysterical|jester|kathy|organ|pipe organ|ralph|superstar|trinoids|whisper|wobble|zarvox)(?![a-z])/;
    const tagOf = (lang) => lang.toLowerCase().replace(/_/g, '-').split('-');
    const score = (v, device) => {
        const name = v.name.toLowerCase();
        const tag = tagOf(v.lang);
        let s = 0;
        if (device[0] === 'en' && device[1] && tag[1] === device[1]) {
            s += 100;
        }
        if (natural.test(name)) {
            s += 40;
        }
        if (robot.test(name) || novelty.test(name)) {
            s -= 200;
        }
        return s;
    };
    const pick = () => {
        const device = tagOf(navigator.language || '');
        let best = null;
        let bestScore = 0;
        for (const v of window.speechSynthesis.getVoices()) {
            if (!v.localService || !v.lang || tagOf(v.lang)[0] !== 'en') {
                continue;
            }
            const s = score(v, device);
            if (best === null || s > bestScore) {
                best = v;
                bestScore = s;
            }
        }
        sns.voice = best;
    };
    pick();
    if (!sns.listening) {
        sns.listening = true;
        window.speechSynthesis.addEventListener('voiceschanged', pick);
    }
    return sns.voice ? 1 : 0;
});

// The chosen voice's name, as UTF-8 in `out` (at most `capacity` bytes with the terminating zero).
// Returns the number of bytes written before the zero.
EM_JS(int, sns_web_speech_voice_name, (char* out, int capacity), {
    const sns = Module.snsWebSpeech;
    const name = sns && sns.voice ? sns.voice.name : '';
    const bytes = new TextEncoder().encode(name);
    const n = Math.min(bytes.length, capacity - 1);
    HEAPU8.set(bytes.subarray(0, n), out);
    HEAPU8[out + n] = 0;
    return n;
});

EM_JS(void, sns_web_speech_say, (const char* text, double volume), {
    const sns = Module.snsWebSpeech;
    if (!sns || !sns.voice) {
        return;
    }
    const utterance = new SpeechSynthesisUtterance(UTF8ToString(text));
    utterance.voice = sns.voice;
    utterance.lang = sns.voice.lang;
    utterance.volume = volume;
    // A little slower than natural: easier for a beginning reader to follow.
    utterance.rate = 0.85;
    window.speechSynthesis.cancel();
    window.speechSynthesis.speak(utterance);
});

EM_JS(void, sns_web_speech_stop, (), {
    if (typeof window !== 'undefined' && window.speechSynthesis) {
        window.speechSynthesis.cancel();
    }
});

}  // namespace
// clang-format on

namespace sns::platform {

bool speech_output_available() {
    return sns_web_speech_available() != 0;
}

std::string speech_voice_name() {
    if (!speech_output_available()) {
        return {};
    }
    char buffer[256];
    const int length = sns_web_speech_voice_name(buffer, static_cast<int>(sizeof buffer));
    return std::string(buffer, static_cast<std::size_t>(length));
}

void speak(std::string_view utf8, double volume) {
    if (utf8.empty() || !speech_output_available()) {
        return;
    }
    const std::string text(utf8);
    sns_web_speech_say(text.c_str(), std::clamp(volume, 0.0, 1.0));
}

void stop_speaking() {
    sns_web_speech_stop();
}

}  // namespace sns::platform
