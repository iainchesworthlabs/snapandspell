// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Lagoon
import "SizeMatrix.js" as SizeMatrix

// The size matrix as a test case. A suite for a screen or a kit component is
// this, with the things to try:
//
//   SizeMatrixCase {
//       name: "SizeMatrixHome"
//       subjects: [homeComponent]            // Components, each made to fill the stage
//       Component { id: homeComponent; LagoonHome { } }
//   }
//
// Each subject is created at every size and text scale of SizeMatrix.sizes
// (900x620, 900x1200, 1024x768, 2400x1200 and 150% text) and every interactive
// item under it - anything that takes Tab focus - is audited (SizeMatrix.js):
// at least 48 dp each way, wholly inside the window and its clipping parents,
// no truncated label, no two controls on top of each other. A finding fails the
// case with each problem named.
//
// A subject that is not whole the moment it is made (a goal-word board is made by a job on another thread,
// and a Debug build with its sanitizer takes seconds over it) says so with an `auditReady` property, a bool: the
// case waits for it to be true before it looks, so that the audit is of the screen it is about and not of
// the one before it. A subject with no such property is looked at after `settle`.
//
// `knownIssues` is the escape hatch for a screen whose stream has not fixed
// something yet: a list of substrings, and a finding that contains one is
// reported in the log but does not fail. It is a ratchet like the lint
// allow-list - an entry that matches nothing fails the case, so the list can
// only shrink.
TestCase {
    id: root

    when: windowShown
    visible: true
    width: 800
    height: 600

    // Components to try; each takes the stage's width and height.
    property var subjects: []
    property var sizes: SizeMatrix.sizes
    // The languages each size is also held to, [{code, rtl}]: English alone by default; a suite of the
    // long translations (German), the right-to-left (Hebrew) and the wide scripts (Japanese) names them.
    property var languages: [{code: "en", rtl: false}]
    property var knownIssues: []
    // Indexes of subjects that must fit a phone's screen without scrolling (SizeMatrix.scrollingPages), at
    // the sizes marked `onePage`: Home, Solo Play's box and its board.
    property var onePageSubjects: []
    // The same, at the upright phone sizes only (a size taller than it is wide), for a
    // screen that scrolls a little on its side.
    property var onePageUprightSubjects: []
    // Indexes of subjects that cannot be made on this machine, and why (a live camera view with
    // no Qt Multimedia backend): their rows are skipped, the others run.
    property var skipSubjects: []
    property string skipReason: ""
    // Time for a layout to settle after a resize or a scale change.
    property int settle: 50
    // How long a subject that has an `auditReady` property is given to be ready.
    property int readyTimeout: 30000

    Item {
        id: stage
    }

    function init() {
        failOnWarning(/.?/)
        LagoonTheme.colourScheme = "light"
        LagoonTheme.textScale = 1.0
        LagoonTheme.reducedMotion = true
        LagoonTheme.rightToLeft = false
    }

    function useLanguage(language) {
        fixture.useLanguage(language.code)
        LagoonTheme.language = language.code
        LagoonTheme.rightToLeft = language.rtl
    }

    function cleanup() {
        fixture.useLanguage("en")
        LagoonTheme.language = "en"
        LagoonTheme.colourScheme = "system"
        LagoonTheme.textScale = 1.0
        LagoonTheme.reducedMotion = false
        LagoonTheme.rightToLeft = false
    }

    // Waits for a subject that has `auditReady` to have it true. The board of a goal-word game is made on
    // another thread: in a Debug build with the address sanitizer it is not there after the settle, and
    // an audit that runs before it holds the box and nothing of the board (every slot of it missing).
    function awaitReady(item, tag) {
        if (item.auditReady === undefined) {
            return;
        }
        tryVerify(() => item.auditReady === true, root.readyTimeout, tag + ": the subject was ready");
        wait(root.settle);
    }

    // Destroys a subject and waits until it is gone. `destroy()` only queues the deletion: left to
    // the end of the test function, the deletion runs after cleanup() has reset the theme, or, in
    // the last row of a file, as the engine is torn down, and a screen deleted then warns about
    // its own half-gone bindings (a Label with no specFor, a ScrollCue with no Flickable).
    function discard(item) {
        const before = root.deleted;
        marker.createObject(item);
        item.destroy();
        tryVerify(() => root.deleted === before + 1, 5000, "the subject was deleted");
    }

    // How many markers have been deleted with their subjects.
    property int deleted: 0
    Component {
        id: marker
        QtObject {
            Component.onDestruction: root.deleted++
        }
    }

    function test_matrix_data() {
        const rows = [];
        for (let subject = 0; subject < root.subjects.length; ++subject) {
            for (const size of root.sizes) {
                for (const language of root.languages) {
                    rows.push({
                        tag: "subject " + subject + " at " + size.w + "x" + size.h + " text " + Math.round(size.scale * 100) + "%"
                             + (root.languages.length > 1 ? " in " + language.code : ""),
                        subject: subject,
                        w: size.w,
                        h: size.h,
                        scale: size.scale,
                        onePage: size.onePage === true && (root.onePageSubjects.indexOf(subject) >= 0
                                 || (size.h > size.w && root.onePageUprightSubjects.indexOf(subject) >= 0)),
                        language: language
                    });
                }
            }
        }
        return rows;
    }

    function test_matrix(data) {
        if (root.skipSubjects.indexOf(data.subject) >= 0) {
            skip(root.skipReason);
        }
        LagoonTheme.textScale = data.scale;
        root.useLanguage(data.language);
        stage.width = data.w;
        stage.height = data.h;
        const item = root.subjects[data.subject].createObject(stage, {width: data.w, height: data.h});
        verify(item !== null, "the subject was created");
        // A subject that resets the fixture (a game) put English back; the screen retranslates.
        root.useLanguage(data.language);
        wait(root.settle);
        root.awaitReady(item, data.tag);

        // A screen still settling (a board easing into place on a slow machine) is a pixel off for a
        // moment: a finding must still be there a little later to count.
        const check = function () {
            const problems = SizeMatrix.audit(item, LagoonTheme.targetMin);
            return data.onePage ? problems.concat(SizeMatrix.scrollingPages(item)) : problems;
        };
        let found = check();
        for (let again = 0; again < 3 && found.length > 0; ++again) {
            wait(400);
            found = check();
        }
        const failing = [];
        const used = {};
        for (const finding of found) {
            let known = false;
            for (const issue of root.knownIssues) {
                if (finding.indexOf(issue) >= 0) {
                    known = true;
                    used[issue] = true;
                }
            }
            if (known) {
                console.log("known issue (" + data.tag + "): " + finding);
            } else {
                failing.push(finding);
            }
        }
        root.discard(item);
        compare(failing.length, 0, data.tag + ":\n  " + failing.join("\n  "));
    }

    // A known issue that no longer happens must come off the list. Checked once,
    // at the largest text size on the smallest window, where most things do.
    function test_knownIssuesStillHappen() {
        if (root.knownIssues.length === 0) {
            skip("no known issues");
        }
        const stale = root.knownIssues.slice();
        for (let subject = 0; subject < root.subjects.length; ++subject) {
            for (const size of root.sizes) {
                LagoonTheme.textScale = size.scale;
                stage.width = size.w;
                stage.height = size.h;
                const item = root.subjects[subject].createObject(stage, {width: size.w, height: size.h});
                wait(root.settle);
                root.awaitReady(item, "known issues");
                const found = SizeMatrix.audit(item, LagoonTheme.targetMin);
                root.discard(item);
                for (const finding of found) {
                    for (let i = stale.length - 1; i >= 0; --i) {
                        if (finding.indexOf(stale[i]) >= 0) {
                            stale.splice(i, 1);
                        }
                    }
                }
            }
        }
        compare(stale.length, 0, "known issues that no longer happen (remove them): " + stale.join(" | "));
    }
}
