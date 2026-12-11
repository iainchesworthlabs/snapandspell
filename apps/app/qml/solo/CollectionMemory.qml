// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

// Which words the collection has already shown, for as long as the program runs, so that a jewel earned
// since the last visit can be seen to arrive. Nothing is saved: the first visit of a run has nothing to
// compare with, and nothing arrives.
QtObject {
    id: root

    // An object used as a set of "shelf/word" keys; null before the first visit.
    property var seen: null

    // Takes the keys now on the shelves and returns those that are new since the last call.
    function arrivals(keys) {
        const before = root.seen;
        const now = {};
        const fresh = [];
        for (const key of keys) {
            now[key] = true;
            if (before !== null && before[key] !== true)
                fresh.push(key);
        }
        root.seen = now;
        return fresh;
    }

    function forget() {
        root.seen = null;
    }
}
