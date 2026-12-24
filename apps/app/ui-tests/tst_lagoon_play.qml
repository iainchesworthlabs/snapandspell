// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Lagoon

// Solo Play in Lagoon: a goal-word board driven through the screens, from the box to cleared, over
// the real GoalModel and the shipped children's lists (the `goals` fixture). The cases assert end
// states, not frames (docs/design/lagoon/motion.md, "For the implementation"): most run with reduced
// motion, and the ones that are about motion wait for where it ends.
TestCase {
    id: testCase
    name: "LagoonPlay"
    when: windowShown
    visible: true
    width: 834
    height: 1112

    Component { id: screenComponent; LagoonSoloScreen { } }
    Component { id: historyComponent; LagoonHistorySheet { } }
    SignalSpy { id: cues; target: LagoonTheme; signalName: "cued" }
    SignalSpy { id: homes; signalName: "homeRequested" }
    // What the game itself asks to be heard.
    SignalSpy { id: gameCues; signalName: "cue" }

    function init() {
        fixture.reset()
        LagoonTheme.reducedMotion = true
        LagoonTheme.textScale = 1.0
        LagoonTheme.colourScheme = "light"
        LagoonTheme.rightToLeft = false
        LagoonTheme.language = "en"
        cues.clear()
        testCase.width = 834
        testCase.height = 1112
    }

    function cleanupTestCase() {
        LagoonTheme.reducedMotion = false
        LagoonTheme.colourScheme = "system"
    }

    function allItems(root, found) {
        found = found || []
        found.push(root)
        const kids = root.children
        for (let i = 0; i < kids.length; ++i)
            allItems(kids[i], found)
        return found
    }
    // The visible item of that name: each page has its own bar.
    function item(root, name) {
        for (const each of allItems(root))
            if (each.objectName === name && each.visible)
                return each
        return null
    }
    function page(screen, name) {
        for (const each of allItems(screen))
            if (each.objectName === name)
                return each
        return null
    }
    function cued(kind) {
        for (let i = 0; i < cues.count; ++i)
            if (cues.signalArguments[i][0] === kind)
                return true
        return false
    }

    function make(seed, level, size, w, h) {
        testCase.width = w || 834
        testCase.height = h || 1112
        const game = goals.make(seed || 7, level || "starter", size || 3)
        const screen = createTemporaryObject(screenComponent, testCase,
                                             { goal: game, width: testCase.width, height: testCase.height })
        verify(screen !== null)
        waitForRendering(screen)
        return { game: game, screen: screen }
    }
    function press(screen, name) {
        const control = item(screen, name)
        verify(control !== null, name + " is on the screen")
        tryVerify(() => control.enabled, 2000, name + " can be pressed")
        mouseClick(control)
    }
    // From the box to the playing screen, by the Shake button.
    function shake(round) {
        press(round.screen, "shakeButton")
        tryCompare(round.game, "state", "playing", 15000)
        const playView = page(round.screen, "playView")
        tryVerify(() => item(playView, "playBoard") !== null && item(playView, "playBoard").width > 100)
    }
    function boardOf(round) {
        return item(page(round.screen, "playView"), "playBoard")
    }
    function tap(round, index) {
        const die = boardOf(round).tileAt(index)
        mouseClick(die, die.width / 2, die.height / 2)
    }
    // A word, a tap a letter, then Done.
    function hand(round, path) {
        for (const index of path)
            tap(round, index)
        compare(round.game.path.length, path.length)
        press(round.screen, "doneButton")
    }
    function bubbleText(round) {
        return item(page(round.screen, "playView"), "playBubble").text
    }
    function panel(round) {
        return item(page(round.screen, "playView"), "playGoals")
    }

    function test_a_board_from_the_box_to_cleared() {
        const round = make()
        compare(round.game.state, "box")
        shake(round)
        verify(cued("tile-landed"), "the dice land")

        const answers = goals.answers(round.game)
        compare(answers.length, round.game.targetCount)
        verify(answers.length >= 1)
        compare(bubbleText(round), answers.length === 1 ? "Can you find my word?"
                                                        : "Can you find my " + answers.length + " words?")
        compare(panel(round).shownCount, 0)

        for (let i = 0; i < answers.length; ++i) {
            hand(round, answers[i].path)
            compare(round.game.foundCount, i + 1)
            tryCompare(panel(round), "shownCount", i + 1)
            compare(panel(round).slotAt(i).word, answers[i].word)
            compare(panel(round).slotAt(i).family, answers[i].family)
        }
        // The last jewel, the celebration, and the summary.
        tryCompare(round.game, "state", "resting", 5000)
        verify(cued("cleared"), "the cleared cue is the screen's")
        const summary = page(round.screen, "summaryView")
        tryVerify(() => item(summary, "summaryBubble") !== null)
        compare(summary.cleared, true)
        compare(summary.words.length, answers.length)
        compare(item(summary, "summaryBubble").text,
                answers.length === 1 ? "You found my word!" : "You found all " + answers.length + " words!")

        press(round.screen, "playAgainButton")
        tryCompare(round.game, "state", "playing", 15000)
        tryVerify(() => panel(round) !== null)
        compare(panel(round).shownCount, 0)
    }

    function test_the_same_board_with_motion_on() {
        LagoonTheme.reducedMotion = false
        const round = make()
        shake(round)
        const answers = goals.answers(round.game)
        for (let i = 0; i < answers.length; ++i) {
            hand(round, answers[i].path)
            // The word is counted at once; the slot fills when the jewel lands.
            compare(round.game.foundCount, i + 1)
            tryCompare(panel(round), "shownCount", i + 1, 3000)
        }
        tryCompare(round.game, "state", "resting", 6000)
    }

    function test_a_word_can_be_traced_with_a_finger() {
        const round = make()
        shake(round)
        const path = goals.answers(round.game)[0].path
        const board = boardOf(round)
        function centre(index) {
            const die = board.tileAt(index)
            return die.mapToItem(board, die.width / 2, die.height / 2)
        }
        const start = centre(path[0])
        mousePress(board, start.x, start.y)
        for (let i = 1; i < path.length; ++i) {
            const next = centre(path[i])
            mouseMove(board, next.x, next.y)
        }
        compare(round.game.path.length, path.length)
        compare(board.tileAt(path[0]).status, "selected")
        compare(board.tileAt(path[0]).order, 1)
        // The bubble spells the word as it grows.
        compare(bubbleText(round).replace(/ /g, ""), goals.answers(round.game)[0].word)
        const end = centre(path[path.length - 1])
        mouseRelease(board, end.x, end.y)
        compare(round.game.foundCount, 1)
        compare(board.tileAt(path[0]).status, "found")
    }

    function test_a_board_cleared_from_the_keyboard_keeps_quiet() {
        const round = make()
        shake(round)
        const answers = goals.answers(round.game)
        // The board holds the focus as it stops taking input; Qt warns if its tab stop moves,
        // and a warning fails the suite.
        boardOf(round).forceActiveFocus()
        for (const answer of answers) {
            for (const index of answer.path)
                round.game.tapTile(index)
            keyClick(Qt.Key_Return)
        }
        tryCompare(round.game, "state", "resting", 5000)
    }

    function test_the_keyboard_makes_a_word() {
        const round = make()
        shake(round)
        const answer = goals.answers(round.game)[0]
        const board = boardOf(round)
        board.forceActiveFocus()
        const columns = round.game.columns
        for (const index of answer.path) {
            while (board.focusIndex % columns < index % columns)
                keyClick(Qt.Key_Right)
            while (board.focusIndex % columns > index % columns)
                keyClick(Qt.Key_Left)
            while (board.focusIndex < index)
                keyClick(Qt.Key_Down)
            while (board.focusIndex > index)
                keyClick(Qt.Key_Up)
            keyClick(Qt.Key_Space)
        }
        keyClick(Qt.Key_Return)
        compare(round.game.foundCount, 1)
    }

    function test_a_held_key_is_one_press() {
        const round = make()
        shake(round)
        const board = boardOf(round)
        board.forceActiveFocus()
        keyClick(Qt.Key_Space)
        compare(round.game.path.length, 1)
        // QtTest cannot make a repeated key, so the fixture does.
        fixture.repeatKey(board, Qt.Key_Space)
        compare(round.game.path.length, 1)
        fixture.repeatKey(board, Qt.Key_Return)
        compare(round.game.path.length, 1)
    }

    function test_not_a_word_marks_the_tiles_and_scolds_nobody() {
        const round = make()
        shake(round)
        cues.clear()
        // Two letters are never a word.
        hand(round, [0, 1])
        compare(boardOf(round).tileAt(0).status, "wrong")
        compare(bubbleText(round), "Hmm, not that one.")
        compare(round.game.foundCount, 0)
        verify(!cued("tick"))
        tryCompare(boardOf(round).tileAt(0), "status", "idle", 2000)
    }

    // One tile tapped twice is a change of mind, not a wrong word; nor is a held key a second press.
    function test_a_second_tap_on_one_tile_puts_it_back_quietly() {
        const round = make()
        shake(round)
        const before = bubbleText(round)
        tap(round, 0)
        compare(round.game.path.length, 1)
        tap(round, 0)
        compare(round.game.path.length, 0)
        compare(bubbleText(round), before)
    }

    function test_a_word_found_again_wiggles_its_slot() {
        const round = make()
        shake(round)
        const answer = goals.answers(round.game)[0]
        hand(round, answer.path)
        tryCompare(panel(round), "shownCount", 1)
        cues.clear()
        hand(round, answer.path)
        verify(panel(round).slotAt(0).wiggling, "the slot answers")
        verify(cued("already"))
        verify(cued("trace"))
        compare(bubbleText(round), "You found that one already!")
        compare(round.game.foundCount, 1)
    }

    function test_another_real_word_earns_a_star() {
        // Not every board has one: the first seed that does.
        let round = null
        let bonus = []
        for (let seed = 1; seed < 40 && bonus.length === 0; ++seed) {
            if (round !== null)
                round.screen.destroy()
            round = make(seed, "starter", 4)
            shake(round)
            bonus = goals.bonusAnswers(round.game)
        }
        verify(bonus.length > 0)
        gameCues.target = round.game
        gameCues.clear()
        hand(round, bonus[0].path)
        compare(round.game.stars, 1)
        compare(panel(round).shownBonus.length, 1)
        compare(panel(round).shownCount, 0)
        verify(bubbleText(round).indexOf("A bonus word!") > 0)
        // One sound for it, the bonus one, and from one place.
        const heard = []
        for (let i = 0; i < gameCues.count; ++i)
            heard.push(gameCues.signalArguments[i][0])
        verify(heard.indexOf("bonus") >= 0, heard)
        verify(heard.indexOf("word") < 0, heard)
        verify(!cued("bonus"))
    }

    // Help that comes by itself with the third bonus word lets that word be said, and then says the clue.
    function test_the_clue_waits_until_the_bonus_word_has_been_said() {
        let round = null
        let bonus = []
        for (let seed = 1; seed < 40 && bonus.length < 3; ++seed) {
            if (round !== null)
                round.screen.destroy()
            round = make(seed, "starter", 4)
            shake(round)
            bonus = goals.bonusAnswers(round.game)
        }
        verify(bonus.length >= 3)
        cues.clear()
        for (let i = 0; i < 3; ++i)
            hand(round, bonus[i].path)
        compare(round.game.hintLevel, 1)
        verify(bubbleText(round).indexOf("A bonus word!") > 0, bubbleText(round))
        verify(!cued("speak"))
        tryVerify(() => cued("speak"), 5000)
        verify(cued("hint"))
        verify(bubbleText(round).indexOf("A bonus word!") < 0, bubbleText(round))
    }

    // The word Pip fills in is not the child's: the summary lists and counts the child's own.
    function test_the_summary_leaves_out_the_word_pip_found() {
        let round = null
        let bonus = []
        let answers = []
        for (let seed = 1; seed < 80 && (bonus.length < 6 || answers.length < 2); ++seed) {
            if (round !== null)
                round.screen.destroy()
            round = make(seed, "starter", 4)
            shake(round)
            bonus = goals.bonusAnswers(round.game)
            answers = goals.answers(round.game)
        }
        verify(bonus.length >= 6 && answers.length >= 2)
        for (let i = 1; i < answers.length; ++i)
            hand(round, answers[i].path)
        for (let i = 0; i < 6; ++i)
            hand(round, bonus[i].path)
        tryCompare(round.game, "state", "resting", 15000)
        const summary = page(round.screen, "summaryView")
        tryVerify(() => item(summary, "summaryBubble") !== null)
        compare(summary.cleared, true)
        compare(summary.words.length, answers.length - 1)
        verify(summary.words.every(entry => entry.word !== answers[0].word))
        compare(item(summary, "summaryBubble").text,
                answers.length === 2 ? "You found 1 word!" : "You found " + (answers.length - 1) + " words!")
        // The same in the earlier boards: one find for each word that the child found.
        compare(round.game.earlierBoards[0].words, answers.length - 1 + 6)
    }

    function test_help_is_the_family_and_the_length_and_never_the_word() {
        const round = make()
        shake(round)
        const answers = goals.answers(round.game)
        press(round.screen, "helpButton")
        compare(round.game.hintLevel, 1)
        const hinted = answers[round.game.hintSlot]
        const clue = bubbleText(round)
        compare(clue, LagoonPlayWording.clue(hinted.family, hinted.word.length))
        verify(clue.indexOf(String(hinted.word.length)) >= 0)
        verify(clue.toLowerCase().split(/[^a-z]+/).indexOf(hinted.word) < 0, clue)
        const board = boardOf(round)
        compare(board.tileAt(hinted.path[0]).status, "startHint")
        verify(cued("hint"))
        verify(cued("speak"))
        press(round.screen, "helpButton")
        compare(board.tileAt(hinted.path[1]).status, "secondHint")
    }

    function test_a_press_on_an_empty_slot_asks_for_its_clue() {
        const round = make()
        shake(round)
        const answers = goals.answers(round.game)
        const last = answers.length - 1
        mouseClick(panel(round).slotAt(last))
        compare(round.game.hintSlot, last)
        compare(bubbleText(round), LagoonPlayWording.clue(answers[last].family, answers[last].word.length))
    }

    function test_a_word_in_no_family_gets_a_plain_jewel() {
        const jewel = createTemporaryQmlObject(
            'import SnapAndSpell; LagoonPlayJewel { family: "" }', testCase)
        compare(jewel.plain, true)
        compare(LagoonPlayWording.clue("", 3), "A word with 3 letters.")
    }

    function test_finishing_early_keeps_the_words_and_says_nothing_of_the_rest() {
        const round = make()
        shake(round)
        hand(round, goals.answers(round.game)[0].path)
        press(round.screen, "finishButton")
        compare(round.game.state, "resting")
        const summary = page(round.screen, "summaryView")
        tryVerify(() => item(summary, "summaryBubble") !== null)
        compare(summary.cleared, false)
        compare(summary.words.length, 1)
        compare(item(summary, "summaryBubble").text, "You found 1 word!")
        homes.target = round.screen
        homes.clear()
        press(round.screen, "homeButton")
        compare(homes.count, 1)
        compare(round.game.state, "box")
    }

    // Back is one page back: the board goes to the box, where the size is chosen; what was found
    // stays in the collection and the board is listed with the earlier ones.
    function test_back_from_a_board_in_play_goes_to_the_box() {
        const round = make()
        shake(round)
        hand(round, goals.answers(round.game)[0].path)
        homes.target = round.screen
        homes.clear()
        press(page(round.screen, "playPage"), "backButton")
        compare(homes.count, 0)
        compare(round.game.state, "box")
        compare(round.game.earlierBoards.length, 1)
        tryVerify(() => item(round.screen, "size4") !== null)
        press(round.screen, "size4")
        compare(round.game.boardSize, 4)
    }

    function test_back_from_the_box_goes_home() {
        const round = make()
        homes.target = round.screen
        homes.clear()
        press(page(round.screen, "boxPage"), "backButton")
        compare(homes.count, 1)
        compare(round.game.state, "box")
    }

    function test_the_summary_can_change_the_board_size() {
        const round = make()
        shake(round)
        hand(round, goals.answers(round.game)[0].path)
        press(round.screen, "finishButton")
        tryCompare(round.game, "state", "resting", 5000)
        const summary = page(round.screen, "summaryView")
        tryVerify(() => item(summary, "changeSizeButton") !== null)
        homes.target = round.screen
        homes.clear()
        press(summary, "changeSizeButton")
        compare(homes.count, 0)
        compare(round.game.state, "box")
        tryVerify(() => item(round.screen, "size4") !== null)
        press(round.screen, "size4")
        compare(round.game.boardSize, 4)
    }

    function test_the_size_is_chosen_in_the_box() {
        const round = make()
        press(round.screen, "size4")
        compare(round.game.boardSize, 4)
        shake(round)
        compare(round.game.columns, 4)
    }

    function test_the_level_is_chosen_in_the_box() {
        const round = make()
        compare(round.game.level, "starter")
        press(round.screen, "level_explorer")
        compare(round.game.level, "explorer")
        // The words each level asks for follow the board picked.
        compare(LagoonPlayWording.levelWords("explorer", 3), "Words of 4 or 5 letters")
        compare(LagoonPlayWording.levelWords("explorer", 5), "Words of 4 to 6 letters")
        shake(round)
        compare(round.game.boardLevel, "explorer")
        for (const answer of goals.answers(round.game))
            verify(answer.word.length >= 4 && answer.word.length <= 5, answer.word)
    }

    function test_the_level_is_chosen_again_for_the_next_board() {
        const round = make(7, "explorer", 3)
        press(round.screen, "level_open")
        compare(round.game.level, "open")
        shake(round)
        compare(round.game.boardLevel, "open")
        compare(round.game.targetCount, 0)
    }

    function test_leaving_during_the_shake_ends_it() {
        LagoonTheme.reducedMotion = false
        const round = make()
        press(round.screen, "shakeButton")
        tryCompare(round.game, "state", "shaking", 15000)
        round.screen.visible = false
        compare(round.game.state, "playing")
    }

    function test_an_open_board_lists_what_is_found() {
        const round = make(7, "open", 4)
        shake(round)
        compare(round.game.targetCount, 0)
        compare(bubbleText(round), "How many can you find?")
        const words = goals.bonusAnswers(round.game)
        verify(words.length >= 2)
        hand(round, words[0].path)
        hand(round, words[1].path)
        compare(panel(round).shownBonus.length, 2)
        compare(panel(round).openShown[0], words[1].word)
    }

    function test_the_earlier_boards_show_and_close() {
        const round = make()
        shake(round)
        hand(round, goals.answers(round.game)[0].path)
        press(round.screen, "finishButton")
        const sheet = createTemporaryObject(historyComponent, testCase,
            { goal: round.game, width: testCase.width, height: testCase.height })
        compare(sheet.boards.length, 1)
        compare(sheet.boards[0].words, 1)
        sheet.open = true
        waitForRendering(sheet)
        keyClick(Qt.Key_Escape)
        compare(sheet.open, false)
    }

    // The screens at each shape: nothing a child presses leaves the window, the board stays
    // clear of the words and the buttons, and no tile is smaller than a finger.
    function test_everything_fits_data() {
        const rows = []
        const shapes = [{ key: "tablet-portrait", w: 834, h: 1112 }, { key: "tablet-landscape", w: 1112, h: 834 },
                        { key: "phone", w: 393, h: 852 }, { key: "desktop", w: 1160, h: 740 },
                        { key: "desktop-min", w: 900, h: 620 },
                        { key: "phone-side-small", w: 667, h: 375 }, { key: "phone-side", w: 844, h: 390 },
                        { key: "phone-side-large", w: 932, h: 430 }]
        for (const shape of shapes)
            for (const scale of [1.0, 1.5])
                for (const rtl of [false, true])
                    rows.push({ tag: shape.key + (scale > 1 ? "-150" : "") + (rtl ? "-rtl" : ""),
                                w: shape.w, h: shape.h, scale: scale, rtl: rtl })
        return rows
    }
    function test_everything_fits(data) {
        LagoonTheme.textScale = data.scale
        LagoonTheme.rightToLeft = data.rtl
        const round = make(7, "starter", 4, data.w, data.h)
        function inside(each, what) {
            const at = each.mapToItem(round.screen, 0, 0)
            verify(at.x >= -1 && at.x + each.width <= data.w + 1, what + " across: " + at.x + " + " + each.width)
            verify(at.y >= -1 && at.y + each.height <= data.h + 1, what + " down: " + at.y + " + " + each.height)
            return at
        }
        inside(item(round.screen, "shakeButton"), "Shake")
        inside(item(round.screen, "size3"), "the 3 x 3 card")
        inside(item(round.screen, "size6"), "the 6 x 6 card")
        shake(round)
        wait(50)
        const view = page(round.screen, "playView")
        const board = boardOf(round)
        const boardAt = inside(board, "the board")
        for (const name of ["helpButton", "clearButton", "doneButton"]) {
            const button = item(view, name)
            const at = inside(button, name)
            verify(at.y >= boardAt.y + board.height - 1 || at.x >= boardAt.x + board.width - 1
                   || at.x + button.width <= boardAt.x + 1, name + " is clear of the board")
        }
        const words = panel(round)
        const wordsAt = inside(words, "the words")
        // And of the buttons under them.
        const helpAt = item(view, "helpButton").mapToItem(round.screen, 0, 0)
        verify(helpAt.y >= wordsAt.y + words.height - 1, "the words are clear of the buttons: they end at "
               + (wordsAt.y + words.height) + ", the buttons begin at " + helpAt.y)
        verify(wordsAt.y + words.height <= boardAt.y + 1 || wordsAt.x >= boardAt.x + board.width - 1
               || wordsAt.x + words.width <= boardAt.x + 1, "the words are clear of the board")
        verify(board.tileSide >= 44, "a tile is " + board.tileSide)
        // The board never mirrors: its first tile is at its left.
        verify(board.tileAt(0).x < board.tileAt(1).x)
        // Beside the words, the board is on the leading side.
        if (data.w > data.h)
            compare(boardAt.x + board.width / 2 < wordsAt.x + words.width / 2, !data.rtl)

        press(round.screen, "finishButton")
        const summary = page(round.screen, "summaryView")
        tryVerify(() => item(summary, "playAgainButton") !== null)
        wait(50)
        inside(item(summary, "playAgainButton"), "Play again")
        inside(item(summary, "changeSizeButton"), "Change board size")
        inside(item(summary, "homeButton"), "Home")
    }
}
