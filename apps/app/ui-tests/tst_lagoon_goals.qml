// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell.Lagoon

// Lagoon's goal words and what flies to them: the slot's states, the row, the motion layer and the confetti.
// End states, not frames (docs/design/lagoon/motion.md, "For the implementation").
TestCase {
    id: testCase
    name: "LagoonGoals"
    when: windowShown
    visible: true
    width: 600
    height: 600

    Component {
        id: slotComponent
        GoalSlot {
            width: 200
            word: "mop"
            family: "home"
        }
    }

    Component {
        id: rowComponent
        GoalSlotRow {
            width: 400
            heading: "Words to find"
            goals: [
                {word: "ant", letters: 3, family: "animals", found: true},
                {word: "pie", letters: 3, family: "food", found: false},
                {word: "mop", letters: 3, family: "home", found: false}
            ]
        }
    }

    Component {
        id: stageComponent
        Item {
            width: 400
            height: 400
            property alias from: fromItem
            property alias to: toItem
            property alias motionLayer: motion

            Item {
                id: fromItem
                x: 40
                y: 300
                width: 40
                height: 40
            }
            Item {
                id: toItem
                x: 300
                y: 60
                width: 36
                height: 36
            }
            MotionLayer {
                id: motion
            }
        }
    }

    Component {
        id: confettiComponent
        ConfettiBurst {
            width: 400
            height: 400
        }
    }

    function init() {
        failOnWarning(/.?/)
        LagoonTheme.reducedMotion = false
    }

    function cleanup() {
        LagoonTheme.reducedMotion = false
    }

    function test_theSlotsStatesAndHeights() {
        const slot = createTemporaryObject(slotComponent, testCase)
        verify(slot)
        compare(slot.slotState, "empty")
        verify(slot.jewelItem !== null)
        compare(slot.implicitHeight, 52)

        slot.found = true
        compare(slot.slotState, "filled")
        slot.fresh = true
        compare(slot.slotState, "fresh")

        slot.compact = true
        compare(slot.implicitHeight, 38)
    }

    function test_receiveEndsFoundAndFreshAndFreshClears() {
        const slot = createTemporaryObject(slotComponent, testCase)
        slot.receive()
        compare(slot.found, true)
        compare(slot.fresh, true)
        compare(slot.slotState, "fresh")
        tryCompare(slot, "fresh", false, LagoonTheme.flight.freshHold + 2000)
        compare(slot.slotState, "filled")
        tryCompare(slot, "scale", 1)
    }

    function test_reducedMotionReceiveOnlyFades() {
        LagoonTheme.reducedMotion = true
        const slot = createTemporaryObject(slotComponent, testCase)
        slot.receive()
        compare(slot.slotState, "filled")
        compare(slot.scale, 1)
        tryCompare(slot, "reveal", 1, 1000)
        compare(slot.scale, 1)
    }

    function test_theRowMakesASlotForEachGoal() {
        const row = createTemporaryObject(rowComponent, testCase)
        verify(row)
        for (let i = 0; i < 3; ++i)
            verify(row.slotAt(i) !== null)
        compare(row.slotAt(3), null)
        compare(row.slotAt(0).slotState, "filled")
        compare(row.slotAt(1).slotState, "empty")
        compare(row.foundCount, 1)
        verify(row.bonusTarget() !== null)
        verify(row.implicitHeight > 2 * LagoonTheme.slotHeight)

        row.fill(1, "pie")
        compare(row.foundCount, 2)
        compare(row.slotAt(1).found, true)
        compare(row.slotAt(1).word, "pie")

        // A new model starts again.
        row.goals = [{word: "tin", letters: 3, family: "home", found: false}]
        compare(row.foundCount, 0)
        compare(row.slotAt(0).slotState, "empty")
    }

    function test_theRowTakesBonusWords() {
        const row = createTemporaryObject(rowComponent, testCase, {compact: true})
        row.bonusWords = ["tin"]
        row.bonusWords = ["tin", "sit", "pin"]
        compare(row.hiddenChips, 1)
        LagoonTheme.reducedMotion = true
        row.bonusWords = ["tin", "sit", "pin", "nip"]
        compare(row.hiddenChips, 2)
    }

    function test_aFlightArrivesOnce() {
        const stage = createTemporaryObject(stageComponent, testCase)
        let arrivals = 0
        stage.motionLayer.fly("home", stage.from, stage.to, {duration: 60, arrived: () => ++arrivals})
        compare(stage.motionLayer.inFlight, 1)
        compare(arrivals, 0)
        tryCompare(stage.motionLayer, "inFlight", 0, 2000)
        compare(arrivals, 1)
        wait(100)
        compare(arrivals, 1)
    }

    function test_reducedMotionArrivesAtOnce() {
        LagoonTheme.reducedMotion = true
        const stage = createTemporaryObject(stageComponent, testCase)
        let arrivals = 0
        stage.motionLayer.fly("home", stage.from, stage.to, {delay: 500, arrived: () => ++arrivals})
        compare(arrivals, 1)
        compare(stage.motionLayer.inFlight, 0)
    }

    function test_finishCompletesEveryFlight() {
        const stage = createTemporaryObject(stageComponent, testCase)
        let first = 0
        let second = 0
        stage.motionLayer.fly("home", stage.from, stage.to, {duration: 5000, arrived: () => ++first})
        stage.motionLayer.fly("bonus", stage.from, stage.to, {delay: 5000, arrived: () => ++second})
        compare(stage.motionLayer.inFlight, 2)
        stage.motionLayer.finish()
        compare(stage.motionLayer.inFlight, 0)
        compare(first, 1)
        compare(second, 1)
        wait(50)
        compare(first, 1)
        compare(second, 1)
    }

    function test_aTargetThatGoesMidFlightIsNoError() {
        const stage = createTemporaryObject(stageComponent, testCase)
        const target = createTemporaryObject(slotComponent, stage)
        let arrivals = 0
        stage.motionLayer.fly("home", stage.from, target, {duration: 120, arrived: () => ++arrivals})
        target.destroy()
        tryCompare(stage.motionLayer, "inFlight", 0, 2000)
        compare(arrivals, 1)
    }

    function test_theConfettiRunsThenStopsByItself() {
        const confetti = createTemporaryObject(confettiComponent, testCase)
        compare(confetti.running, false)
        confetti.burst(200, 100)
        compare(confetti.running, true)
        compare(confetti.bits.length, LagoonTheme.cleared.confettiPieces)
        tryCompare(confetti, "running", false, LagoonTheme.cleared.confettiLife + 2000)
        compare(confetti.bits.length, 0)
    }

    function test_theConfettiCanBeHeldStill() {
        const confetti = createTemporaryObject(confettiComponent, testCase, {seed: 7})
        confetti.showAt(200, 100, 500)
        compare(confetti.running, false)
        compare(confetti.bits.length, confetti.pieces)
        const first = JSON.stringify(confetti.bits)
        confetti.showAt(200, 100, 500)
        compare(JSON.stringify(confetti.bits), first)
        confetti.stop()
        compare(confetti.bits.length, 0)
    }

    function test_reducedMotionHasNoConfetti() {
        LagoonTheme.reducedMotion = true
        const confetti = createTemporaryObject(confettiComponent, testCase)
        confetti.burst(200, 100)
        compare(confetti.running, false)
        compare(confetti.bits.length, 0)
    }
}
