// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell.Parent
import SnapAndSpell.Lagoon

// The parent area in Lagoon (apps/app/qml/parent/lagoon): the gate, the dashboard, every setting and the
// two resets, driven through the application's own ParentController over the demo data's store and
// phases, with goal-word progress where a case asks for it: the families, the level, touch targets,
// reduced motion and the window shapes.
TestCase {
    id: testCase
    name: "ParentLagoon"
    when: windowShown
    visible: true

    // Room for the settings page without scrolling it: a row outside a clipped Flickable cannot be
    // pressed.
    width: 700
    height: 2800

    Component { id: areaComponent; LagoonParentArea { } }
    Component { id: settingsComponent; LagoonParentSettings { } }
    // What the application's feedback engine offers the settings page: the name of its voice, and
    // whether the device can vibrate.
    Component {
        id: voiceComponent
        QtObject {
            property string voiceName: "Daniel (Enhanced)"
            property bool canVibrate: true
        }
    }
    SignalSpy { id: closedSpy; signalName: "closed" }
    SignalSpy { id: scanSpy; signalName: "scanRequested" }

    // What the shell binds from the parent's settings.
    Binding {
        target: LagoonTheme
        property: "textScale"
        value: parentController.textScale
    }

    function init() {
        failOnWarning(/.?/)
        fixture.reset()
        // A test that made the window low must not leave it so for the next one.
        testCase.width = 700
        testCase.height = 2800
        LagoonTheme.textScale = parentController.textScale
        LagoonTheme.rightToLeft = false
        LagoonTheme.reducedMotion = false
        LagoonTheme.colourScheme = "light"
        LagoonTheme.language = "en"
    }

    function cleanup() {
        parentController.lock()
        parentController.useGateQuestion(false)
        LagoonTheme.rightToLeft = false
        LagoonTheme.reducedMotion = false
    }

    // --- finding things ------------------------------------------------------
    function allItems(root, found) {
        found = found || []
        found.push(root)
        const kids = root.children
        for (let i = 0; i < kids.length; ++i) {
            allItems(kids[i], found)
        }
        return found
    }

    // Every item that is on the screen, hidden branches left out.
    function shownItems(root, found) {
        found = found || []
        if (root.visible === false) {
            return found
        }
        found.push(root)
        const kids = root.children
        for (let i = 0; i < kids.length; ++i) {
            shownItems(kids[i], found)
        }
        return found
    }

    function textsShown(root) {
        return shownItems(root)
            .filter(item => typeof item.text === "string" && item.text !== "" && item.opacity > 0)
            .map(item => item.text)
    }

    function says(root, text) {
        return textsShown(root).indexOf(text) >= 0
    }

    function named(root, name) {
        return allItems(root).find(item => item.objectName === name) ?? null
    }

    // A tab or an option, by what is written on it.
    function control(root, label) {
        return shownItems(root).find(item => item.label === label && item.chosen !== undefined) ?? null
    }

    function area(width, height, feedback) {
        const view = createTemporaryObject(areaComponent, testCase,
                                           { width: width ?? testCase.width, height: height ?? testCase.height,
                                             controller: parentController, feedback: feedback ?? null })
        verify(view !== null)
        return view
    }

    function press(item) {
        verify(item !== null && item !== undefined)
        mouseClick(item, item.width / 2, item.height / 2)
    }

    function openGate(view) {
        parentController.unlockForAssistiveTechnology()
        tryVerify(() => control(view, ParentWording.tabSettings) !== null, 5000)
        wait(100)
    }

    function openPage(view, tab) {
        press(control(view, tab))
        wait(150)
    }

    function openSettings(feedback) {
        const view = area(undefined, undefined, feedback)
        openGate(view)
        openPage(view, ParentWording.tabSettings)
        tryVerify(() => named(view, "setting_help") !== null, 5000)
        return view
    }

    // Brings an item of a page into the window: a long page is longer than the test's own.
    function scrollTo(view, item) {
        const page = named(view, "parentPage")
        const y = item.mapToItem(page.contentItem, 0, 0).y
        page.contentY = Math.max(0, Math.min(page.contentHeight - page.height, y - page.height / 2))
        wait(30)
    }

    // Presses one option of one setting's row.
    function choose(view, key, label) {
        const row = named(view, "setting_" + key)
        verify(row !== null, "no row " + key)
        const option = control(row, label)
        verify(option !== null, "no option " + label + " in " + key)
        scrollTo(view, option)
        press(option)
        // The chosen option grows by its check mark: let the row settle before the next press.
        wait(80)
    }

    function chosenIn(view, key) {
        return shownItems(named(view, "setting_" + key)).filter(item => item.chosen === true).map(item => item.label)
    }

    // --- the gate ------------------------------------------------------------
    function test_theGateShowsOneTargetAndNothingElse() {
        const view = area(834, 1112)
        compare(parentController.unlocked, false)
        verify(says(view, ParentWording.gateTitle))
        verify(says(view, ParentWording.gateInstruction))
        verify(says(view, ParentWording.gateWhy))
        verify(says(view, ParentWording.gateKeys))
        verify(!says(view, LagoonParentWording.gateHoldingNote))
        compare(control(view, ParentWording.tabDashboard), null)
        const hold = named(view, "gateHoldTarget")
        verify(hold !== null)
        compare(hold.width, 300)
        compare(hold.height, 300)
        compare(hold.Accessible.name, ParentWording.gateHoldButton)
    }

    function test_theGateOpensAfterTwoSecondsOfHoldingAndNotBefore() {
        const view = area(834, 1112)
        const hold = named(view, "gateHoldTarget")
        const ring = named(view, "gateRing")

        mousePress(hold, hold.width / 2, hold.height / 2)
        compare(parentController.gateHolding, true)
        const where = hold.mapToItem(view, 0, 0)
        fixture.advance(1000)
        parentController.gateTick(parentController.now())
        fuzzyCompare(ring.share, 0.5, 0.05)
        compare(ring.held, true)
        verify(says(view, LagoonParentWording.gateHoldingNote))
        // The note's arrival moves nothing under the finger.
        compare(hold.mapToItem(view, 0, 0).y, where.y)
        compare(parentController.unlocked, false)

        // Letting go empties the ring: nothing opens.
        mouseRelease(hold, hold.width / 2, hold.height / 2)
        compare(parentController.gateHolding, false)
        compare(ring.share, 0)
        compare(parentController.unlocked, false)

        mousePress(hold, hold.width / 2, hold.height / 2)
        fixture.advance(1999)
        parentController.gateTick(parentController.now())
        compare(parentController.unlocked, false)
        fixture.advance(101)
        parentController.gateTick(parentController.now())
        compare(parentController.unlocked, true)
        mouseRelease(testCase, 0, 0)
        tryVerify(() => control(view, ParentWording.tabDashboard) !== null, 5000)
    }

    // After the hold comes a question a young child cannot answer (docs/store/kids-category.md).
    function test_aQuestionFollowsTheHoldAndAWrongAnswerAsksAnother() {
        parentController.useGateQuestion(true, 3)
        const view = area(834, 1112)
        parentController.unlockForAssistiveTechnology()
        compare(parentController.unlocked, false)
        tryVerify(() => named(view, "gateChoice0") !== null && named(view, "gateChoice0").visible, 5000)
        wait(150)
        // Four buttons, each in a place of its own.
        const places = [0, 1, 2, 3].map(i => named(view, "gateChoice" + i).mapToItem(view, 0, 0))
        for (let i = 1; i < 4; ++i)
            verify(places[i].x !== places[0].x || places[i].y !== places[0].y)
        verify(says(view, LagoonParentWording.gateQuestionTitle))
        const first = parentController.gateQuestion
        verify(says(view, LagoonParentWording.gateQuestion(first.left, first.right)))
        const right = first.left * first.right
        const wrong = first.choices.findIndex(value => value !== right)
        press(named(view, "gateChoice" + wrong))
        wait(50)
        compare(parentController.unlocked, false)
        compare(parentController.gateAsking, true)

        const second = parentController.gateQuestion
        const at = second.choices.indexOf(second.left * second.right)
        verify(at >= 0)
        press(named(view, "gateChoice" + at))
        compare(parentController.unlocked, true)
        tryVerify(() => control(view, ParentWording.tabDashboard) !== null, 5000)
    }

    // A window too low for the four answers scrolls to them: with none in reach the parent area would
    // stay shut for good.
    function test_everyAnswerCanBeReachedInALowWindow_data() {
        return [{tag: "phone on its side", w: 667, h: 375, scale: 1.0},
                {tag: "phone on its side, large text", w: 667, h: 375, scale: 2.0},
                {tag: "small phone, large text", w: 360, h: 640, scale: 2.0}]
    }
    function test_everyAnswerCanBeReachedInALowWindow(data) {
        LagoonTheme.textScale = data.scale
        parentController.useGateQuestion(true, 3)
        testCase.width = data.w
        testCase.height = data.h
        const view = area(data.w, data.h)
        parentController.unlockForAssistiveTechnology()
        tryVerify(() => named(view, "gateChoice3") !== null && named(view, "gateChoice3").visible, 5000)
        wait(150)
        const last = named(view, "gateChoice3")
        const scroller = named(view, "gateQuestion")
        scroller.contentY = Math.max(0, scroller.contentHeight - scroller.height)
        const foot = last.mapToItem(view, 0, last.height).y
        verify(foot <= data.h, "the last answer ends at " + foot + " of " + data.h)
        // And the question is still where it starts.
        scroller.contentY = 0
        const head = named(view, "gateQuestionText")
        verify(head.mapToItem(view, 0, 0).y >= 0)
    }

    function test_aPhoneOnItsSideShowsTheWholeGate() {
        // 393 high, less the bar: the button and the note under it are on the screen without scrolling.
        const view = area(852, 393)
        wait(100)
        const note = named(view, "gateHoldingNote")
        verify(note.mapToItem(view, 0, note.height).y <= 393, "the note ends at " + note.mapToItem(view, 0, note.height).y)
        const hold = named(view, "gateHoldTarget")
        verify(hold.width >= 160)
    }

    function test_aFingerThatSlidesOffStartsOver() {
        const view = area(834, 1112)
        const hold = named(view, "gateHoldTarget")
        mousePress(hold, hold.width / 2, hold.height / 2)
        compare(parentController.gateHolding, true)
        mouseMove(hold, hold.width + 40, hold.height / 2)
        compare(parentController.gateHolding, false)
        mouseRelease(hold, hold.width + 40, hold.height / 2)
        compare(parentController.unlocked, false)
    }

    function test_theKeyboardHoldsTheGate_data() {
        return [{tag: "space", key: Qt.Key_Space}, {tag: "enter", key: Qt.Key_Return}]
    }
    function test_theKeyboardHoldsTheGate(data) {
        const view = area(834, 1112)
        view.forceActiveFocus()
        tryVerify(() => view.current !== null && view.current.activeFocus)

        keyPress(data.key)
        compare(parentController.gateHolding, true)
        keyRelease(data.key)
        compare(parentController.gateHolding, false)
        compare(parentController.unlocked, false)

        keyPress(data.key)
        fixture.advance(2000)
        parentController.gateTick(parentController.now())
        compare(parentController.unlocked, true)
        keyRelease(data.key)
    }

    function test_withReducedMotionTheButtonSinksAtOnceAndTheRingStillFills() {
        LagoonTheme.reducedMotion = true
        const view = area(834, 1112)
        const hold = named(view, "gateHoldTarget")
        const ring = named(view, "gateRing")
        mousePress(hold, hold.width / 2, hold.height / 2)
        compare(ring.sunk, 1)
        fixture.advance(1000)
        parentController.gateTick(parentController.now())
        fuzzyCompare(ring.share, 0.5, 0.05)
        mouseRelease(hold, hold.width / 2, hold.height / 2)
        compare(ring.sunk, 0)
    }

    // --- the dashboard -------------------------------------------------------
    function test_theDashboardShowsTheWeekTheLevelAndTheFamiliesNotTheSounds() {
        fixture.useParentGoals(true)
        const view = area()
        openGate(view)

        const week = parentController.dashboard.week
        verify(week.played)
        verify(says(view, ParentWording.recordsHeading))
        verify(says(view, ParentWording.weekSentence(week.boardsCleared, week.stars, week.newWords)))
        verify(says(view, ParentWording.longestWord(week.longestWord)))
        verify(says(view, ParentWording.startTilesShown(week.startTilesShown, week.finds)))

        const goals = parentController.goalWeek
        compare(goals.jewels, 27)
        compare(goals.stars, 2)
        verify(says(view, LagoonParentWording.goalWeekSentence(goals.boardsCleared, goals.jewels, goals.stars,
                                                               goals.newWords, true)))
        verify(says(view, LagoonParentWording.goalHelpShown(goals.helped, goals.jewels)))

        verify(says(view, LagoonParentWording.level))
        verify(says(view, LagoonParentWording.levelName("starter")))
        verify(says(view, LagoonParentWording.levelSays("starter")))

        verify(says(view, LagoonParentWording.familiesHeading))
        compare(named(view, "family_animals").Accessible.name,
                LagoonParentWording.familyName("animals") + ": 6. ant, cat, dog")
        compare(named(view, "family_shapes").Accessible.name,
                LagoonParentWording.familyName("shapes") + ": " + ParentWording.notMetYet)
        // The goal word that is in no family has a cell of its own.
        compare(named(view, "family_none").Accessible.name, LagoonParentWording.familyName("") + ": 1. zig")

        // The sounds are a phonics board's and a goal board never changes them: with the families to show,
        // the dashboard has no card of sounds "not met yet" for ever, though the library still has them.
        verify(parentController.dashboard.sounds.length > 0)
        verify(!says(view, ParentWording.soundsHeading))
        verify(!named(view, "soundsCard").visible)
        verify(says(view, ParentWording.privacyLine))

        // The families replace the vault and the best.
        verify(!says(view, ParentWording.vaultHeading))
        verify(!says(view, ParentWording.bestHeading))
    }

    // Without goal progress (no children's lists) the dashboard is the older one, and its sounds are shown.
    function test_theSoundsAreShownWhenThereIsNoGoalProgress() {
        const view = area()
        openGate(view)
        compare(parentController.goalsAvailable, false)
        verify(says(view, ParentWording.soundsHeading))
        const ai = parentController.dashboard.sounds.find(sound => sound.letters === "ai")
        verify(says(view, ParentWording.soundSentence(ai.letters, ai.boardsMet, ai.boardsFound)))
        verify(named(view, "soundsCard").visible)
    }

    function test_aWeekOfGoalBoardsAloneIsThisWeek() {
        fixture.resetParentWithEmptyStore()
        fixture.useParentGoals(true)
        const view = area()
        openGate(view)
        const goals = parentController.goalWeek
        verify(says(view, LagoonParentWording.goalWeekSentence(goals.boardsCleared, goals.jewels, goals.stars,
                                                               goals.newWords, false)))
        verify(!textsShown(view).some(text => text === ParentWording.weekSentence(0, 0, 0)))
    }

    function test_theDashboardShowsTheFirstsAndTheIdeasOfTheWeek() {
        fixture.resetParentWithEmptyStore()
        fixture.useParentGoals(true)
        const view = area()
        openGate(view)

        const firsts = parentController.goalFirsts
        compare(firsts.map(first => first.family), ["animals", "colors", "food"])
        verify(says(view, LagoonParentWording.firstsHeading))
        verify(says(view, LagoonParentWording.firstInFamily("animals", "ant")))
        verify(says(view, "First word in Animals: ant."))
        compare(LagoonParentWording.firstOfLength(5, "train"), "First word with 5 letters: train.")

        // Six animals, the most of any family; and "ant" was found with the help shown.
        compare(parentController.goalIdeas.map(idea => idea.kind), ["family", "spell"])
        verify(says(view, LagoonParentWording.ideasHeading))
        verify(says(view, LagoonParentWording.familyIdea("animals")))
        verify(says(view, LagoonParentWording.ideaFrom("ant")))
        verify(says(view, LagoonParentWording.spellIdea("ant")))
    }

    // Every family the library names has an idea of its own.
    function test_everyFamilyHasAnIdea() {
        fixture.useParentGoals(false)
        const families = parentController.goalFamilies.map(entry => entry.family).filter(key => key !== "")
        compare(families.length, 10)
        const ideas = families.map(key => LagoonParentWording.familyIdea(key))
        verify(ideas.every(text => text.length > 0))
        compare(new Set(ideas).size, 10)
    }

    function test_anEmptyDashboardSaysNothingWasPlayed() {
        fixture.resetParentWithEmptyStore()
        fixture.useParentGoals(false)
        const view = area()
        openGate(view)

        compare(named(view, "weekCard").visible, false)
        compare(named(view, "firstsCard").visible, false)
        compare(named(view, "ideasCard").visible, false)
        verify(says(view, LagoonParentWording.familiesHeading))
        compare(named(view, "family_animals").Accessible.name,
                LagoonParentWording.familyName("animals") + ": " + ParentWording.notMetYet)
        // No cell for words in no family until there is one.
        compare(named(view, "family_none"), null)
        verify(parentController.dashboard.sounds.length > 0)
        verify(says(view, ParentWording.notMetYet))
        verify(!says(view, ParentWording.nothingYet))
    }

    function test_withoutGoalWordsThereIsNoLevelAndNoFamilies() {
        const view = area()
        openGate(view)
        compare(parentController.goalsAvailable, false)
        compare(named(view, "levelCard").visible, false)
        compare(named(view, "families").visible, false)
        openPage(view, ParentWording.tabSettings)
        compare(named(view, "setting_level").visible, false)
    }

    function test_changeGoesToTheLevelSetting() {
        fixture.useParentGoals(false)
        const view = area()
        openGate(view)
        press(named(view, "changeLevel"))
        compare(view.page, "settings")
        tryVerify(() => named(view, "setting_level") !== null, 5000)
    }

    // A child holding the device at the scanner or the real board presses Back until something
    // happens: what they reach is the gate.
    function test_theGateShutsOnTheWayToTheRealBoard() {
        const view = area()
        openGate(view)
        scanSpy.target = view
        scanSpy.clear()
        press(named(view, "setUpBoard"))
        compare(scanSpy.count, 1)
        compare(parentController.unlocked, false)

        // Back from the scanner makes the parent area afresh.
        view.destroy()
        const again = area()
        compare(parentController.unlocked, false)
        tryVerify(() => named(again, "gateHoldTarget") !== null, 5000)
        compare(named(again, "setUpBoard"), null)
    }

    function test_backToPlayShutsTheGate() {
        const view = area()
        openGate(view)
        closedSpy.target = view
        closedSpy.clear()
        press(named(view, "backToPlay"))
        compare(closedSpy.count, 1)
        compare(parentController.unlocked, false)
    }

    function test_backAndEscapeShutTheGate_data() {
        return [{tag: "back", escape: false}, {tag: "escape", escape: true}]
    }
    function test_backAndEscapeShutTheGate(data) {
        const view = openSettings()
        closedSpy.target = view
        closedSpy.clear()
        if (data.escape) {
            view.current.forceActiveFocus()
            keyClick(Qt.Key_Escape)
        } else {
            press(named(view, "parentBack"))
        }
        compare(closedSpy.count, 1)
        compare(parentController.unlocked, false)
        tryVerify(() => says(view, ParentWording.gateTitle), 5000)
        verify(!says(view, ParentWording.settingsHelp))
    }

    // --- the settings --------------------------------------------------------
    function test_theLevelIsChosen() {
        fixture.useParentGoals(false)
        const view = openSettings()
        compare(parentController.goalLevel, "starter")
        compare(chosenIn(view, "level"), [LagoonParentWording.levelName("starter")])
        choose(view, "level", LagoonParentWording.levelName("explorer"))
        compare(parentController.goalLevel, "explorer")
        compare(chosenIn(view, "level"), [LagoonParentWording.levelName("explorer")])
        choose(view, "level", LagoonParentWording.levelName("open"))
        compare(parentController.goalLevel, "open")
        choose(view, "level", LagoonParentWording.levelName("starter"))
        compare(parentController.goalLevel, "starter")
    }

    // Free play was removed on 2026-12-12: its settings are not shown, and what is saved for them is left as
    // it is (the store's file does not change).
    function test_freePlaysSettingsAreNotShownAndKeepTheirValues() {
        verify(parentController.setSetting("timer", "down"))
        verify(parentController.setSetting("timerLength", 10))
        verify(parentController.setSetting("board", "phonics"))
        const before = JSON.stringify(parentController.settings)
        for (const played of [false, true]) {
            fixture.useParentGoals(played)
            const view = openSettings()
            for (const key of ["board", "phase", "focusSounds", "timer", "timerLength"])
                compare(named(view, "setting_" + key), null, key)
            compare(named(view, "setting_boardSize").visible, true)
            verify(control(named(view, "setting_boardSize"), ParentWording.boardSizeLabel(6)) !== null)
        }
        for (const key of ["board", "timer", "timerLength"])
            compare(parentController.settings[key], JSON.parse(before)[key], key)
    }

    // Free play's own lines of the week have nothing to say of a week of goal boards.
    function test_theWeekOfGoalBoardsHasNoFreePlayLines() {
        fixture.resetParentWithEmptyStore()
        fixture.useParentGoals(true)
        const view = area()
        openGate(view)
        verify(named(view, "weekCard").visible)
        const lines = textsShown(named(view, "weekCard"))
        verify(!lines.some(text => text === ParentWording.startTilesShown(0, 0)))
        verify(!lines.some(text => text.startsWith(ParentWording.longestWord("").slice(0, 8))))
    }

    function test_eachSettingChangesTheController() {
        const view = openSettings(createTemporaryObject(voiceComponent, testCase))
        const s = () => parentController.settings

        choose(view, "help", ParentWording.valueHelpStart)
        compare(s().help, "start")
        compare(chosenIn(view, "help"), [ParentWording.valueHelpStart])
        choose(view, "help", ParentWording.valueOff)
        compare(s().help, "off")
        choose(view, "help", ParentWording.valueHelpTwo)
        compare(s().help, "two")

        // The demo store holds free play's phonics board, which allows 3 and 4 only: a bigger size
        // takes the standard board with it.
        compare(s().board, "phonics")
        choose(view, "boardSize", ParentWording.boardSizeLabel(6))
        compare(s().boardSize, 6)
        compare(s().board, "standard")
        choose(view, "boardSize", ParentWording.boardSizeLabel(4))
        compare(s().boardSize, 4)

        choose(view, "soundItOut", ParentWording.valueOff)
        compare(s().soundItOut, "off")
        choose(view, "soundItOut", ParentWording.valueWordOnly)
        compare(s().soundItOut, "word")
        choose(view, "celebrationSounds", ParentWording.valueQuiet)
        compare(s().celebrationSounds, "quiet")
        for (const key of ["sound", "vibration", "shake"]) {
            choose(view, key, ParentWording.valueOff)
            compare(s()[key], false, key)
            choose(view, key, ParentWording.valueOn)
            compare(s()[key], true, key)
        }

        choose(view, "motion", ParentWording.valueReduced)
        compare(parentController.motion, "reduced")
        compare(parentController.reducedMotion, true)
        choose(view, "colourScheme", ParentWording.valueDark)
        compare(parentController.colourScheme, "dark")
        choose(view, "colourScheme", ParentWording.valueLight)
        compare(parentController.colourScheme, "light")

        choose(view, "textSizePercent", ParentWording.textSizeLabel(125))
        compare(s().textSizePercent, 125)
        compare(LagoonTheme.textScale, 1.25)
    }

    function test_theLanguageIsChosen() {
        const view = openSettings()
        for (const language of ParentWording.languageChoices) {
            choose(view, "language", language.label)
            compare(parentController.language, language.code)
            compare(chosenIn(view, "language"), [language.label])
        }
        choose(view, "language", ParentWording.valueSystem)
        compare(parentController.language, "")
    }

    function test_musicIsOffUntilTheRowTurnsItOn() {
        const view = openSettings()
        compare(parentController.settings.music, false)
        compare(named(view, "setting_music").visible, true)
        compare(chosenIn(view, "music"), [ParentWording.valueOff])
        choose(view, "music", ParentWording.valueOn)
        compare(parentController.settings.music, true)
        compare(chosenIn(view, "music"), [ParentWording.valueOn])
        choose(view, "music", ParentWording.valueOff)
        compare(parentController.settings.music, false)
    }

    function test_vibrationIsOfferedOnlyWhereTheDeviceCan_data() {
        return [{tag: "a phone", canVibrate: true}, {tag: "an iPad or a desktop", canVibrate: false}]
    }

    function test_vibrationIsOfferedOnlyWhereTheDeviceCan(data) {
        const feedback = createTemporaryObject(voiceComponent, testCase, {canVibrate: data.canVibrate})
        const view = openSettings(feedback)
        compare(named(view, "setting_vibration").visible, data.canVibrate)
        compare(says(view, ParentWording.settingsVibration), data.canVibrate)
        // What was saved is kept either way.
        compare(parentController.settings.vibration, true)
    }

    // There are no letter sounds to play, so the saved "full" is the word only, and is not offered.
    function test_soundItOutOffersOnlyWhatItDoes() {
        verify(parentController.setSetting("soundItOut", "full"))
        const view = openSettings()
        compare(chosenIn(view, "soundItOut"), [ParentWording.valueWordOnly])
        const texts = textsShown(named(view, "setting_soundItOut"))
        verify(texts.includes(ParentWording.valueWordOnly))
        verify(texts.includes(ParentWording.valueOff))
        verify(!texts.includes(ParentWording.valueFull))
        // Looking at the page changes nothing.
        compare(parentController.settings.soundItOut, "full")
    }

    function test_theVoiceThatSaysTheWordsIsNamed() {
        const view = openSettings(createTemporaryObject(voiceComponent, testCase))
        const voice = named(view, "setting_voice_name")
        verify(voice !== null)
        compare(voice.text, "Daniel (Enhanced)")
        verify(says(view, LagoonParentWording.settingsVoice))
        // What to do about a voice that sounds wrong is said beside it.
        verify(says(view, LagoonParentWording.settingsVoiceHint))
    }

    function test_aDeviceWithNoVoiceSaysSoAndOffersNoAdvice() {
        const view = openSettings()
        compare(named(view, "setting_voice_name").text, LagoonParentWording.settingsVoiceNone)
        verify(!says(view, LagoonParentWording.settingsVoiceHint))
    }

    // Pip speaks the language of the menus, by a voice that may not be there.
    function test_thePageNamesPipsVoiceInAnotherLanguage() {
        const view = openSettings()
        compare(named(view, "setting_pip_voice").visible, false)
        LagoonTheme.language = "de"
        compare(named(view, "setting_pip_voice").visible, true)
        compare(named(view, "setting_pip_voice_name").text, LagoonParentWording.settingsVoiceNone)
        verify(says(view, LagoonParentWording.settingsPipVoiceHint))
        LagoonTheme.language = "en"
    }

    // --- the resets ----------------------------------------------------------
    function sheetOf(view) {
        return named(view, "resetSheet")
    }

    function test_theFirstResetAsksAndThenClearsTheBoards() {
        fixture.useParentGoals(true)
        const view = openSettings()
        verify(parentController.dashboard.week.boardsCleared >= 0)
        const finds = parentController.dashboard.week.finds
        verify(finds > 0)
        compare(parentController.goalWeek.boardsCleared, 1)

        // The first press only asks; Keep has the focus.
        press(named(view, "resetBoards"))
        tryVerify(() => sheetOf(view) !== null)
        wait(400)
        verify(says(view, LagoonParentWording.question(ParentWording.resetBoards)))
        verify(says(view, LagoonParentWording.resetBoardsSaysGoals))
        compare(named(view, "resetKeep").activeFocus, true)
        compare(parentController.dashboard.week.finds, finds)

        press(named(view, "resetKeep"))
        tryVerify(() => sheetOf(view) === null)
        compare(parentController.dashboard.week.finds, finds)
        verify(!says(view, ParentWording.resetDone))

        press(named(view, "resetBoards"))
        tryVerify(() => sheetOf(view) !== null)
        wait(400)
        press(named(view, "resetConfirm"))
        tryVerify(() => sheetOf(view) === null)
        verify(says(view, ParentWording.resetDone))
        compare(parentController.dashboard.week.boardsCleared, 0)
        compare(parentController.dashboard.week.stars, 0)
        compare(parentController.goalWeek.boardsCleared, 0)
        // The collection belongs to the other reset.
        verify(parentController.dashboard.vault.length > 0)
        compare(parentController.goalFamilies.find(f => f.family === "animals").count, 6)
    }

    function test_theSecondResetClearsTheStarsAndTheCollection() {
        fixture.useParentGoals(true)
        const view = openSettings()
        const cleared = parentController.goalWeek.boardsCleared
        press(named(view, "resetStars"))
        tryVerify(() => sheetOf(view) !== null)
        wait(400)
        // The collection of jewels goes too, and the sheet says so.
        verify(says(view, LagoonParentWording.resetStarsSaysGoals))
        verify(parentController.dashboard.vault.length > 0)
        press(named(view, "resetConfirm"))
        tryVerify(() => sheetOf(view) === null)
        compare(parentController.dashboard.vault.length, 0)
        compare(parentController.goalFamilies.find(f => f.family === "animals").count, 0)
        // The level stays, and so do the boards.
        compare(parentController.goalLevel, "starter")
        compare(cleared, 1)
    }

    function test_escapeLeavesTheSheetAndNotTheParentArea() {
        const view = openSettings()
        closedSpy.target = view
        closedSpy.clear()
        const finds = parentController.dashboard.week.finds
        press(named(view, "resetBoards"))
        tryVerify(() => sheetOf(view) !== null)
        wait(100)
        keyClick(Qt.Key_Escape)
        tryVerify(() => sheetOf(view) === null)
        compare(closedSpy.count, 0)
        compare(parentController.unlocked, true)
        compare(parentController.dashboard.week.finds, finds)
    }

    // The system back comes in as the area's back().
    function test_backLeavesTheSheetAndNotTheParentArea() {
        const view = openSettings()
        closedSpy.target = view
        closedSpy.clear()
        const finds = parentController.dashboard.week.finds
        press(named(view, "resetBoards"))
        tryVerify(() => sheetOf(view) !== null)
        view.back()
        tryVerify(() => sheetOf(view) === null)
        compare(closedSpy.count, 0)
        compare(parentController.unlocked, true)
        compare(parentController.dashboard.week.finds, finds)
        view.back()
        compare(closedSpy.count, 1)
        compare(parentController.unlocked, false)
    }

    function test_theSheetCoversWhatIsUnderIt() {
        const view = openSettings()
        const help = parentController.settings.help
        const off = control(named(view, "setting_help"), ParentWording.valueOff)
        const at = off.mapToItem(view, off.width / 2, off.height / 2)
        press(named(view, "resetBoards"))
        tryVerify(() => sheetOf(view) !== null)
        wait(400)
        mouseClick(view, at.x, at.y)
        compare(parentController.settings.help, help)
    }

    function test_withReducedMotionTheSheetIsThereWithinAFifthOfASecond() {
        LagoonTheme.reducedMotion = true
        const view = openSettings()
        press(named(view, "resetBoards"))
        tryVerify(() => sheetOf(view) !== null)
        tryCompare(sheetOf(view), "opacity", 1, 200)
        compare(sheetOf(view).scale, 1)
        compare(sheetOf(view).anchors.verticalCenterOffset, 0)
    }

    // --- about and licences --------------------------------------------------
    function test_aboutSaysTheVersionTheSourceAndWhatIsKept() {
        const view = area()
        openGate(view)
        openPage(view, ParentWording.tabAbout)
        verify(says(view, ParentWording.version(parentController.version)))
        verify(says(view, ParentWording.licenceNotice))
        verify(says(view, ParentWording.privacyKept))
        verify(says(view, ParentWording.privacyNever))
        compare(named(view, "sourceAddress").text, "github.com/iainchesworthlabs/snapandspell")
        compare(named(view, "versionDetails").text, parentController.versionDetails)
    }

    // Where goal words are played, what is kept includes the jewels.
    function test_aboutSaysThatJewelsAreKept() {
        fixture.useParentGoals(true)
        const view = area()
        openGate(view)
        openPage(view, ParentWording.tabAbout)
        verify(says(view, LagoonParentWording.privacyKeptGoals))
        verify(!says(view, ParentWording.privacyKept))
    }

    // The App Store asks for the privacy policy inside the app. Written out, not a link that leaves it.
    function test_aboutGivesThePrivacyPolicyAndSupportAddresses_data() {
        return [{tag: "tablet", w: 834, h: 1112}, {tag: "phone", w: 320, h: 693}]
    }
    function test_aboutGivesThePrivacyPolicyAndSupportAddresses(data) {
        const view = area(data.w, data.h)
        openGate(view)
        openPage(view, ParentWording.tabAbout)
        const privacy = named(view, "privacyAddress")
        const support = named(view, "supportAddress")
        compare(privacy.text, "iainchesworthlabs.com/snap-and-spell/privacy/")
        compare(support.text, "iainchesworthlabs.com/snap-and-spell/support/")
        for (const address of [privacy, support]) {
            compare(address.textFormat, Text.PlainText)
            verify(address.visible)
            const left = address.mapToItem(view, 0, 0).x
            verify(left >= 0 && left + address.width <= view.width)
            verify(!allItems(address).some(item => item.pressed !== undefined))
        }
    }

    function test_theLicencesScrollInTheirOwnBox() {
        const view = area(1112, 834)
        openGate(view)
        openPage(view, ParentWording.tabLicences)
        compare(named(view, "licenceNotices").text, parentController.licenceNotices)
        const box = named(view, "licencesView")
        verify(box.height > 400)
        verify(box.contentHeight >= box.height || parentController.licenceNotices.length < 2000)
    }

    // --- shapes, sizes and directions ----------------------------------------
    function test_theWindowShapes_data() {
        const row = (tag, w, h, scale, rtl) => ({tag: tag, w: w, h: h, scale: scale, rtl: rtl})
        return [row("tablet", 834, 1112, 100, false),
                row("tablet-150", 834, 1112, 150, false),
                row("tablet-side-rtl", 1112, 834, 100, true),
                row("tablet-side-150-rtl", 1112, 834, 150, true),
                row("phone", 393, 852, 100, false),
                row("phone-150", 393, 852, 150, false),
                row("phone-rtl", 393, 852, 100, true),
                row("small-phone-150-rtl", 360, 640, 150, true),
                row("phone-side-150", 852, 393, 150, false),
                row("desktop", 1160, 740, 100, false)]
    }

    // Every control is at least 48 high and wide, and nothing a person reads or presses runs off the
    // sides, on every page, at every shape.
    function test_theWindowShapes(data) {
        fixture.useParentGoals(true)
        verify(parentController.setSetting("textSizePercent", data.scale))
        LagoonTheme.rightToLeft = data.rtl
        testCase.width = data.w
        testCase.height = data.h
        const view = area(data.w, data.h)
        view.rightToLeft = data.rtl

        const check = where => {
            wait(60)
            for (const item of shownItems(view)) {
                const button = typeof item.clicked === "function" && typeof item.down === "boolean"
                if (button || item.objectName === "gateHoldTarget") {
                    verify(item.height >= 48 && item.width >= 48,
                           where + ": a target of " + item.width + " x " + item.height + " " + (item.label ?? item.text))
                }
                if (button || (typeof item.text === "string" && item.text !== "" && item.opacity > 0)) {
                    const left = item.mapToItem(view, 0, 0).x
                    const right = item.mapToItem(view, item.width, 0).x
                    verify(Math.min(left, right) >= -1 && Math.max(left, right) <= data.w + 1,
                           where + ": off the side at " + left + " to " + right + " " + (item.label ?? item.text))
                }
            }
        }

        check("gate")
        openGate(view)
        check("dashboard")
        compare(view.backButtonX > data.w / 2, data.rtl)
        compare(view.mirrored, data.rtl)
        const back = named(view, "parentBack")
        compare(back.mapToItem(view, back.width / 2, 0).x > data.w / 2, data.rtl)
        for (const tab of [ParentWording.tabSettings, ParentWording.tabAbout, ParentWording.tabLicences]) {
            openPage(view, tab)
            check(tab)
        }
        openPage(view, ParentWording.tabSettings)
        view.current.ask("stars")
        tryVerify(() => sheetOf(view) !== null)
        wait(400)
        check("reset")
        testCase.width = 700
        testCase.height = 2800
    }
}
