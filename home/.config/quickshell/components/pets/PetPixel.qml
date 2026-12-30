// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   P I X E L                                                      │
// │   a pet as a sprite · sixteen cells across                               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"

// A 16 × 16 sprite: one map per species for the body, and the face painted
// over it a cell at a time, so a mood is a handful of blocks and not a map of
// its own.
//
// The cell is a whole number of pixels and the grid is centred, so the sprite
// never lands on half a pixel. Each row is drawn as runs of one tone rather
// than as cells.
Item {
    id: root

    property var kind: ({ id: "dot" })
    property color coat: Theme.petDot
    property real size: 40
    property string mood: "content"
    property bool egg: false
    property real blink: 1
    property real chew: 0
    property bool starred: false

    // A cell more than fits by a hair is taken, rather than a third lost.
    readonly property int cell: Math.max(1, Math.floor(root.size * 1.07 / 16))
    readonly property bool asleep: root.mood === "asleep"

    PetCoat {
        id: dye
        coat: root.coat
    }

    // `#` coat · `l` lit · `o` shaded · `m` dark · `p` pale · `b` blush
    readonly property var tones: ({
        "#": "coat", l: "light", o: "shade", m: "mid", p: "pale", b: "blush"
    })

    // Where each face goes: the left column of either eye, the top of the eyes
    // and of the mouth, and the star's middle.
    readonly property var faces: ({
        dot:    { left: 3, right: 11, eyes: 6, mouth: 9, star: [12, 3] },
        sprout: { left: 3, right: 11, eyes: 8, mouth: 11, star: [8, 4] },
        ember:  { left: 4, right: 10, eyes: 8, mouth: 12, star: [12, 5] },
        sol:    { left: 3, right: 11, eyes: 5, mouth: 8, star: [12, 3] },
        drift:  { left: 4, right: 10, eyes: 7, mouth: 11, star: [12, 3] }
    })
    readonly property var face: root.faces[root.kind.id] ?? root.faces.dot

    readonly property var bodies: ({
        dot: [
            "..l#........##..",
            "..lb#......#b#..",
            "..lbb#....#bb#..",
            "..l###m##m###o..",
            ".l####m##m####o.",
            ".l############o.",
            ".l############o.",
            ".l############o.",
            ".l############o.",
            ".lbb########bbo.",
            "..o##########o..",
            "...oooooooooo...",
            "...l########o.mm",
            "...l##pppp##o.mm",
            "...l##pppp##ommm",
            "...ll#o##o#llmm."
        ],
        sprout: [
            "..........ooom..",
            "..ooo...oo#oom..",
            ".oo#ooo.o#oom...",
            ".mooo#oooomm....",
            "...mmmmmm.......",
            ".....llm###.....",
            "...ll########...",
            "..l###########..",
            ".l############o.",
            ".l############o.",
            ".l############o.",
            ".lbb########bbo.",
            ".l############o.",
            "..o##########o..",
            "...oooooooooo...",
            "...mmm....mmm..."
        ],
        ember: [
            "........l.......",
            ".......ll.......",
            ".......l##......",
            "..l...l###......",
            ".l#..l#####.....",
            ".l##l######o....",
            ".l####p#####o...",
            ".l###ppp#####o..",
            ".l#pppppppp##oo.",
            ".l#pppppppppp#o.",
            ".l#pppppppppp#o.",
            ".l#pppppppppp#o.",
            ".o#bpppppppbb#o.",
            "..o#pppppppp#o..",
            "...oo######oo...",
            ".....oooooo....."
        ],
        sol: [
            ".......mm.......",
            "..mm..mmmm..mm..",
            "..mmmmllllmmmm..",
            "...ml######om...",
            "..ml########om..",
            "..l##########o..",
            ".ml##########om.",
            "mml##########omm",
            "mmlbb######bbomm",
            ".ml##########om.",
            "..l##########o..",
            "..mo########om..",
            "...mo######om...",
            "..mmmmoooommmm..",
            "..mm..mmmm..mm..",
            ".......mm......."
        ],
        drift: [
            "................",
            ".....lll..ll....",
            "...lll##ll###...",
            "..l###########..",
            ".l############o.",
            ".l###########oo.",
            "mm##pp#pp#pp##mm",
            "mmm#pppppppp#mmm",
            "mmm#pppppppp#mmm",
            "mmm#pppppppp#mmm",
            ".m#bbppppppbb#m.",
            ".l##pppppppp##o.",
            ".l###pppppp###o.",
            "..oooooooooooo..",
            "....mm....mm....",
            "....mm....mm...."
        ]
    })

    // The shell, spotted in the coat the species inside will wear.
    readonly property var shell: [
        "......pppp......",
        ".....pppppp.....",
        "....pppppppp....",
        "...pp##pppppp...",
        "...p####pp##p...",
        "..pp####pp##pl..",
        "..ppp##ppppppl..",
        ".pppppppppppppl.",
        ".ppppppp###pppl.",
        ".pp##pp#####ppl.",
        ".pp##pp#####ppl.",
        ".ppppppp###pppl.",
        "..pppppppppppl..",
        "..lppp##pppppl..",
        "...lll##lllll...",
        ".....llllll....."
    ]

    // Rows as runs of one tone: `{ x, y, w, c }`.
    readonly property var runs: {
        const map = root.egg ? root.shell : (root.bodies[root.kind.id] ?? root.bodies.dot)
        const out = []
        for (let y = 0; y < map.length; y++) {
            const row = map[y]
            let x = 0
            while (x < row.length) {
                const c = row[x]
                let n = 1
                while (x + n < row.length && row[x + n] === c)
                    n += 1
                if (c !== ".")
                    out.push({ x: x, y: y, w: n, c: root.tones[c] })
                x += n
            }
        }
        return out
    }

    // The mouth, from the top of the one the species has.
    readonly property var mouths: ({
        content: [{ x: 6, y: 0, w: 1 }, { x: 9, y: 0, w: 1 }, { x: 7, y: 1, w: 2 }],
        beaming: [{ x: 6, y: 0, w: 4 }, { x: 6, y: 1, w: 4 }, { x: 7, y: 1, w: 2, c: "blush" }],
        peckish: [{ x: 6, y: 0, w: 4 }, { x: 8, y: 1, w: 1, c: "blush" }],
        lonely:  [{ x: 7, y: 0, w: 2 }, { x: 6, y: 1, w: 1 }, { x: 9, y: 1, w: 1 }],
        asleep:  [{ x: 7, y: 1, w: 2 }],
        full:    [{ x: 7, y: 0, w: 2 }, { x: 7, y: 1, w: 2 }],
        chewing: [{ x: 6, y: 1, w: 4 }]
    })
    readonly property var mouth: root.chew > 0
        ? (root.chew > 0.5 ? root.mouths.full : root.mouths.chewing)
        : (root.mouths[root.mood] ?? root.mouths.content)

    component Cells: Rectangle {
        property var run

        x: run.x * root.cell
        y: run.y * root.cell
        width: run.w * root.cell
        height: (run.h ?? 1) * root.cell
        color: dye.tone(run.c ?? "ink")
    }

    Item {
        anchors.centerIn: parent
        width: root.cell * 16
        height: root.cell * 16

        Repeater {
            model: root.runs

            Cells {
                required property var modelData

                run: modelData
            }
        }

        // ── THE FACE ────────────────────────────────────────────────────────

        Repeater {
            model: (root.egg || root.asleep) ? [] : [root.face.left, root.face.right]

            Item {
                id: eye

                required property int modelData

                x: root.cell * eye.modelData
                y: root.cell * root.face.eyes
                width: root.cell * 2
                height: root.cell * 3

                transform: Scale {
                    origin.y: eye.height / 2
                    yScale: root.blink
                }

                Cells { run: ({ x: 0, y: 0, w: 2, h: 3 }) }
                Cells { run: ({ x: 0, y: 0, w: 1, c: "white" }) }
            }
        }

        // Shut, and curved the way an eye closes.
        Repeater {
            model: (!root.egg && root.asleep) ? [root.face.left, root.face.right] : []

            Item {
                required property int modelData

                x: root.cell * modelData
                y: root.cell * (root.face.eyes + 1)

                Cells { run: ({ x: -1, y: 0, w: 1 }) }
                Cells { run: ({ x: 0, y: 1, w: 2 }) }
                Cells { run: ({ x: 2, y: 0, w: 1 }) }
            }
        }

        Repeater {
            model: root.egg ? [] : root.mouth

            Cells {
                required property var modelData

                run: Object.assign({}, modelData, { y: root.face.mouth + modelData.y })
            }
        }

        // The star of level fifteen, pinned on.
        Item {
            visible: root.starred
            x: root.cell * (root.face.star[0] - 1)
            y: root.cell * (root.face.star[1] - 1)

            Rectangle {
                x: root.cell
                width: root.cell
                height: root.cell * 3
                color: Theme.indicatorWarn
            }

            Rectangle {
                y: root.cell
                width: root.cell * 3
                height: root.cell
                color: Theme.indicatorWarn
            }
        }
    }
}
