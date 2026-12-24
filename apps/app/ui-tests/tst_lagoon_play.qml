// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Lagoon

// Solo Play in Lagoon: a goal-word board driven through the screens, from the box to cleared, over
// the real GoalModel and the shipped children's lists (the `goals` fixture). The cases assert end
// states, not frames (docs/design/lagoon/motion.md, "For the implementation"): most run with reduced
// motion, and the ones that are about motion wait for where it ends. The helpers are in
// LagoonPlayCase.qml.
LagoonPlayCase {
    id: testCase
    name: "LagoonPlay"

    Component { id: historyComponent; LagoonHistorySheet { } }
    SignalSpy { id: homes; signalName: "homeRequested" }
    // What the game itself asks to be heard.
    SignalSpy { id: gameCues; signalName: "cue" }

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

    function test_a_board_left_when_the_app_closed_is_there_again() {
        const before = make(goals.seedWith("starter", 3, 2, 1))
        shake(before)
        const answers = goals.answers(before.game)
        const bonus = goals.bonusAnswers(before.game)[0]
        hand(before, answers[0].path)
        hand(before, bonus.path)

        const game = goals.reopened(before.game)
        verify(game.resume())
        before.screen.destroy()
        const round = show(game)
        compare(item(round.screen, "shakeButton"), null)
        compare(panel(round).shownCount, 1)
        compare(panel(round).slotAt(0).word, answers[0].word)
        compare(panel(round).shownBonus, [bonus.word])
        compare(bubbleText(round), "Can you find my " + answers.length + " words?")

        for (let i = 1; i < answers.length; ++i)
            hand(round, answers[i].path)
        tryCompare(round.game, "state", "resting", 5000)
        const summary = page(round.screen, "summaryView")
        tryVerify(() => summary.words.length === answers.length)
    }

    // Pip says so, and says it aloud once; the summary does not say that the words are safe.
    function test_a_board_that_is_not_saved_says_so() {
        const line = "I cannot save your words. Tell a grown-up!"
        function said() {
            let count = 0
            for (let i = 0; i < cues.count; ++i)
                if (cues.signalArguments[i][0] === "line" && cues.signalArguments[i][1] === line)
                    ++count
            return count
        }
        const round = show(goals.makeUnsaved(7))
        shake(round)
        tryVerify(() => bubbleText(round) === line)
        tryVerify(() => said() === 1)
        const answers = goals.answers(round.game)
        hand(round, answers[0].path)
        verify(bubbleText(round) !== line, "a find is told first")
        tryVerify(() => bubbleText(round) === line)
        wait(500)
        compare(said(), 1)

        press(round.screen, "finishButton")
        tryCompare(round.game, "state", "resting")
        const summary = page(round.screen, "summaryView")
        tryVerify(() => item(summary, "summarySafe") !== null)
        compare(item(summary, "summarySafe").text, line)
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
        // Not every board has one: the first seed that does, found without a screen (a seed's board is the
        // same however it is made).
        const seed = seedWhere(0, 1)
        const round = make(seed, "starter", 4)
        shake(round)
        const bonus = goals.bonusAnswers(round.game)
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
        const clue = page(round.screen, "playView").clue
        verify(clue !== "")
        verify(said().indexOf(clue) < 0)
        tryVerify(() => said().indexOf(clue) >= 0, 5000)
        // The bonus word's own sentence was said before it.
        verify(said().indexOf("A bonus word!") >= 0 && said().indexOf("A bonus word!") < said().indexOf(clue))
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
        tryVerify(() => said().indexOf(clue) >= 0, 2000, "the clue is said")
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

    // --- never stuck (docs/design/game.md, "Never stuck") ----------------------
    // The first seed whose 4x4 starter board has that many goal words and bonus words, found over the library
    // alone: a seed's board is the same however it is made.
    function seedWhere(goalWords, bonusWords) {
        const seed = goals.seedWith("starter", 4, goalWords, bonusWords)
        verify(seed > 0, "no 4x4 starter board in the first 400 seeds has " + goalWords + " goal words and "
               + bonusWords + " bonus words")
        return seed
    }
    function motionOf(round) {
        return item(round.screen, "motionLayer")
    }
    // The flights that end in the slot's jewel.
    function flightsTo(round, slot) {
        const target = panel(round).slotAt(slot).jewelItem
        return motionOf(round).flyers.filter(flyer => flyer.toItem === target)
    }

    // With one goal word left, six bonus words make Pip fill its slot: he flies the jewel in, says so, and
    // the board is cleared with no jewel for it in the child's count.
    function test_pip_flies_into_the_last_slot_after_six_bonus_words() {
        LagoonTheme.reducedMotion = false
        const seed = seedWhere(2, 6)
        const round = make(seed, "starter", 4)
        shake(round)
        const answers = goals.answers(round.game)
        const bonus = goals.bonusAnswers(round.game)
        // Every goal word but the first.
        for (let i = 1; i < answers.length; ++i)
            hand(round, answers[i].path)
        tryCompare(panel(round), "shownCount", answers.length - 1, 5000)
        compare(round.game.state, "playing")
        for (let i = 0; i < 5; ++i) {
            hand(round, bonus[i].path)
            compare(round.game.state, "playing")
        }
        compare(flightsTo(round, 0).length, 0, "nothing flies into the slot before the sixth")
        hand(round, bonus[5].path)

        // The word is Pip's: a flight from him to the slot, and what he says about it.
        const flights = flightsTo(round, 0)
        compare(flights.length, 1, "Pip's jewel is in the air")
        verify(flights[0].fromItem.looking !== undefined, "it leaves Pip, not a tile")
        compare(bubbleText(round), LagoonPlayWording.pipHelped)
        compare(round.game.state, "cleared")
        // It lands, the slot shows the word, and the board goes on to its summary.
        tryCompare(panel(round).slotAt(0), "word", answers[0].word, 5000)
        compare(round.game.jewels, answers.length - 1, "Pip's word is not the child's jewel")
        tryCompare(round.game, "state", "resting", 10000)
    }

    // With one goal word left, the help's last rung lights the whole word, each tile with its place in it.
    function test_the_last_help_step_numbers_the_tiles_of_the_word() {
        const round = make(7, "starter", 4)
        shake(round)
        const answers = goals.answers(round.game)
        verify(answers.length >= 1)
        for (let i = 1; i < answers.length; ++i)
            hand(round, answers[i].path)
        tryCompare(panel(round), "shownCount", answers.length - 1, 5000)
        const last = answers[0]
        const board = boardOf(round)

        press(round.screen, "helpButton")
        compare(board.tileAt(last.path[0]).status, "startHint")
        press(round.screen, "helpButton")
        compare(board.tileAt(last.path[1]).status, "secondHint")
        // Before the last rung only the start and the second tile are lit.
        compare(round.game.hintLevel, 2)
        compare(round.game.hintTiles.length, 2)
        if (last.path.length > 2)
            verify(board.tileAt(last.path[2]).status !== "secondHint", "the third tile waits for the last rung")
        press(round.screen, "helpButton")
        compare(round.game.hintLevel, 3)
        compare(round.game.hintTiles.length, last.path.length)
        for (let i = 1; i < last.path.length; ++i) {
            const tile = board.tileAt(last.path[i])
            compare(tile.status, "secondHint", "tile " + (i + 1) + " is lit")
            compare(tile.order, i + 1, "tile " + (i + 1) + " says its place")
        }
        // And still the child's to trace.
        hand(round, last.path)
        tryCompare(round.game, "state", "resting", 10000)
    }

    // --- Pip aloud (docs/design/lagoon/DESIGN.md, section 9) ---------------------
    // Pip's sentences as they were asked to be heard: when shown, or by a press.
    function said(kind) {
        const lines = []
        for (let i = 0; i < cues.count; ++i)
            if (cues.signalArguments[i][0] === (kind || "line"))
                lines.push(cues.signalArguments[i][1])
        return lines
    }

    function test_pip_says_the_board_s_question_once_and_each_find() {
        const round = make()
        tryVerify(() => said().indexOf("Choose one. Then shake!") >= 0, 2000, "the box speaks")
        shake(round)
        const question = bubbleText(round)
        tryVerify(() => said().indexOf(question) >= 0, 2000, "the board's question is said")
        const answer = goals.answers(round.game)[0]
        hand(round, answer.path)
        const found = LagoonPlayWording.foundFamily(answer.family)
        compare(bubbleText(round), found)
        tryVerify(() => said().indexOf(found) >= 0, 2000, "the find is said")
        // The bubble goes back to the question, which is not said again.
        tryCompare(page(round.screen, "playView"), "news", "", 4000)
        compare(bubbleText(round), question)
        wait(500)
        compare(said().filter(line => line === question).length, 1)
        // The letters of a trace are on the screen and never said.
        for (const line of said())
            verify(!/^[a-z]( [a-z])*$/.test(line), line)
    }

    function test_a_press_on_pip_says_it_again() {
        const round = make()
        shake(round)
        const playView = page(round.screen, "playView")
        const question = bubbleText(round)
        const pip = item(playView, "playPip")
        mouseClick(pip)
        compare(said("line-now"), [question])
        mouseClick(item(playView, "playBubble"))
        compare(said("line-now").length, 2)
        pip.forceActiveFocus()
        keyClick(Qt.Key_Space)
        compare(said("line-now").length, 3)
        // While letters are chosen it is still the question that is repeated.
        tap(round, 0)
        mouseClick(pip)
        compare(said("line-now")[3], question)
    }

    function test_every_family_has_its_sentence() {
        const lines = ["animals", "body", "clothes", "colors", "family", "food", "home", "nature",
                       "shapes", "transport", ""].map(family => LagoonPlayWording.foundFamily(family))
        compare(new Set(lines).size, lines.length)
        for (const line of lines)
            verify(line.split(" ").length <= 8, line)
    }

    // --- the first game ---------------------------------------------------------
    function guided(level) {
        const round = make(7, level)
        round.screen.guidesFirstGame = true
        page(round.screen, "playView").guideAfter = 300
        shake(round)
        return round
    }

    function test_the_first_game_shows_how_a_word_is_made() {
        const round = guided()
        tryCompare(round.game, "hintLevel", 3, 3000)
        compare(bubbleText(round), "Slide your finger over the glowing letters!")
        tryVerify(() => said().indexOf("Slide your finger over the glowing letters!") >= 0, 2000)
        const word = goals.answers(round.game)[round.game.hintSlot]
        for (let i = 0; i < word.path.length; ++i)
            compare(round.game.hintTiles[i], word.path[i])
        // A child who taps the letters is shown the way on.
        for (const index of word.path)
            tap(round, index)
        compare(bubbleText(round), "Now tap the big tick!")
        tryVerify(() => said().indexOf("Now tap the big tick!") >= 0, 2000)
        press(round.screen, "doneButton")
        compare(round.game.foundCount, 1)
        // The guide has done its work.
        compare(page(round.screen, "playView").guiding, false)
        compare(round.game.hintLevel, 0)
    }

    function test_the_guide_is_for_a_child_who_has_found_nothing() {
        const round = guided()
        hand(round, goals.answers(round.game)[0].path)
        wait(700)
        compare(page(round.screen, "playView").guiding, false)
        compare(round.game.hintLevel, 0)
    }

    function test_the_guide_gives_no_more_help_than_the_parent_allows() {
        const round = make()
        round.game.helpLevel = "off"
        round.screen.guidesFirstGame = true
        page(round.screen, "playView").guideAfter = 300
        shake(round)
        tryCompare(page(round.screen, "playView"), "guiding", true, 3000)
        compare(round.game.hintLevel, 0)
        compare(bubbleText(round), "Slide over letters to make a word!")
    }

    function test_an_open_board_is_guided_without_a_word() {
        const round = guided("open")
        tryCompare(page(round.screen, "playView"), "guiding", true, 3000)
        compare(round.game.hintLevel, 0)
        compare(bubbleText(round), "Slide over letters to make a word!")
    }
}
