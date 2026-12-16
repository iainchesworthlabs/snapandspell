// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

// The tokens of Lagoon (docs/design/lagoon/DESIGN.md): colour for day and night, type, shape, space,
// depth and motion. A Lagoon component or screen names a token and writes no colour, size or duration of
// its own (the quick.lint test). The values are those of docs/design/lagoon/lagoon-tokens.json, which
// the quick.lagoon.tokens test compares with this file; the motion groups have the JSON's own names.
//
// Whoever shows a Lagoon screen (Main.qml) binds the five properties below to the parent's settings.
QtObject {
    id: root

    // --- what the person or the system chooses ------------------------------
    property bool reducedMotion: false
    property real textScale: 1.0
    // "system", "light" (day) or "dark" (night).
    property string colourScheme: "system"
    property bool rightToLeft: false
    // The interface's language code: it picks the faces (DESIGN.md, "Scripts").
    property string language: "en"

    // What the operating system says (iOS and Android Dark Mode, the desktop's dark theme). A property so
    // that a test can say it is dark: the offscreen platform has no way to change it.
    property bool systemDark: Qt.styleHints.colorScheme === Qt.ColorScheme.Dark
    readonly property bool dark: colourScheme === "dark" || (colourScheme !== "light" && systemDark)

    // Whether motion is reduced, from the parent's Motion setting ("system" or "reduced") and whether the
    // operating system asks for reduced motion (iOS Reduce Motion, Android's animation scale, the desktop's
    // own switch). The system's wish is followed unless the parent set something else, and a parent can
    // always reduce it further; nothing a parent sets turns it back on against the system's wish.
    function reducedFor(setting, systemReduced) {
        return setting === "reduced" || (setting === "system" && systemReduced);
    }

    // The sound and touch hook. A component that has a cue to give calls cue(); the sound work
    // connects `cued` to Feedback.cue(). Nothing here plays anything.
    signal cued(string kind, string detail)
    function cue(kind, detail) {
        root.cued(kind, detail === undefined ? "" : detail);
    }

    // --- colour: the roles (DESIGN.md, section 4) ---------------------------
    readonly property color groundTop: dark ? "#0E3743" : "#0F7C88"
    readonly property color groundBottom: dark ? "#071E29" : "#0B5568"
    // Light from above. Never behind text.
    readonly property color groundGlow: dark ? "#124857" : "#149AA6"
    readonly property color groundInk: dark ? "#EAF7F5" : "#FFFFFF"
    readonly property color panel: dark ? "#143F4E" : "#DDF6F3"
    readonly property color paper: dark ? "#1C4D5E" : "#FFFFFF"
    readonly property color text: dark ? "#EAF7F5" : "#17324D"
    readonly property color textSoft: dark ? "#A9CDD2" : "#3F5A70"
    readonly property color edge: dark ? "#86B8BF" : "#3E7580"
    readonly property color tile: dark ? "#F4EAD3" : "#FFF9EC"
    readonly property color tileShade: dark ? "#CDBD9C" : "#E6D8BC"
    readonly property color tileInk: "#17324D"
    readonly property color primary: "#FFC83D"
    readonly property color primaryShade: dark ? "#C2850F" : "#D9971A"
    readonly property color primaryInk: "#17324D"
    readonly property color selected: dark ? "#B9A8FF" : "#6444E0"
    readonly property color selectedInk: dark ? "#17324D" : "#FFFFFF"
    readonly property color success: "#54E0AE"
    readonly property color successShade: dark ? "#229A70" : "#2AAE80"
    readonly property color successInk: "#17324D"
    readonly property color alert: dark ? "#FF8FB3" : "#B92D62"
    readonly property color focus: dark ? "#EAF7F5" : "#17324D"
    readonly property color focusOnGround: dark ? "#EAF7F5" : "#FFFFFF"
    readonly property color tray: dark ? "#031219" : "#08414F"
    readonly property color shadow: dark ? "#010A0E" : "#04242E"
    readonly property color scrim: dark ? "#010A0E" : "#04242E"
    readonly property color disabledFill: dark ? "#2A5360" : "#C6DEDC"
    readonly property color disabledInk: dark ? "#EAF7F5" : "#17324D"

    // --- colour: what the roles are mixed into ------------------------------
    // A colour at an opacity. (The types make a colour written as a string one.)
    function alpha(colour: color, amount: real): color {
        return Qt.rgba(colour.r, colour.g, colour.b, amount);
    }
    // A fill under the pointer or a finger: mixed toward the shadow (DESIGN.md, section 11).
    function wash(colour: color, amount: real): color {
        return Qt.rgba(colour.r + (shadow.r - colour.r) * amount, colour.g + (shadow.g - colour.g) * amount,
                       colour.b + (shadow.b - colour.b) * amount, colour.a);
    }
    readonly property real hoverWash: 0.08
    readonly property real pressWash: 0.16

    readonly property real scrimOpacity: 0.68
    readonly property color trayFill: alpha(tray, 0.82)
    // A quiet button and a disabled one, on the water.
    readonly property color quietFill: alpha(shadow, 0.30)
    readonly property color quietEdge: alpha("#FFFFFF", 0.55)
    readonly property color groundDisabledFill: alpha(shadow, 0.34)
    readonly property color groundDisabledInk: "#C4DEDF"
    // The soft light at the foot of the water, and the highlight on a jewel.
    readonly property color glint: alpha("#FFFFFF", 0.09)
    readonly property color shine: "#FFFFFF"

    // The badges on a tile (DESIGN.md, section 8). They sit on cream tiles in both schemes.
    readonly property color badgeEdge: "#FFFFFF"
    readonly property color badgeNumberFill: "#17324D"
    readonly property color badgeNumberInk: "#FFFFFF"
    readonly property color badgeHintFill: "#FFC83D"
    readonly property color badgeHintInk: "#17324D"
    readonly property color badgeFill: "#FFFFFF"
    readonly property color badgeGoodInk: "#0B6A4C"
    readonly property color badgeBadInk: "#B92D62"
    readonly property color badgeAskFill: "#6444E0"
    readonly property color badgeAskInk: "#FFFFFF"
    // The dashed rings drawn inside a tile, which is cream in both schemes.
    readonly property color tileWrongRing: "#B92D62"
    readonly property color tileDoubtRing: "#6444E0"

    // --- Pip (DESIGN.md, section 9; source/art.py) --------------------------
    readonly property color pipFill: "#FF5D8F"
    readonly property color pipEdge: "#8E1D49"
    readonly property color pipCrown: "#FF9BBB"
    readonly property color pipCheek: "#FFC4D8"
    readonly property color pipInk: "#17324D"
    readonly property color pipTongue: "#FF7B6B"
    readonly property color pipEyeWhite: "#FFFFFF"
    readonly property color pipSpark: "#FFC83D"
    readonly property color pipSparkEdge: "#9A6400"
    readonly property color pipShadow: alpha("#04242E", 0.28)

    // --- jewels (DESIGN.md, section 7) --------------------------------------
    // The ten word families of data/lexicon/categories and the bonus star. The shape names the
    // family; the colour repeats it and never carries it alone.
    readonly property var jewels: ({
            "animals": {shape: "pentagon", fill: "#FF5D8F", edge: "#B92D62"},
            "body": {shape: "heart", fill: "#FF7B6B", edge: "#B03A30"},
            "clothes": {shape: "diamond", fill: "#FFC83D", edge: "#9A6400"},
            "colors": {shape: "drop", fill: "#C07BFF", edge: "#6C2FB0"},
            "family": {shape: "oval", fill: "#5EE0E6", edge: "#137B83"},
            "food": {shape: "round", fill: "#FF9442", edge: "#A8500B"},
            "home": {shape: "cushion", fill: "#4FB4FF", edge: "#15639F"},
            "nature": {shape: "leaf", fill: "#54E0AE", edge: "#127A56"},
            "shapes": {shape: "triangle", fill: "#8C74FF", edge: "#4528B0"},
            "transport": {shape: "hexagon", fill: "#FFE45C", edge: "#8A7000"},
            "bonus": {shape: "star", fill: "#FFC83D", edge: "#9A6400"}
        })
    readonly property var confettiColours: ["#FF5D8F", "#FFC83D", "#54E0AE", "#B9A8FF", "#4FB4FF"]

    // --- type (DESIGN.md, section 5) ----------------------------------------
    // Fredoka for titles, headings, buttons and labels; Andika for the dice and every word and number a
    // child reads. Chinese, Japanese and Yiddish set the titles in their Noto face too; Hebrew keeps
    // Fredoka for them.
    readonly property string displayFont: language === "zh_CN" ? "Noto Sans SC"
                                        : language === "ja" ? "Noto Sans JP"
                                        : language === "yi" ? "Noto Sans Hebrew" : "Fredoka"
    readonly property string readingFont: "Andika"
    // The face of a sentence the interface says, in the interface's language.
    readonly property string textFont: language === "zh_CN" ? "Noto Sans SC"
                                     : language === "ja" ? "Noto Sans JP"
                                     : (language === "he" || language === "yi") ? "Noto Sans Hebrew" : readingFont

    // size, the size on a phone (below `compactWidth`), the line height as a multiple of the size,
    // the weight and the face: "display", "text" (a sentence) or "reading" (always Andika).
    readonly property var typeRoles: ({
            "display": {face: "display", size: 48, phone: 34, weight: 700, line: 1.1},
            "title": {face: "display", size: 32, phone: 26, weight: 600, line: 1.15},
            "heading": {face: "display", size: 24, phone: 20, weight: 600, line: 1.2},
            "buttonL": {face: "display", size: 30, phone: 24, weight: 600, line: 1.1},
            "buttonM": {face: "display", size: 22, phone: 20, weight: 600, line: 1.1},
            "buttonS": {face: "display", size: 18, phone: 18, weight: 600, line: 1.1},
            "label": {face: "display", size: 16, phone: 16, weight: 500, line: 1.2},
            "speech": {face: "text", size: 26, phone: 20, weight: 700, line: 1.25},
            "word": {face: "reading", size: 30, phone: 22, weight: 700, line: 1.1},
            "numeral": {face: "reading", size: 36, phone: 36, weight: 700, line: 1.0},
            "body": {face: "text", size: 18, phone: 18, weight: 400, line: 1.5},
            "caption": {face: "text", size: 15, phone: 15, weight: 400, line: 1.4}
        })
    readonly property real minTextSize: 14
    // The pixel size of a role, at the parent's text size, never under the least.
    function textSize(role, compact) {
        const spec = typeRoles[role];
        return Math.max(minTextSize, (compact ? spec.phone : spec.size) * textScale);
    }
    function textFace(role) {
        const face = typeRoles[role].face;
        return face === "display" ? displayFont : face === "text" ? textFont : readingFont;
    }
    // The letter on a die, as a share of the tile ("Qu": the smaller one).
    readonly property real letterShare: 0.56
    readonly property real quShare: 0.44

    // --- shape and space, in dp (DESIGN.md, section 6) ----------------------
    readonly property real radiusXs: 8
    readonly property real radiusS: 12
    readonly property real radiusM: 18
    readonly property real radiusL: 24
    readonly property real radiusXl: 32
    readonly property real radiusPill: 999
    // The button's radius at 64 (between M and L in the design's own table).
    readonly property real radiusButtonChild: 22

    readonly property real space1: 4
    readonly property real space2: 8
    readonly property real space3: 12
    readonly property real space4: 16
    readonly property real space5: 24
    readonly property real space6: 32
    readonly property real space7: 48
    readonly property real space8: 64
    readonly property real screenEdge: space5
    readonly property real screenEdgeCompact: space4

    readonly property real compactWidth: 600
    // A desktop window has a floor under its size; a phone, a tablet and a browser page have none
    // (docs/design/application.md, "Window sizes").
    readonly property real desktopMinWidth: 900
    readonly property real desktopMinHeight: 620
    function isCompact(width) {
        return width < compactWidth;
    }

    readonly property real targetMin: 48
    readonly property real targetChild: 64
    readonly property real targetPrimary: 96
    // The main action on a phone: shorter and full width, so the board keeps its size.
    readonly property real targetPrimaryCompact: 72
    readonly property real targetGap: 8

    readonly property real edgeControl: 2
    readonly property real edgeDanger: 3
    readonly property real edgeSelected: 4
    readonly property real focusWidth: 4
    readonly property real focusGap: 3
    readonly property real pressDepth: 4
    // A dashed edge: this many widths on, then this many off.
    readonly property real dashOn: 3
    readonly property real dashOff: 2

    // The board: shares of its side.
    readonly property real trayPaddingShare: 0.042
    readonly property real tileGapShare: 0.036
    readonly property real trayRadiusShare: 0.075
    // A tile: shares of its side.
    readonly property real tileRadiusShare: 0.26
    readonly property real tileLipShare: 0.05
    readonly property real tileLipPressedShare: 0.022
    readonly property real tileRingShare: 0.032
    readonly property real tileRingGapShare: 0.028
    readonly property real tileRingInsetShare: 0.06
    readonly property real tileBadgeShare: 0.24
    readonly property real tileBadgeMin: 22
    readonly property real tileTilt: -4
    // The ribbon under the tiles: this share of a tile wide.
    readonly property real ribbonShare: 0.46
    readonly property real ribbonOpacity: 0.95

    readonly property real slotHeight: 52
    readonly property real slotHeightCompact: 38
    readonly property real sheetMaxWidth: 560
    readonly property real pipSize: 104
    readonly property real pipSizeCompact: 72
    // Below this Pip is a picture, not a speaker.
    readonly property real pipSpeakerMin: 48

    // --- depth (DESIGN.md, section 6) ---------------------------------------
    // A solid lip below an object (its thickness) and a soft drop (its height).
    readonly property var elevations: [
        {lip: 0, dropY: 0, blur: 0, opacity: 0},
        {lip: 3, dropY: 4, blur: 8, opacity: 0.22},
        {lip: 6, dropY: 8, blur: 14, opacity: 0.30},
        {lip: 8, dropY: 16, blur: 32, opacity: 0.40}
    ]
    // The lip of a panel, a button on the water and a secondary button on a light surface.
    readonly property real panelLipOpacity: 0.30
    readonly property real cardLipOpacity: 0.18
    readonly property real buttonLipOpacity: 0.42

    // --- motion, in ms unless the name says otherwise (motion.md) -----------
    // One-shot moves use a curve; a value that follows something live uses a spring.
    readonly property var curve: ({
            "settle": {type: Easing.OutBack, overshoot: 1.7},
            "pop": {type: Easing.OutBack, overshoot: 2.6},
            "rise": {type: Easing.OutQuad, overshoot: 0},
            "fall": {type: Easing.InQuad, overshoot: 0},
            "glide": {type: Easing.InOutCubic, overshoot: 0},
            "out": {type: Easing.OutCubic, overshoot: 0},
            "sway": {type: Easing.InOutSine, overshoot: 0}
        })
    readonly property var spring: ({
            "touch": {spring: 5.0, damping: 0.32, mass: 1.0, epsilon: 0.005},
            "follow": {spring: 3.0, damping: 0.35, mass: 1.0, epsilon: 0.01}
        })
    readonly property var shake: ({duration: 700, angles: [0, -7, 6, -5, 4, -2, 0], lift: 14})
    readonly property var drop: ({
            fall: 380, squash: 80, rebound: 110, settle: 160, stagger: 55, staggerTotalMax: 700,
            spinDegrees: 35, squashX: 1.12, squashY: 0.86, reboundLift: 0.07,
            // From motion.md: the shape in the rebound, and how high above its cell a die starts, in
            // board heights.
            reboundX: 0.97, reboundY: 1.04, height: 1.2
        })
    readonly property var press: ({down: 90, scale: 0.93})
    readonly property var path: ({
            colour: 80, grow: 220, scale: 1.04, badge: 160, badgeDelay: 40, ribbon: 120, release: 150,
            semitones: [0, 2, 4, 7, 9, 12, 14, 16]
        })
    readonly property var found: ({
            stagger: 70, up: 160, down: 140, squash: 70, settle: 150, hop: 0.18, hold: 400, fade: 200,
            speakAt: 350,
            // From motion.md.
            squashX: 1.08, squashY: 0.92
        })
    readonly property var flight: ({
            delay: 250, duration: 650, arc: 120, peakScale: 1.5, spinDegrees: 360, slotPop: 300, slotScale: 1.1,
            // From motion.md: the jewel leaves at this scale, is largest this far along, and the slot
            // stays mint this long.
            startScale: 0.4, peakAt: 0.4, freshHold: 1600
        })
    readonly property var bonus: ({flight: 550, chip: 260})
    readonly property var wrong: ({wiggle: 360, angles: [0, -6, 5, -3, 2, 0], shift: 0.05, hold: 600, fade: 200})
    readonly property var hint: ({
            arrive: 300, pulse: 900, pulses: 3, pulseScale: 1.08, secondAfter: 400,
            // From motion.md: the ring arrives from this scale.
            arriveScale: 1.25
        })
    readonly property var cleared: ({
            after: 200, waveStagger: 60, confettiPieces: 120, confettiLife: 1800, gravity: 1400, sheetAt: 1500,
            // From motion.md: a piece fades out over its last this many ms.
            confettiFade: 400
        })
    readonly property var screen: ({enter: 320, exit: 120, slide: 40, sheet: 320, scrim: 200,
            // From motion.md: a sheet rises this far and grows from this scale.
            sheetRise: 48, sheetScale: 0.96})
    readonly property var pip: ({
            breath: 1600, breaths: 3, breathScale: 1.03, blink: 180, blinkMin: 3000, blinkMax: 6000,
            blinkStopsAfter: 30000, sleepAfter: 45000, lookMax: 5, lookReturn: 600, crouch: 90, leap: 200,
            land: 180, squash: 80, settle: 200, leapShare: 0.22, cheerHold: 1200,
            // From motion.md: the narrower half of the breath, the crouch, the leap and the landing, as
            // width and height; the pupils move one unit for this many px of distance; breathing starts
            // again this long after a touch.
            breathNarrow: 0.985, crouchX: 1.12, crouchY: 0.86, leapX: 0.94, leapY: 1.1, landX: 1.1,
            landY: 0.9, lookDistance: 40, breathAgain: 1500
        })
    readonly property var reduced: ({fade: 200, screenFade: 120, markHold: 900})

    // The full duration, or the reduced one when motion is turned down.
    function ms(full, reducedValue) {
        return reducedMotion ? reducedValue : full;
    }
}
