// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   P L U S H                                                      │
// │   a pet as a soft toy · one body, stuffed and stitched                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"

// One toy in five costumes: the same stuffed body, soles forward, with a
// muzzle, bead eyes and a seam, and the ears, leaves, flame, petals or wool of
// its species sewn on.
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

    PetEgg {
        visible: root.egg
        anchors.fill: parent
        size: root.size
        coat: root.coat
    }

    PetDrawing {
        visible: !root.egg
        anchors.fill: parent
        size: root.size
        coat: root.coat
        mood: root.mood
        blink: root.blink
        chew: root.chew
        starred: root.starred
        parts: (root.behind[root.kind.id] ?? root.behind.dot).concat(root.body,
            root.over[root.kind.id] ?? [])
        face: ({ eyes: 50, gap: 21, eye: 10, round: true, mouth: 66, cheeks: 62.5, wide: 29.5,
            nose: true, star: root.pins[root.kind.id] ?? root.pins.dot })
    }

    readonly property var pins: ({
        dot: [72, 25], sprout: [50, 18], ember: [66, 24], sol: [74, 22], drift: [69, 24]
    })

    // Ten petals round the head.
    readonly property string petals: {
        let path = ""
        for (let index = 0; index < 10; index++) {
            const at = (index * 36 - 90) * Math.PI / 180
            const x = 50 + Math.cos(at) * 37
            const y = 48 + Math.sin(at) * 37
            path += `M${(x - 11).toFixed(1)} ${y.toFixed(1)}a11 11 0 1 0 22 0a11 11 0 1 0 -22 0z`
        }
        return path
    }

    // ── THE BODY ────────────────────────────────────────────────────────────

    readonly property var body: [
        { c: "mid", both: true, d: "M19 55C7 57 2 68 6 77C15 80 24 74 26 64z" },
        { c: "light", to: "mid", glow: true, d: "M50 16C76 16 88 34 88 56C88 79 74 92 50 92C26 92 12 79 12 56C12 34 24 16 50 16z" },
        { c: "mid", from: 2, o: 0.7, d: "M49 20h2v4h-2zM49 27h2v4h-2zM49 34h2v4h-2zM49 78h2v4h-2zM49 85h2v4h-2z" },
        { c: "pale", o: 0.85, from: 1, d: "M31 64a19 12.5 0 1 0 38 0a19 12.5 0 1 0 -38 0z" },
        { c: "coat", to: "mid", y1: 74, y2: 100, both: true, d: "M12 86a13.5 11.5 0 1 0 27 0a13.5 11.5 0 1 0 -27 0z" },
        { c: "pale", o: 0.8, both: true, from: 1, d: "M18 87a7.5 6 0 1 0 15 0a7.5 6 0 1 0 -15 0z" }
    ]

    // ── THE COSTUMES ────────────────────────────────────────────────────────

    readonly property var behind: ({
        dot: [
            { c: "coat", both: true, d: "M12 42C7 26 9 9 17 5C25 2 37 11 43 20z" },
            { c: "blush", both: true, o: 0.75, from: 1, d: "M17 33C14 23 15 14 19 12C24 11 31 16 35 21C27 23 21 27 17 33z" }
        ],
        sprout: [
            { c: "mid", d: "M47.5 24C47.5 18 47.3 16 46.5 13L52 12C53 16 52.8 19 52.5 24z" },
            { c: "coat", to: "mid", y1: 0, y2: 26, d: "M50 15C48 1 64 -6 90 -3C89 13 70 25 50 15z" },
            { c: "coat", to: "mid", y1: 2, y2: 30, d: "M50 15C50 3 35 -3 12 0C14 15 33 24 50 15z" }
        ],
        ember: [
            { c: "light", to: "coat", y1: 0, y2: 26, d: "M50 30C34 30 25 21 29 10C30 7 33 7 34 10C35 12 36 13 39 13C39 6 45 0 53 -3C55.5 -4 57.5 -2 57 0C56 6 60 8 62 11C63 9 65 9 66 11C74 21 66 30 50 30z" }
        ],
        sol: [
            { c: "mid", d: root.petals }
        ],
        drift: []
    })

    readonly property var over: ({
        drift: [
            { c: "pale", d: "M27 31C17 28 19 14 31 15C34 4 51 1 57 9C68 4 81 13 76 24C77 32 66 35 61 29C56 36 45 36 41 29C38 34 31 35 27 31z" },
            { c: "coat", to: "mid", y1: 26, y2: 70, both: true, d: "M20 29C7 28 -1 45 2 61C4 70 15 70 19 60C23 50 25 40 25 34C25 31 23 29.4 20 29z" }
        ]
    })
}
