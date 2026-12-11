// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import SnapAndSpell
import SnapAndSpell.Lagoon

// My jewels in Lagoon (qml/solo/CollectionView.qml): the shelves, the empty state, reading a word aloud,
// the targets, a very full collection, a new jewel's arrival, reduced motion and right to left. The data
// is a stand-in with GoalModel's four collection properties.
TestCase {
    id: testCase
    name: "Collection"
    when: windowShown
    visible: true
    width: 1160
    height: 1200

    Component {
        id: goalsComponent
        QtObject {
            property var collection: []
            property var collectionBonus: []
            property int totalJewels: 0
            property int totalStars: 0
        }
    }
    Component {
        id: controllerComponent
        QtObject {
            property var dashboard: ({vault: []})
            property int refreshed: 0
            function refresh() {
                refreshed += 1;
            }
        }
    }
    Component {
        id: viewComponent
        CollectionView {}
    }

    SignalSpy { id: cueSpy; target: Feedback; signalName: "cue" }
    SignalSpy { id: soundSpy; target: LagoonTheme; signalName: "cued" }
    SignalSpy { id: readSpy; signalName: "readAloud" }
    SignalSpy { id: closedSpy; signalName: "closed" }
    SignalSpy { id: playSpy; signalName: "playRequested" }

    readonly property var families: ["animals", "body", "clothes", "colors", "family", "food", "home",
                                     "nature", "shapes", "transport", ""]

    function init() {
        failOnWarning(/.?/);
        CollectionMemory.forget();
        LagoonTheme.reducedMotion = true;
        LagoonTheme.textScale = 1.0;
        LagoonTheme.rightToLeft = false;
        cueSpy.clear();
        soundSpy.clear();
        readSpy.clear();
        closedSpy.clear();
        playSpy.clear();
    }

    function cleanup() {
        LagoonTheme.reducedMotion = false;
        LagoonTheme.textScale = 1.0;
        LagoonTheme.rightToLeft = false;
    }

    // The ten families and the shelf of none, as GoalModel gives them, with the words named.
    function data_(words, bonus) {
        const collection = families.map(family => ({family: family, words: words[family] || []}));
        let jewels = 0;
        collection.forEach(shelf => jewels += shelf.words.length);
        return createTemporaryObject(goalsComponent, testCase, {
            collection: collection, collectionBonus: bonus || [], totalJewels: jewels,
            totalStars: (bonus || []).length
        });
    }
    function few() {
        return data_({animals: ["ant", "cat", "dog", "pig"], food: ["egg", "jam", "pie"], colors: ["red"]},
                     ["pot", "sit", "tin"]);
    }
    // `each` words on every family's shelf, and as many bonus words.
    function full(each) {
        const letters = "abcdefghijklmnopqrstuvwxyz";
        const made = (shelf, i) => letters[shelf] + letters[Math.floor(i / 26) % 26] + letters[i % 26];
        const words = {};
        families.forEach((family, shelf) => {
            words[family] = Array.from({length: each}, (_, i) => made(shelf, i));
        });
        return data_(words, Array.from({length: each}, (_, i) => made(11, i)));
    }
    function make(goals, w, h, vault) {
        const controller = createTemporaryObject(controllerComponent, testCase,
                                                 {dashboard: {vault: (vault || []).map(word => ({word: word}))}});
        const view = createTemporaryObject(viewComponent, testCase,
                                           {controller: controller, goals: goals, width: w || 834, height: h || 1112});
        verify(view !== null);
        readSpy.target = view;
        closedSpy.target = view;
        playSpy.target = view;
        waitForRendering(view);
        // The screen watches for new words from its second turn of the event loop.
        wait(20);
        return view;
    }
    function items(root, name, found) {
        found = found || [];
        if (root.objectName === name)
            found.push(root);
        const kids = root.children;
        for (let i = 0; i < kids.length; ++i)
            items(kids[i], name, found);
        return found;
    }
    function shelf(view, key) {
        return items(view, "collectionShelf").find(item => item.key === key) || null;
    }
    function place(view, word) {
        return items(view, "collectionPlace").find(item => item.word === word) || null;
    }

    function test_anEmptyCollectionInvitesAFirstGame() {
        const view = make(data_({}), 393, 852);
        verify(view.empty);
        compare(view.controller.refreshed, 1);
        compare(items(view, "collectionShelf").length, 0);
        // A socket for each of the ten families and the bonus star.
        compare(items(view, "collectionEmptySocket").length, 11);
        compare(items(view, "collectionHello")[0].text, "Let’s find your first jewel!");
        const play = items(view, "collectionPlay")[0];
        verify(play.height >= LagoonTheme.targetPrimaryCompact);
        // Play is on the screen without scrolling.
        verify(play.mapToItem(view, 0, play.height).y <= view.height);
        mouseClick(play);
        compare(playSpy.count, 1);
    }

    function test_playStaysInViewInAShortWindow() {
        const view = make(data_({}), 852, 393);
        const play = items(view, "collectionPlay")[0];
        verify(play.mapToItem(view, 0, play.height).y <= view.height);
        verify(play.mapToItem(view, 0, 0).y >= 0);
    }

    function test_aShelfForEachFamilyAndTheBonusWords() {
        const view = make(few());
        verify(!view.empty);
        compare(view.shelves.map(s => s.key).join(), "animals,body,clothes,colors,family,food,home,nature,shapes,transport,bonus");
        compare(shelf(view, "animals").title, "Animals");
        compare(shelf(view, "animals").count, 4);
        compare(shelf(view, "shapes").count, 0);
        compare(shelf(view, "bonus").title, "Bonus words");
        compare(shelf(view, "bonus").count, 3);
        // Jewels are the goal words: the bonus words earn stars, not jewels.
        compare(view.totalJewels, 8);
        compare(items(view, "collectionTally")[0].Accessible.name, "8 jewels collected");
        // Five places: four animals and one socket.
        compare(shelf(view, "animals").perRow, 5);
        compare(items(shelf(view, "animals"), "collectionPlace").length, 4);
        compare(items(shelf(view, "animals"), "collectionSocket").length, 1);
        compare(items(shelf(view, "shapes"), "collectionSocket").length, 5);
    }

    function test_theSixthWordStartsASecondRow() {
        const view = make(data_({home: ["bed", "cup", "mop", "pan", "tap", "mat"]}));
        const home = shelf(view, "home");
        compare(home.rowCount, 2);
        compare(items(home, "collectionPlace").length, 6);
        compare(items(home, "collectionSocket").length, 4);
        verify(place(view, "mat").mapToItem(view, 0, 0).y > place(view, "bed").mapToItem(view, 0, 0).y);
    }

    function test_aWordInNoFamilyIsOnAShelfWithThePlainJewel() {
        compare(shelf(make(few()), ""), null);
        const view = make(data_({"": ["sat"]}));
        const more = shelf(view, "");
        verify(more !== null);
        compare(more.title, "More words");
        compare(more.count, 1);
        compare(view.totalJewels, 1);
    }

    function test_wordsFoundBeforeGoalWordsAreStillThere() {
        const view = make(few(), 834, 1112, ["cat", "TIN", "zip", "nap"]);
        const earlier = shelf(view, "earlier");
        verify(earlier !== null);
        compare(earlier.title, "Earlier words");
        // Those already on a shelf are not shown twice.
        compare(earlier.words.join(), "zip,nap");
        // They are not counted as jewels.
        compare(view.totalJewels, 8);
    }

    function test_onlyEarlierWordsIsNotAnEmptyCollection() {
        const view = make(data_({}), 834, 1112, ["sat", "tap"]);
        verify(!view.empty);
        compare(shelf(view, "earlier").count, 2);
    }

    function test_aTouchOnAWordReadsItAloud() {
        const view = make(few());
        const cat = place(view, "cat");
        compare(cat.Accessible.name, "cat");
        mouseClick(cat);
        compare(readSpy.count, 1);
        compare(readSpy.signalArguments[0][0], "cat");
        compare(cueSpy.count, 1);
        compare(cueSpy.signalArguments[0][0], "speak");
        compare(cueSpy.signalArguments[0][1], "cat");
        // A bonus word too, and by keyboard.
        const tin = place(view, "tin");
        tin.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Space);
        compare(readSpy.count, 2);
        compare(readSpy.signalArguments[1][0], "tin");
        keyClick(Qt.Key_Return);
        compare(readSpy.count, 3);
    }

    function test_targetsAreBigEnough_data() {
        return [
            {tag: "phone", w: 393, h: 852, scale: 1.0},
            {tag: "small phone", w: 320, h: 640, scale: 1.0},
            {tag: "phone 150%", w: 393, h: 852, scale: 1.5},
            {tag: "tablet portrait", w: 834, h: 1112, scale: 1.0},
            {tag: "tablet landscape", w: 1112, h: 834, scale: 1.0},
            {tag: "desktop", w: 1160, h: 740, scale: 1.0},
            {tag: "phone on its side", w: 852, h: 393, scale: 1.0}
        ];
    }
    function test_targetsAreBigEnough(data) {
        LagoonTheme.textScale = data.scale;
        const view = make(few(), data.w, data.h);
        const places = items(view, "collectionPlace");
        verify(places.length > 0);
        for (const item of places) {
            verify(item.width >= LagoonTheme.targetMin, item.word + " is " + item.width + " wide");
            verify(item.height >= LagoonTheme.targetChild, item.word + " is " + item.height + " high");
        }
        const back = items(view, "collectionBack")[0];
        verify(back.width >= LagoonTheme.targetChild && back.height >= LagoonTheme.targetChild);
        // Nothing is wider than the window.
        for (const item of items(view, "collectionShelf")) {
            const left = item.mapToItem(view, 0, 0).x;
            verify(left >= 0 && left + item.width <= view.width, item.key + " runs off the side");
        }
    }

    function test_columnsFollowTheWidth_data() {
        return [
            {tag: "phone", w: 393, h: 852, columns: 1},
            {tag: "tablet portrait", w: 834, h: 1112, columns: 2},
            {tag: "tablet landscape", w: 1112, h: 834, columns: 3}
        ];
    }
    function test_columnsFollowTheWidth(data) {
        const view = make(few(), data.w, data.h);
        compare(view.columns, data.columns);
        // Five places to a shelf, as drawn, at each of them.
        compare(shelf(view, "home").perRow, 5);
    }

    function test_largeTextAndLongWordsTakeFewerPlacesARow() {
        compare(shelf(make(few(), 393, 852), "animals").perRow, 5);
        const long_ = make(data_({animals: ["crocodile", "elephant"]}), 393, 852);
        verify(shelf(long_, "animals").perRow < 5);
        LagoonTheme.textScale = 1.5;
        verify(shelf(make(few(), 393, 852), "animals").perRow < 5);
    }

    function test_aFullCollectionMakesOnlyTheRowsOnTheScreen_data() {
        return [
            {tag: "phone", w: 393, h: 852},
            {tag: "tablet landscape", w: 1112, h: 834}
        ];
    }
    function test_aFullCollectionMakesOnlyTheRowsOnTheScreen(data) {
        // 12 shelves of 60: 720 words.
        const goals = full(60);
        const before = Date.now();
        const controller = createTemporaryObject(controllerComponent, testCase);
        const view = createTemporaryObject(viewComponent, testCase,
                                           {controller: controller, goals: goals, width: data.w, height: data.h});
        const made = Date.now();
        verify(view !== null);
        waitForRendering(view);
        console.log("720 words, " + data.tag + ": made in " + (made - before) + " ms, first frame "
                    + (Date.now() - made) + " ms later, " + items(view, "collectionPlace").length + " places");
        const atTop = items(view, "collectionPlace").length;
        verify(atTop > 0);
        verify(atTop < 250, atTop + " places made for one screen");
        const page = items(view, "collectionPage")[0];
        verify(page.contentHeight > 3 * page.height);
        // The last word of all is made once it is scrolled to, and the first ones are let go.
        const last = view.shelves[view.shelves.length - 1].words[59];
        compare(place(view, last), null);
        const start = Date.now();
        let steps = 0;
        while (page.contentY < page.contentHeight - page.height) {
            page.contentY = Math.min(page.contentY + page.height / 2, page.contentHeight - page.height);
            ++steps;
        }
        console.log("scrolled to the foot in " + steps + " half screens, " + (Date.now() - start) + " ms");
        verify(place(view, last) !== null);
        compare(place(view, view.shelves[0].words[0]), null);
        verify(items(view, "collectionPlace").length < 250);
    }

    function test_aNewJewelArrivesOnce() {
        make(few()).destroy();
        const goals = data_({animals: ["ant", "cat", "dog", "hen", "pig"], food: ["egg", "jam", "pie"],
                             colors: ["red"]}, ["pot", "sit", "tin"]);
        const view = make(goals);
        compare(Object.keys(view.freshKeys).join(), "animals/hen");
        const hen = place(view, "hen");
        compare(hen.Accessible.name, "hen, new");
        compare(place(view, "cat").Accessible.name, "cat");
        // Reduced motion: it is there within the fade, and the sound still plays.
        tryCompare(hen, "landed", 1, 600);
        compare(soundSpy.count, 1);
        compare(soundSpy.signalArguments[0][0], "jewel");
        view.destroy();
        wait(0);
        compare(Object.keys(make(goals).freshKeys).length, 0);
    }

    function test_theFirstVisitOfARunHasNothingArriving() {
        const view = make(few());
        compare(Object.keys(view.freshKeys).length, 0);
        compare(soundSpy.count, 0);
    }

    function test_aJewelEarnedWhileLookingArrives() {
        const goals = few();
        const view = make(goals);
        const collection = goals.collection.slice();
        collection[0] = {family: "animals", words: ["ant", "cat", "cow", "dog", "pig"]};
        goals.collection = collection;
        tryVerify(() => view.freshKeys["animals/cow"] === true);
    }

    function test_aNewJewelFarDownIsScrolledTo() {
        const goals = full(12);
        make(goals, 393, 852).destroy();
        // Gone before the new word is added, or the old screen would be the one to see it.
        wait(0);
        const bonus = goals.collectionBonus.concat(["zzz"]);
        goals.collectionBonus = bonus;
        const view = make(goals, 393, 852);
        const page = items(view, "collectionPage")[0];
        tryVerify(() => page.contentY > page.height);
        const item = place(view, "zzz");
        verify(item !== null);
        const top = item.mapToItem(view, 0, 0).y;
        verify(top >= 0 && top + item.height <= view.height);
    }

    function test_theArrivalMovesWithMotionOn() {
        LagoonTheme.reducedMotion = false;
        make(few()).destroy();
        const goals = data_({animals: ["ant", "cat", "dog", "hen", "pig"]});
        const view = make(goals);
        const hen = place(view, "hen");
        verify(hen.arriving);
        tryCompare(hen, "landed", 1, 3000);
        tryCompare(hen, "jewelScale", 1, 3000);
        tryCompare(hen, "arriving", false, 4000);
        compare(hen.freshness, 0);
    }

    function test_shelvesEnterAndSettle() {
        LagoonTheme.reducedMotion = false;
        const view = make(few());
        for (const item of items(view, "collectionShelf")) {
            tryCompare(item, "opacity", 1, 2000);
            tryCompare(item, "below", 0, 2000);
        }
    }

    function test_reducedMotionShowsTheShelvesAtOnce() {
        const view = make(few());
        for (const item of items(view, "collectionShelf")) {
            compare(item.opacity, 1);
            compare(item.below, 0);
        }
        const cat = place(view, "cat");
        mouseClick(cat);
        compare(cat.jewelScale, 1);
    }

    function test_rightToLeftMirrorsTheShelvesAndNotTheWords() {
        const ltr = make(few(), 1112, 834);
        const tallyLeft = items(ltr, "collectionTally")[0].x;
        verify(shelf(ltr, "animals").x > tallyLeft);
        ltr.destroy();
        LagoonTheme.rightToLeft = true;
        const view = make(few(), 1112, 834);
        verify(items(view, "collectionTally")[0].x > shelf(view, "animals").x);
        // Back is on the right.
        verify(items(view, "collectionBack")[0].mapToItem(view, 0, 0).x > view.width / 2);
        // The words are English and keep their order, left to right.
        verify(place(view, "ant").mapToItem(view, 0, 0).x < place(view, "cat").mapToItem(view, 0, 0).x);
    }

    function test_backAndEscapeClose() {
        const view = make(few());
        mouseClick(items(view, "collectionBack")[0]);
        compare(closedSpy.count, 1);
        view.forceActiveFocus();
        keyClick(Qt.Key_Escape);
        compare(closedSpy.count, 2);
    }

    // The application's own parent controller has what the screen asks of it.
    function test_itTakesTheParentController() {
        fixture.reset();
        const view = createTemporaryObject(viewComponent, testCase,
                                           {controller: parentController, goals: few(), width: 834, height: 1112});
        verify(view !== null);
        waitForRendering(view);
        verify(!view.empty);
    }
}
