// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import SnapAndSpell.Lagoon

// The treasure box the dice come out of, drawn on the mockups' grid (docs/design/lagoon/source/
// screens_home.py, chest()): closed, with the dice seen through its lid, as many a side as the
// board chosen; rocking while it is shaken; and open, with light coming out of it. It is a picture:
// it takes no input and says nothing. It fills the space it is given and keeps its shape.
//
// The wood and the gold are this drawing's own colours, the same by day and night.
Item {
    id: root

    property int dice: 3
    property bool open: false

    readonly property bool shaking: rocking.running
    readonly property real unit: Math.min(root.width / 440, root.height / 345)
    // How far through the shake, in steps of LagoonTheme.shake.angles.
    property real step: 0
    property real openness: root.open ? 1 : 0

    readonly property color wood: "#B8663A"
    readonly property color woodLight: "#D5864B"
    readonly property color woodDark: "#8C4722"
    readonly property color woodEdge: "#5A2A10"
    readonly property color woodInside: "#3A1A08"
    readonly property color woodPanel: "#6E3517"
    readonly property color gold: "#FFC83D"
    readonly property color goldEdge: "#9A6400"
    readonly property color glass: "#08414F"
    readonly property color light: "#FFE89A"
    readonly property color sparkle: "#FFF3B8"
    readonly property color dieShade: "#C9B48C"

    readonly property string letters: "SATPINEOMRDGLUBHSATPINEOMRDGLUBHSATP"

    signal shaken

    // Rocks the box once (motion.md, "Shake"). With reduced motion it stays still and says at once
    // that it is done.
    function shake() {
        rocking.stop();
        root.step = 0;
        if (LagoonTheme.reducedMotion)
            root.shaken();
        else
            rocking.start();
    }

    function still() {
        rocking.stop();
        root.step = 0;
    }

    // The value `values` holds at `at`, easing between neighbours.
    function between(values, at) {
        const last = values.length - 1;
        const from = Math.max(0, Math.min(last, Math.floor(at)));
        const to = Math.min(last, from + 1);
        const share = (1 - Math.cos(Math.PI * (at - from))) / 2;
        return values[from] + (values[to] - values[from]) * share;
    }

    implicitWidth: 440
    implicitHeight: 345

    Accessible.ignored: true
    LayoutMirroring.enabled: false
    LayoutMirroring.childrenInherit: true

    Behavior on openness {
        NumberAnimation {
            duration: LagoonTheme.ms(260, LagoonTheme.reduced.fade)
            easing.type: LagoonTheme.curve.out.type
        }
    }

    NumberAnimation {
        id: rocking
        target: root
        property: "step"
        from: 0
        to: LagoonTheme.shake.angles.length - 1
        duration: LagoonTheme.shake.duration
        onFinished: {
            root.step = 0;
            root.shaken();
        }
    }

    // A path of the drawing: filled, stroked, or both.
    component Mark: Shape {
        id: mark

        property string path
        property color fill: "transparent"
        property color line: "transparent"
        property real lineWidth: -1

        width: 400
        height: 320
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: mark.fill
            strokeColor: mark.line
            strokeWidth: mark.lineWidth
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: mark.path }
        }
    }

    component Slab: Rectangle {
        id: slab

        property real fromLeft
        property real fromTop
        property real wide
        property real high
        property real corner: 0
        property color line
        property real lineWidth: 0

        // The line is centred on the edge, as the drawing has it.
        x: fromLeft - lineWidth / 2
        y: fromTop - lineWidth / 2
        width: wide + lineWidth
        height: high + lineWidth
        radius: corner > 0 ? corner + lineWidth / 2 : 0
        border.width: lineWidth
        border.color: line
        antialiasing: true
    }

    component Die: Item {
        id: die

        property real cx
        property real cy
        property real side
        property string letter
        property real turn: 0
        property color shade

        x: cx - side / 2
        y: cy - side / 2
        width: side
        height: side
        rotation: turn

        Rectangle {
            y: die.side * 0.08
            width: die.side
            height: die.side
            radius: die.side * 0.26
            color: die.shade
        }
        Rectangle {
            width: die.side
            height: die.side * 0.96
            radius: die.side * 0.26
            color: LagoonTheme.tile
        }
        LagoonLabel {
            anchors.centerIn: parent
            role: "word"
            size: die.side * 0.6
            lineRatio: 1.2
            color: LagoonTheme.tileInk
            text: die.letter
            decorative: true
        }
    }

    // The front: wood, two gold bands and the clasp with its jewel.
    component Front: Item {
        id: front

        property color wood
        property color woodDark
        property color woodEdge
        property color gold
        property color goldEdge

        Slab { fromLeft: 40; fromTop: 196; wide: 320; high: 106; corner: 22; color: front.wood; line: front.woodEdge; lineWidth: 6 }
        Mark { path: "M48 250 H352"; line: front.woodDark; lineWidth: 5 }
        Slab { fromLeft: 78; fromTop: 196; wide: 26; high: 106; color: front.gold; line: front.goldEdge; lineWidth: 4 }
        Slab { fromLeft: 296; fromTop: 196; wide: 26; high: 106; color: front.gold; line: front.goldEdge; lineWidth: 4 }
        Slab { fromLeft: 170; fromTop: 196; wide: 60; high: 58; corner: 14; color: front.gold; line: front.goldEdge; lineWidth: 5 }
        Mark {
            path: "M200 208 L216 224 L200 242 L184 224 Z"
            fill: LagoonTheme.pipFill
            line: LagoonTheme.pipEdge
            lineWidth: 4
        }
    }

    Item {
        width: 440
        height: 345
        x: (root.width - 440 * root.unit) / 2
        y: (root.height - 345 * root.unit) / 2
        scale: root.unit
        transformOrigin: Item.TopLeft

        // The drawing's own origin.
        Item {
            x: 20
            y: 10

            Mark {
                path: "M22 312 A178 17 0 1 1 378 312 A178 17 0 1 1 22 312 Z"
                fill: LagoonTheme.alpha(LagoonTheme.shadow, 0.38)
            }

            // The lid on.
            Item {
                width: 400
                height: 320
                opacity: 1 - root.openness
                visible: opacity > 0
                transform: [
                    Rotation { origin.x: 200; origin.y: 250; angle: root.between(LagoonTheme.shake.angles, root.step) },
                    Translate {
                        y: -root.between([0, LagoonTheme.shake.lift, 0, LagoonTheme.shake.lift, 0,
                                          LagoonTheme.shake.lift, 0], root.step)
                    }
                ]

                Front { wood: root.wood; woodDark: root.woodDark; woodEdge: root.woodEdge; gold: root.gold; goldEdge: root.goldEdge }
                Mark {
                    path: "M88 42 H312 Q326 42 331 54 L372 176 Q378 192 360 192 H40 Q22 192 28 176 L69 54 Q74 42 88 42 Z"
                    fill: root.woodLight
                    line: root.woodEdge
                    lineWidth: 6
                }
                Mark { path: "M95 55 H305 L343 175 H57 Z"; fill: root.glass; line: root.gold; lineWidth: 7 }
                Repeater {
                    model: root.dice * root.dice

                    Die {
                        required property int index
                        readonly property int row: Math.floor(index / root.dice)
                        readonly property int column: index % root.dice

                        side: 108 / root.dice * (0.9 + 0.12 * row / root.dice) * 0.94
                        cx: 200 + (column - (root.dice - 1) / 2) * (side / 0.94) * 1.5
                        cy: 61 + (row + 0.5) * 108 / root.dice
                        letter: root.letters.charAt(index)
                        turn: [-7, 5, -3, 8][(row * 3 + column) % 4]
                        shade: root.dieShade
                    }
                }
                Mark { path: "M103 68 L84 122"; line: LagoonTheme.alpha(LagoonTheme.shine, 0.55); lineWidth: 7 }
                Slab { fromLeft: 28; fromTop: 180; wide: 344; high: 30; corner: 13; color: root.woodLight; line: root.woodEdge; lineWidth: 6 }
            }

            // The lid up.
            Item {
                width: 400
                height: 320
                opacity: root.openness
                visible: opacity > 0

                Repeater {
                    model: ["M200 190 L-20 110 L6 62 Z", "M200 190 L30 6 L92 -26 Z",
                            "M200 190 L308 -26 L370 6 Z", "M200 190 L394 62 L420 110 Z"]

                    Mark {
                        required property string modelData
                        path: modelData
                        fill: LagoonTheme.alpha(root.light, 0.38)
                    }
                }
                Item {
                    // The lid swings up from the box's back edge.
                    transform: Scale { origin.y: 118; yScale: 0.4 + 0.6 * root.openness }

                    Mark {
                        path: "M66 118 L92 22 Q96 8 112 8 H288 Q304 8 308 22 L334 118 Z"
                        fill: root.woodDark
                        line: root.woodEdge
                        lineWidth: 6
                    }
                    Mark { path: "M96 100 L114 34 H286 L304 100 Z"; fill: root.woodPanel; line: root.gold; lineWidth: 7 }
                }
                Mark { path: "M66 128 H334 L360 200 H40 Z"; fill: root.woodInside; line: root.woodEdge; lineWidth: 6 }
                Item {
                    // The dice peek over the edge.
                    y: (1 - root.openness) * 40

                    Die { cx: 112; cy: 156; side: 48; letter: "S"; turn: -14; shade: root.dieShade }
                    Die { cx: 170; cy: 146; side: 54; letter: "A"; turn: 9; shade: root.dieShade }
                    Die { cx: 234; cy: 153; side: 52; letter: "T"; turn: -7; shade: root.dieShade }
                    Die { cx: 292; cy: 155; side: 46; letter: "P"; turn: 12; shade: root.dieShade }
                    Die { cx: 206; cy: 100; side: 40; letter: "M"; turn: 22; shade: root.dieShade }
                }
                Front { wood: root.wood; woodDark: root.woodDark; woodEdge: root.woodEdge; gold: root.gold; goldEdge: root.goldEdge }
                Slab { fromLeft: 28; fromTop: 188; wide: 344; high: 22; corner: 10; color: root.woodLight; line: root.woodEdge; lineWidth: 6 }
                Repeater {
                    model: [{x: 48, y: 80, s: 15}, {x: 356, y: 142, s: 11}, {x: 330, y: 46, s: 18}, {x: 134, y: 124, s: 9}]

                    Mark {
                        required property var modelData
                        readonly property real cx: modelData.x
                        readonly property real cy: modelData.y
                        readonly property real s: modelData.s

                        path: `M${cx} ${cy - s} L${cx + s * 0.3} ${cy - s * 0.3} L${cx + s} ${cy} `
                              + `L${cx + s * 0.3} ${cy + s * 0.3} L${cx} ${cy + s} L${cx - s * 0.3} ${cy + s * 0.3} `
                              + `L${cx - s} ${cy} L${cx - s * 0.3} ${cy - s * 0.3} Z`
                        fill: root.sparkle
                    }
                }
            }

            // The lines of a box being shaken.
            Item {
                visible: root.shaking

                Mark { path: "M22 108 Q-4 160 12 214"; line: LagoonTheme.alpha(LagoonTheme.shine, 0.9); lineWidth: 9 }
                Mark { path: "M-8 130 Q-22 164 -12 196"; line: LagoonTheme.alpha(LagoonTheme.shine, 0.6); lineWidth: 9 }
                Mark { path: "M378 92 Q406 146 388 202"; line: LagoonTheme.alpha(LagoonTheme.shine, 0.9); lineWidth: 9 }
                Mark { path: "M408 114 Q424 150 414 184"; line: LagoonTheme.alpha(LagoonTheme.shine, 0.6); lineWidth: 9 }
                Mark { path: "M150 36 L138 12"; line: LagoonTheme.alpha(LagoonTheme.shine, 0.8); lineWidth: 9 }
                Mark { path: "M200 30 V4"; line: LagoonTheme.alpha(LagoonTheme.shine, 0.8); lineWidth: 9 }
                Mark { path: "M250 36 L262 12"; line: LagoonTheme.alpha(LagoonTheme.shine, 0.8); lineWidth: 9 }
            }
        }
    }
}
