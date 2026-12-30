// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   P A P E R                                                      │
// │   a pet's head, cut flat · one sheet over another                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"

// The head and nothing else, in flat sheets: no gradient anywhere, and the
// shade is one more sheet, curved along the foot. The boldest of the styles,
// and the one that reads smallest.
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
        flat: true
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
        parts: root.cuts[root.kind.id] ?? root.cuts.dot
        face: root.faces[root.kind.id] ?? root.faces.dot
    }

    readonly property var faces: ({
        dot:    { eyes: 57, gap: 19, eye: 12, mouth: 70, cheeks: 69, wide: 30, nose: true, star: [73, 27] },
        sprout: { eyes: 60, gap: 17, eye: 12, mouth: 71, cheeks: 70, wide: 28, star: [50, 27] },
        ember:  { eyes: 61, gap: 14.5, eye: 11.5, mouth: 72, cheeks: 71, wide: 24, star: [74, 42] },
        sol:    { eyes: 48, gap: 14.5, eye: 11.5, mouth: 59, cheeks: 58, wide: 24, star: [74, 24] },
        drift:  { eyes: 59, gap: 13.5, eye: 11, mouth: 70, cheeks: 69, wide: 22, star: [70, 32] }
    })

    // Twelve rays with rounded points, every other one short.
    function rays(x: real, y: real, inner: real, far: real, near: real): string {
        let path = ""
        for (let index = 0; index < 12; index++) {
            const at = (index * 30 - 90) * Math.PI / 180
            const reach = index % 2 === 0 ? far : near
            const point = (angle, r) => `${(x + Math.cos(angle) * r).toFixed(1)} ${(y + Math.sin(angle) * r).toFixed(1)}`
            path += `M${point(at - 0.29, inner)}L${point(at - 0.1, reach - 3)}`
                + `Q${point(at, reach + 2)} ${point(at + 0.1, reach - 3)}L${point(at + 0.29, inner)}z`
        }
        return path
    }

    readonly property var cuts: ({
        dot: [
            { c: "coat", d: "M9 63C9 46 14 30 18 15C19.5 9 25.5 8 29 12L40 24C46 22.6 54 22.6 60 24L71 12C74.5 8 80.5 9 82 15C86 30 91 46 91 63C91 81 75 92 50 92C25 92 9 81 9 63z" },
            { c: "shade", d: "M9 63C9 81 25 92 50 92C75 92 91 81 91 63C88 77 72 84 50 84C28 84 12 77 9 63z" },
            { c: "blush", both: true, o: 0.75, from: 1, d: "M22.4 21C23.2 17.7 25.3 17.3 27.4 19.4L34.2 27C28 30 23.5 34.5 19 40.5C19 34 20.8 27 22.4 21z" },
            { c: "mid", from: 1, d: "M47.6 25.5a2.4 2.4 0 0 1 4.8 0v9a2.4 2.4 0 0 1 -4.8 0z" },
            { c: "mid", both: true, from: 1, d: "M38.6 27.5a2.2 2.2 0 0 1 4.4 0v5a2.2 2.2 0 0 1 -4.4 0z" },
            { c: "mid", both: true, from: 2, d: "M2.5 63L13.5 65.2a1.1 1.1 0 0 1 -0.4 2.2L2.2 65a1 1 0 0 1 0.3 -2zM4 75.5L14.5 72a1.1 1.1 0 0 1 0.7 2.1L4.6 77.6a1.05 1.05 0 0 1 -0.6 -2.1z" }
        ],
        sprout: [
            { c: "mid", d: "M47.5 38C47.5 32 47.3 28 46 24.5L52 22.5C53 27 52.8 32 52.5 38z" },
            { c: "mid", d: "M50 27C49 12 64 2 90 5C89 24 70 36 50 27z" },
            { c: "shade", d: "M50 27C50 15 36 8 13 12C15 27 33 35 50 27z" },
            { c: "coat", from: 1, d: "M52 26C60 20 69 15 80 11.5C71 17.5 62 22.5 53 27.5z" },
            { c: "mid", from: 1, d: "M49 26.5C41 21.5 33 18 23 16C31 20.5 39 24 47.5 28z" },
            { c: "coat", d: "M50 31C73 31 89 46 89 64C89 82 73 93 50 93C27 93 11 82 11 64C11 46 27 31 50 31z" },
            { c: "shade", d: "M11 64C11 82 27 93 50 93C73 93 89 82 89 64C86 78 71 85 50 85C29 85 14 78 11 64z" },
            { c: "shade", from: 1, d: "M47 40a2.2 2.2 0 1 0 4.4 0a2.2 2.2 0 1 0 -4.4 0zM39.5 44a1.7 1.7 0 1 0 3.4 0a1.7 1.7 0 1 0 -3.4 0zM56 44.5a1.7 1.7 0 1 0 3.4 0a1.7 1.7 0 1 0 -3.4 0z" }
        ],
        ember: [
            { c: "coat", d: "M50 94C26 94 11 80 11 61C11 49 17 41 21 31C22 28 25.5 28 26.5 31C27.5 35 29.5 38 33 40C32 25 40 11 54 4.5C57 3 59.5 5 59 8C57.5 18 64 25 73 34C82 43 89 50 89 62C89 81 74 94 50 94z" },
            { c: "pale", o: 0.62, d: "M50 94C32 94 21 83 21 68C21 56 30 51 36 45C42 39.5 45 34 47 27C52 33 54 38 60 44C67 51 79 56 79 68C79 83 68 94 50 94z" },
            { c: "shade", d: "M11 61C11 80 26 94 50 94C74 94 89 81 89 62C86 78 71 86 50 86C29 86 14 78 11 61z" }
        ],
        sol: [
            { c: "mid", d: root.rays(50, 50, 34, 48, 44) },
            { c: "coat", d: "M14 50a36 36 0 1 0 72 0a36 36 0 1 0 -72 0z" },
            { c: "shade", d: "M14 50a36 36 0 0 0 72 0C82 68 68 78 50 78C32 78 18 68 14 50z" }
        ],
        drift: [
            { c: "coat", d: "M24 91C10 91 3 80 7 69C1 58 8 46 19 45C19 29 34 19 47 25C56 14 74 18 78 32C91 33 98 46 93 57C99 69 92 91 76 91z" },
            { c: "shade", d: "M7 69C3 80 10 91 24 91H76C89 91 96 77 94.5 65C91 77 82 83 72 83H28C16 83 9 77 7 69z" },
            { c: "pale", d: "M50 37C65 37 75 47 75 61C75 76 65 85 50 85C35 85 25 76 25 61C25 47 35 37 50 37z" },
            { c: "coat", d: "M27 48C28 36 40 31 48 36C56 29 72 34 73 48C67 52 61 50 58 46C53 51 45 51 41 46C38 51 32 52 27 48z" },
            { c: "mid", both: true, d: "M27 47C17 43 5 50 3 62C2 69 7 73 13 70C21 66 27 58 29 51C29.5 49 28.5 47.6 27 47z" }
        ]
    })
}
