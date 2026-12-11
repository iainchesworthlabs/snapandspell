// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell.Lagoon

// Pip, the jewels and the speech bubble: what each pose draws, what moves and what stays still with
// reduced motion, and that the bubble takes the size of its sentence.
TestCase {
    id: testCase
    name: "LagoonPip"
    when: windowShown
    width: 600
    height: 600

    Component {
        id: pipComponent
        Pip {}
    }
    Component {
        id: jewelComponent
        LagoonJewel {}
    }
    Component {
        id: bubbleComponent
        SpeechBubble {}
    }

    function init() {
        failOnWarning(/.?/)
        LagoonTheme.reducedMotion = false
        LagoonTheme.colourScheme = "system"
    }

    function cleanup() {
        LagoonTheme.reducedMotion = false
        LagoonTheme.colourScheme = "system"
    }

    function make(component, properties) {
        const item = createTemporaryObject(component, testCase, properties || {})
        verify(item)
        return item
    }

    function test_everyPoseGivesItsFace_data() {
        return ["idle", "look", "blink", "happy", "cheer", "thinking", "sleepy"].map(pose => ({tag: pose}))
    }

    function test_everyPoseGivesItsFace(data) {
        const pip = make(pipComponent, {pose: data.tag})
        compare(pip.face, data.tag)
        compare(pip.implicitWidth, LagoonTheme.pipSize)
        compare(pip.implicitHeight, LagoonTheme.pipSize)
    }

    function test_idleBreathesAndOtherPosesDoNot() {
        const pip = make(pipComponent)
        verify(pip.breathing)
        pip.pose = "happy"
        verify(!pip.breathing)
    }

    function test_aStillPictureDoesNotBreatheOrSleep() {
        const pip = make(pipComponent, {alive: false, sleepAfter: 20})
        verify(!pip.breathing)
        wait(80)
        verify(!pip.asleep)
        compare(pip.face, "idle")
    }

    function test_cheerShowsThenReturns() {
        const pip = make(pipComponent, {pose: "happy", cheerHold: 100})
        pip.cheer()
        compare(pip.face, "cheer")
        tryVerify(() => pip.lift > 0, 2000)
        tryCompare(pip, "face", "happy", 3000)
        tryCompare(pip, "lift", 0, 3000)
        tryCompare(pip, "stretchX", 1, 3000)
        tryCompare(pip, "stretchY", 1, 3000)
    }

    function test_reducedMotionChangesOnlyTheFace() {
        LagoonTheme.reducedMotion = true
        const pip = make(pipComponent, {cheerHold: 200})
        verify(!pip.breathing)
        pip.cheer(2)
        compare(pip.face, "cheer")
        wait(100)
        verify(!pip.breathing)
        compare(pip.stretchX, 1)
        compare(pip.stretchY, 1)
        compare(pip.lift, 0)
        compare(pip.scale, 1)
        tryCompare(pip, "face", "idle", 3000)
    }

    function test_fallsAsleepAndATouchWakes() {
        const pip = make(pipComponent, {sleepAfter: 100})
        tryCompare(pip, "asleep", true, 2000)
        compare(pip.face, "sleepy")
        verify(!pip.breathing)
        pip.sleepAfter = 60000
        pip.touched()
        verify(!pip.asleep)
        compare(pip.face, "idle")
    }

    function test_onlyAnIdlePipFallsAsleep() {
        const pip = make(pipComponent, {pose: "thinking", sleepAfter: 20})
        wait(80)
        verify(!pip.asleep)
        compare(pip.face, "thinking")
    }

    function test_breathingStartsAgainAfterATouch() {
        const pip = make(pipComponent, {breathAgain: 50})
        pip.touched()
        verify(!pip.breathing)
        tryCompare(pip, "breathing", true, 2000)
    }

    function test_blinksWhileIdle() {
        const pip = make(pipComponent, {blinkMin: 20, blinkMax: 30})
        tryCompare(pip, "face", "blink", 2000)
    }

    function test_looksTowardTheFingerAndReturns() {
        const pip = make(pipComponent)
        pip.lookAt = Qt.point(1000, 0)
        pip.looking = true
        compare(pip.face, "look")
        compare(pip.pupilTarget.x, LagoonTheme.pip.lookMax)
        compare(pip.pupilTarget.y, 0)
        pip.looking = false
        tryCompare(pip, "face", "idle", 3000)
    }

    function test_everyJewelFamilyHasItsShape_data() {
        return Object.keys(LagoonTheme.jewels).map(family => ({tag: family}))
    }

    function test_everyJewelFamilyHasItsShape(data) {
        const jewel = make(jewelComponent, {family: data.tag, size: 48})
        compare(jewel.shape, LagoonTheme.jewels[data.tag].shape)
        verify(jewel.paths[jewel.shape] !== undefined, jewel.shape)
        compare(jewel.implicitWidth, 48)
        compare(jewel.implicitHeight, 48)
    }

    function test_theEmptySocket() {
        const jewel = make(jewelComponent, {family: "food", empty: true})
        compare(jewel.empty, true)
        compare(jewel.shape, "round")
        compare(jewel.implicitWidth, 32)
        compare(jewel.socketColor, LagoonTheme.edge)
    }

    function test_theBubbleTakesTheSizeOfItsText() {
        const bubble = make(bubbleComponent, {text: "Hi!"})
        const width = bubble.implicitWidth
        const height = bubble.implicitHeight
        verify(width > 0 && width < bubble.maximumWidth)

        bubble.text = "Can you find my 5 words?"
        verify(bubble.implicitWidth > width)
        verify(bubble.implicitWidth <= bubble.maximumWidth)

        bubble.text = "Can you find all of the words that are hiding in this very big box of letters?"
        verify(bubble.implicitWidth <= bubble.maximumWidth, "width " + bubble.implicitWidth)
        verify(bubble.implicitHeight > height, "the text wraps")
    }

    function test_theCompactBubbleIsSmallerAndTheTailsDraw() {
        const bubble = make(bubbleComponent, {text: "You found it!"})
        const compact = make(bubbleComponent, {text: "You found it!", compact: true, tail: "down"})
        verify(compact.implicitWidth < bubble.implicitWidth)
        verify(compact.implicitHeight < bubble.implicitHeight)
    }
}
