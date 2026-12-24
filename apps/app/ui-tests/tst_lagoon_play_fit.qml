// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Lagoon

// Solo Play in Lagoon held to the shapes of the devices: the box, the board in play and the summary at each
// shape and at larger text, in both directions of writing, and the column beside the board on an iPad on its
// side. The size sweep makes a board for every row, so it has a suite of its own (LagoonPlayCase.qml has the
// helpers).
LagoonPlayCase {
    id: testCase
    name: "LagoonPlayFit"

    // Beside the board the words, then Help me, Clear and Done stand one over another: the words are
    // over the buttons, and the buttons end inside the window.
    function verifyColumn(view, words, what) {
        const wordsAt = words.mapToItem(view, 0, 0)
        const bottomOfWords = wordsAt.y + words.height
        for (const name of ["helpButton", "clearButton", "doneButton"]) {
            const button = item(view, name)
            if (button === null)
                continue
            const at = button.mapToItem(view, 0, 0)
            verify(at.y + button.height <= view.height + 1, what + ": " + name + " ends at " + (at.y + button.height)
                   + " in a window " + view.height + " high")
            // Help me is over Clear and Done, which stand side by side.
            verify(at.y >= bottomOfWords - 1, what + ": " + name + " starts at " + at.y + ", the words end at "
                   + bottomOfWords)
        }
    }

    // An iPad on its side with a board of any number of words, and at larger text: Pip, the words,
    // Help me, Clear and Done fit the height beside the board, which does not cover any of them.
    function test_the_column_beside_the_board_fits_data() {
        const rows = []
        for (const shape of [{ w: 1180, h: 776 }, { w: 1024, h: 748 }])
            for (const scale of [1.0, 1.3])
                for (const seed of [11, 23, 31])
                    rows.push({ tag: shape.w + "x" + shape.h + "-" + scale + "-seed" + seed,
                                w: shape.w, h: shape.h, scale: scale, seed: seed })
        return rows
    }
    function test_the_column_beside_the_board_fits(data) {
        LagoonTheme.textScale = data.scale
        const round = make(data.seed, "explorer", 4, data.w, data.h)
        shake(round)
        wait(50)
        const view = page(round.screen, "playView")
        const board = boardOf(round)
        const boardAt = board.mapToItem(view, 0, 0)
        const words = panel(round)
        const wordsAt = words.mapToItem(view, 0, 0)
        verify(wordsAt.x >= boardAt.x + board.width - 1, "the words are beside the board, not over it: "
               + wordsAt.x + " against " + (boardAt.x + board.width))
        verify(wordsAt.x + words.width <= view.width + 1, "the words end inside the window")
        for (const name of ["helpButton", "clearButton", "doneButton"]) {
            const button = item(view, name)
            if (button === null)
                continue
            const at = button.mapToItem(view, 0, 0)
            verify(at.x >= boardAt.x + board.width - 1, name + " is beside the board: " + at.x)
            verify(at.x + button.width <= view.width + 1, name + " ends inside the window")
        }
        verifyColumn(view, words, data.tag + " (" + round.game.targetCount + " words)")
    }

    // The screens at each shape: nothing a child presses leaves the window, the board stays
    // clear of the words and the buttons, and no tile is smaller than a finger.
    function test_everything_fits_data() {
        const rows = []
        // The iPads on their side are shorter than their screens: the status bar and the home indicator
        // are not the screen's.
        const shapes = [{ key: "tablet-portrait", w: 834, h: 1112 }, { key: "tablet-landscape", w: 1112, h: 834 },
                        { key: "ipad-landscape", w: 1180, h: 776 }, { key: "ipad-landscape-small", w: 1024, h: 748 },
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
        if (data.w > data.h) {
            compare(boardAt.x + board.width / 2 < wordsAt.x + words.width / 2, !data.rtl)
            verifyColumn(view, words, data.w + "x" + data.h)
        }

        press(round.screen, "finishButton")
        const summary = page(round.screen, "summaryView")
        tryVerify(() => item(summary, "playAgainButton") !== null)
        wait(50)
        inside(item(summary, "playAgainButton"), "Play again")
        inside(item(summary, "changeSizeButton"), "Change board size")
        inside(item(summary, "homeButton"), "Home")
    }
}
