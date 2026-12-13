// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Parent
import SnapAndSpell.Lagoon

// The pictures of the app stores' listings (docs/store/screenshots.md). Not a test, as capture_screens.qml is
// not: tools/store/screenshots.py runs it once for each device set, with QT_SCALE_FACTOR set to the set's
// pixels per point and SNS_SHOTS_DIR to a directory named after the set. The window is the set's size in
// points, so each PNG comes out at the store's pixel size.
//
// The set is in the order the stores show it, and a listing is judged by its first two or three: the
// playing comes first, and Home, whose "Play with a real board" card would make the camera the story,
// comes after it.
//
// The screens are the application's own, driven through the fixture the suites use. The words in the
// collection and on the grown-ups' dashboard are the fixture's made-up play.
TestCase {
    id: testCase
    name: "Store"
    when: windowShown
    visible: true
    width: shape[0]
    height: shape[1]

    readonly property string out: fixture.shotsDirectory()
    // Width and height in points, not pixels, then the room the system keeps at the top and the bottom (the
    // status bar, the home indicator). The names and factors are tools/store/screenshots.py's.
    readonly property var shapes: ({
        "iphone-6.9": [440, 956, 62, 34],
        "iphone-6.3": [402, 874, 62, 34],
        "ipad-13": [1032, 1376, 24, 20],
        "play-phone": [432, 768, 24, 0],
        "play-tablet": [720, 1280, 24, 0]
    })
    readonly property string set: {
        const parts = out.split("/").filter(part => part.length > 0)
        return parts[parts.length - 1]
    }
    readonly property var shape: shapes[set] || shapes["iphone-6.9"]

    function initTestCase() {
        verify(shapes[set] !== undefined, "SNS_SHOTS_DIR must end in the name of a set, not '" + set + "'")
    }
    function init() {
        fixture.reset()
        Navigation.home()
        fixture.useLanguage("en")
        LagoonTheme.language = "en"
        LagoonTheme.rightToLeft = false
        LagoonTheme.colourScheme = "light"
        LagoonTheme.textScale = 1.0
        // Still, so that a picture is a state and not a moment.
        LagoonTheme.reducedMotion = true
    }

    function allItems(root, found) {
        found = found || []
        found.push(root)
        const kids = root.children
        for (let i = 0; i < kids.length; ++i) allItems(kids[i], found)
        return found
    }
    // The window as Main.qml builds it: the water behind everything, the screen inside the safe area.
    Item {
        id: stage
        width: testCase.shape[0]
        height: testCase.shape[1]
        LagoonBackground { anchors.fill: parent }
        Item {
            id: safe
            y: testCase.shape[2]
            width: parent.width
            height: parent.height - testCase.shape[2] - testCase.shape[3]
        }
    }

    // `toTheEdge` is for a page that scrolls: its list runs to the bottom of the picture. Stopped at the safe
    // area, the offscreen renderer draws the shapes of the list past its edge.
    function make(component, props, toTheEdge) {
        const height = toTheEdge ? stage.height - safe.y : safe.height
        const o = createTemporaryObject(component, safe,
                                        Object.assign({ width: safe.width, height: height }, props || {}))
        verify(o !== null)
        return o
    }
    // TestCase.grabImage() answers at the size in points; grabToImage() draws at the pixel size, the size
    // asked for here times the screen's pixels per point.
    function shot(name) {
        wait(900)
        let saved = null
        verify(stage.grabToImage(result => saved = result.saveToFile(out + name + ".png"),
                                Qt.size(shape[0], shape[1])))
        tryVerify(() => saved !== null, 10000)
        verify(saved)
    }
    function hand(game, path) {
        for (const index of path) game.tapTile(index)
        game.done()
    }
    function deal(game) {
        game.start()
        tryVerify(() => game.state !== "making", 20000)
        game.sceneSettled()
        compare(game.state, "playing")
        wait(150)
    }
    // A 4 x 4 starter board with five goal words and two bonus words, none of them a word to put in front of a
    // five-year-old's parent as an advertisement. Looked for once.
    property int seedFound: 0
    function seed() {
        if (seedFound > 0) return seedFound
        for (let candidate = 1; candidate < 40; ++candidate) {
            const game = goals.make(candidate, "starter", 4)
            deal(game)
            if (game.targetCount >= 5 && goals.bonusAnswers(game).length >= 2) {
                seedFound = candidate
                return candidate
            }
        }
        fail("no seed makes a board with five goal words and two bonus words")
    }
    function playScreen() {
        const game = goals.make(seed(), "starter", 4)
        make(soloComponent, { goal: game })
        wait(50)
        deal(game)
        return { game: game, answers: goals.answers(game) }
    }
    function twoFound(play) {
        hand(play.game, play.answers[0].path)
        hand(play.game, play.answers[1].path)
        wait(1500)
    }

    Component { id: homeComponent; LagoonHome { controller: parentController; showSizeChoice: false; showBackground: false } }
    Component {
        id: homeGoalComponent
        QtObject {
            property string state: "box"
            property string level: "starter"
            property int boardSize: 4
            property var sizes: [3, 4, 5, 6]
        }
    }
    Component { id: soloComponent; LagoonSoloScreen { showBackground: false } }
    Component { id: collectionComponent; CollectionView { showBackground: false } }
    Component {
        id: collectionGoals
        QtObject {
            property var collection: []
            property var collectionBonus: []
            property int totalJewels: 0
            property int totalStars: 0
        }
    }
    Component {
        id: collectionController
        QtObject {
            property var dashboard: ({vault: []})
            function refresh() {}
        }
    }
    Component { id: parentComponent; LagoonParentArea { showBackground: false } }

    function test_6_home() {
        const goal = createTemporaryObject(homeGoalComponent, testCase)
        const home = make(homeComponent, { goal: goal })
        tryCompare(home, "arrived", 1, 5000)
        shot("6-home")
    }
    function test_1_tracing() {
        const play = playScreen()
        twoFound(play)
        for (const index of play.answers[2].path) play.game.tapTile(index)
        shot("1-tracing")
    }
    function test_2_found() {
        const play = playScreen()
        twoFound(play)
        hand(play.game, play.answers[2].path)
        shot("2-word-found")
    }
    function test_3_help() {
        const play = playScreen()
        twoFound(play)
        play.game.askHelp()
        play.game.askHelp()
        shot("3-help")
    }
    function test_4_cleared() {
        const play = playScreen()
        const bonus = goals.bonusAnswers(play.game)
        hand(play.game, bonus[0].path)
        hand(play.game, bonus[1].path)
        for (const answer of play.answers) hand(play.game, answer.path)
        tryCompare(play.game, "state", "resting", 5000)
        shot("4-board-cleared")
    }
    function test_5_collection() {
        CollectionMemory.forget()
        const drawn = {animals: ["ant", "cat", "dog", "pig"], body: ["leg", "arm", "lip"], clothes: ["pin", "hat"],
                       colors: ["red"], family: ["mum", "dad"], food: ["pie", "egg", "jam"],
                       home: ["mop", "tap", "bed", "cup", "pan"], nature: ["mud", "sun"], transport: ["bus", "van"]}
        const families = ["animals", "body", "clothes", "colors", "family", "food", "home", "nature", "shapes",
                          "transport", ""]
        let jewels = 0
        const collection = families.map(family => {
            const words = drawn[family] || []
            jewels += words.length
            return {family: family, words: words}
        })
        const bonus = ["tin", "sit", "pot"]
        const model = createTemporaryObject(collectionGoals, testCase,
            {collection: collection, collectionBonus: bonus, totalJewels: jewels, totalStars: bonus.length})
        const controller = createTemporaryObject(collectionController, testCase)
        make(collectionComponent, {goals: model, controller: controller}, true)
        shot("5-my-jewels")
    }
    function test_7_grown_ups() {
        fixture.useSavedParentStore()
        fixture.useParentGoals(true)
        const area = make(parentComponent, { controller: parentController, rightToLeft: false }, true)
        parentController.unlockForAssistiveTechnology()
        area.show("dashboard")
        wait(300)
        // Down to the records: the card above them is for the camera, which the listing does not offer.
        const items = allItems(area)
        const heading = items.find(item => item.visible && item.text === ParentWording.recordsHeading)
        verify(heading !== undefined)
        let page = heading.parent
        while (page && page.contentY === undefined) page = page.parent
        verify(page !== null)
        page.contentY = Math.min(heading.mapToItem(page.contentItem, 0, 0).y - LagoonTheme.space3,
                                 Math.max(0, page.contentHeight - page.height))
        shot("7-grown-ups")
        parentController.lock()
    }
}
