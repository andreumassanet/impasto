// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   C O A T                                                        │
// │   a coat in the tones a pet is drawn in                                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"

// Every tone of a creature, worked out from the coat of its species: lights go
// towards white, shades keep their colour as they darken, and a yellow, which
// would darken into khaki, goes towards orange instead. The styles name a tone
// and never a colour.
QtObject {
    id: root

    property color coat: Theme.petDot

    readonly property color white: Theme.indicator
    readonly property color pale: root.lit(0.74)
    readonly property color light: root.lit(0.36)
    readonly property color shade: root.dim(1.25, 0.89)
    readonly property color mid: root.dim(1.5, 0.79)
    readonly property color deep: root.dim(1.75, 0.55)
    readonly property color ink: root.dim(1.7, 0.17)
    // Cheeks, tongue and the inside of an ear.
    readonly property color blush: Qt.colorEqual(root.coat, Theme.petEmber)
        ? root.dim(1.35, 0.92) : Theme.petEmber

    function lit(by: real): color {
        return Qt.rgba(root.coat.r + (1 - root.coat.r) * by,
            root.coat.g + (1 - root.coat.g) * by,
            root.coat.b + (1 - root.coat.b) * by, 1)
    }

    function dim(colour: real, value: real): color {
        const hue = Math.max(0, root.coat.hsvHue)
        const gold = Math.max(0, 1 - Math.abs(hue - 0.12) * 10)
        return Qt.hsva(hue - 0.03 * gold * (1 - value) * 4,
            Math.min(1, root.coat.hsvSaturation * colour * (1 + 0.4 * gold)),
            root.coat.hsvValue * (value + (1 - value) * 0.55 * gold * value), 1)
    }

    function tone(name: string): color {
        return root[name] ?? root.coat
    }

    function between(from: string, to: string): color {
        const a = root.tone(from)
        const b = root.tone(to)
        return Qt.rgba((a.r + b.r) / 2, (a.g + b.g) / 2, (a.b + b.b) / 2, 1)
    }
}
