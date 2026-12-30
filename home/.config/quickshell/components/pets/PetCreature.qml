// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   C R E A T U R E                                                │
// │   a pet on its own feet · one body per species                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"

// The whole of it, lit from above: a cat sitting on its tail, a seedling, a
// flame, a sun and a woolly cloud, each on its feet.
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
        parts: root.cuts[root.kind.id] ?? root.cuts.dot
        face: root.faces[root.kind.id] ?? root.faces.dot
    }

    readonly property var faces: ({
        dot:    { eyes: 42, gap: 17.5, eye: 11.5, mouth: 54, cheeks: 53, wide: 27, nose: true, star: [73, 19] },
        sprout: { eyes: 58, gap: 15.5, eye: 11.5, mouth: 68, cheeks: 68, wide: 25, star: [50, 25] },
        ember:  { eyes: 58, gap: 13.5, eye: 11, mouth: 68, cheeks: 68, wide: 22.5, star: [74, 40] },
        sol:    { eyes: 43, gap: 13.5, eye: 11, mouth: 53.5, cheeks: 53, wide: 22.5, star: [74, 22] },
        drift:  { eyes: 53, gap: 12.5, eye: 10.5, mouth: 63, cheeks: 63, wide: 20.5, star: [70, 27] }
    })

    // A foot, at a distance from the middle.
    function foot(x: real, y: real): string {
        return `M${50 - x - 9} ${y}a9 6 0 1 0 18 0a9 6 0 1 0 -18 0z`
    }

    // Twelve rays with rounded points, every other one short, less the one
    // its feet are in the way of.
    function rays(x: real, y: real, inner: real, far: real, near: real): string {
        let path = ""
        for (let index = 0; index < 12; index++) {
            if (index === 6)
                continue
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
            { c: "mid", d: "M62 95C85 98 100 85 98 65C97 55 85 55 85 64C85 76 78 83 62 82z" },
            { c: "coat", to: "shade", y1: 62, y2: 96, d: "M50 50C68 50 79 68 79 84C79 92 70 96 50 96C30 96 21 92 21 84C21 68 32 50 50 50z" },
            { c: "pale", o: 0.7, from: 1, d: "M50 62C59 62 64 71 64 80C64 87 58 90 50 90C42 90 36 87 36 80C36 71 41 62 50 62z" },
            { c: "light", both: true, from: 1, d: root.foot(11, 91) },
            { c: "mid", o: 0.6, from: 1, d: "M27 62C35 69 65 69 73 62C71 72 62 76 50 76C38 76 29 72 27 62z" },
            { c: "light", via: "coat", to: "shade", y1: 8, y2: 74, d: "M11 45C11 31 16 18 20 8C21.8 3.3 27 2.8 30.3 6.2L40 16.2C46 14.8 54 14.8 60 16.2L69.7 6.2C73 2.8 78.2 3.3 80 8C84 18 89 31 89 45C89 62 73 70 50 70C27 70 11 62 11 45z" },
            { c: "blush", both: true, o: 0.75, from: 1, d: "M23.8 13C24.6 10 26.6 9.7 28.4 11.5L34.8 18.2C29 20.8 25 24.5 21 29.8C21 24 22.3 18 23.8 13z" },
            { c: "mid", from: 1, d: "M47.8 17a2.2 2.2 0 0 1 4.4 0v7a2.2 2.2 0 0 1 -4.4 0z" },
            { c: "mid", both: true, from: 1, d: "M39.4 18.6a2 2 0 0 1 4 0v4a2 2 0 0 1 -4 0z" },
            { c: "deep", both: true, from: 2, o: 0.7, d: "M5 47L16 49.4a1 1 0 0 1 -0.4 2L4.7 49a1 1 0 0 1 0.3 -2zM5.5 58.5L16.4 55a1 1 0 0 1 0.6 1.9L6.1 60.4a1 1 0 0 1 -0.6 -1.9z" }
        ],
        sprout: [
            { c: "mid", d: "M47.5 34C47.5 29 47.3 26 46 22.5L52 20.5C53 25 52.8 29 52.5 34z" },
            { c: "coat", to: "mid", y1: 4, y2: 34, d: "M50 25C49 10 64 0.5 90 4C89 22 70 34 50 25z" },
            { c: "coat", to: "mid", y1: 8, y2: 40, d: "M50 25C50 13 36 6 13 10C15 25 33 33 50 25z" },
            { c: "light", from: 1, o: 0.8, d: "M52 24C60 18 69 13 80 10C71 14.5 62 19 52.6 25zM48 25.8C40 20 33 16.6 23 14.4C31 18 39 21.2 47.5 26.6z" },
            { c: "mid", both: true, d: root.foot(13, 92) },
            { c: "mid", both: true, d: "M20 62C9 57 2 64 4 73C11 78 20 76 24 69z" },
            { c: "light", via: "coat", to: "shade", y1: 28, y2: 96, d: "M50 29C71 29 86 45 86 65C86 84 71 94 50 94C29 94 14 84 14 65C14 45 29 29 50 29z" },
            { c: "pale", o: 0.6, from: 1, d: "M33 84a17 8.5 0 1 0 34 0a17 8.5 0 1 0 -34 0z" },
            { c: "mid", from: 1, o: 0.7, d: "M48 38a2 2 0 1 0 4 0a2 2 0 1 0 -4 0zM40.5 42a1.6 1.6 0 1 0 3.2 0a1.6 1.6 0 1 0 -3.2 0zM56.3 42a1.6 1.6 0 1 0 3.2 0a1.6 1.6 0 1 0 -3.2 0z" }
        ],
        ember: [
            { c: "mid", both: true, d: root.foot(13, 92) },
            { c: "mid", both: true, d: "M20 66C10 60 3 66 4 75C11 81 20 79 24 73z" },
            { c: "light", via: "coat", to: "shade", y1: 2, y2: 96, d: "M50 94C27 94 13 81 13 62C13 50 19 42 23 32C24 29 27.5 29 28.5 32C29.5 36 31.5 38 35 40C34 25 42 11 55 4C58 2.5 60.5 4.5 60 7.5C58.5 18 65 25 73 34C82 43 87 51 87 62C87 81 73 94 50 94z" },
            { c: "white", to: "light", y1: 28, y2: 94, o: 0.7, d: "M50 91C33 91 23 81 23 67C23 56 31 51 37 45C43 39 46 34 48 27C53 33 55 38 60 43C67 50 77 55 77 67C77 81 67 91 50 91z" }
        ],
        sol: [
            { c: "mid", d: root.rays(50, 47, 31, 46, 42) },
            { c: "mid", both: true, d: "M34 72h8v18h-8z" },
            { c: "deep", both: true, d: root.foot(12, 90) },
            { c: "light", via: "coat", to: "shade", y1: 10, y2: 84, d: "M17 47a33 33 0 1 0 66 0a33 33 0 1 0 -66 0z" },
            { c: "white", o: 0.5, from: 1, d: "M36 70a14 7 0 1 0 28 0a14 7 0 1 0 -28 0z" }
        ],
        drift: [
            { c: "mid", both: true, d: "M31 80h12v11a6 6 0 0 1 -12 0z" },
            { c: "light", via: "coat", to: "shade", y1: 14, y2: 92, d: "M24 87C10 87 2 76 7 65C1 54 8 42 19 41C19 25 34 14 47 20C56 9 74 13 78 28C91 29 98 42 93 53C99 65 91 87 76 87z" },
            { c: "white", to: "light", y1: 30, y2: 90, d: "M50 32C65 32 75 42 75 55C75 69 65 78 50 78C35 78 25 69 25 55C25 42 35 32 50 32z" },
            { c: "light", to: "coat", y1: 22, y2: 48, d: "M27 43C28 31 40 26 48 31C56 24 72 29 73 43C67 47 61 45 58 41C53 46 45 46 41 41C38 46 32 47 27 43z" },
            { c: "mid", both: true, d: "M27 42C17 38 5 45 3 57C2 64 7 68 13 65C21 61 27 53 29 46C29.5 44 28.5 42.6 27 42z" }
        ]
    })
}
