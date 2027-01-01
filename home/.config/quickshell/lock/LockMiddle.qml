// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   M I D D L E                                                  │
// │   the time, and the words of the song beside it or under it              │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"
import "../components"

// What the lock says in the middle of the screen. Alone, the clock stands in
// the middle. With words to follow, a stacked clock moves to the left and
// keeps its size, with them at its right; an inline one goes up, smaller, with
// them under it, and so does a stacked one on a screen with no room to spare
// at its sides. The setting's preview draws the same.
Item {
    id: root

    // One pixel of a 1080-line screen, and the same for type.
    property real unit: 1
    property real type: root.unit

    // The room there is: nothing above the one, no words below the other.
    property real ceiling: 0
    property real floor: root.height

    property bool lined: false
    // Given `aside`, whether it is beside the clock.
    property Component words: null

    property alias style: clock.style
    property alias at: clock.at
    property alias shaded: clock.shaded
    readonly property alias figures: clock.figures
    readonly property alias item: loader.item

    readonly property bool aside: clock.stacked && root.width > 1.4 * root.height

    property real lyrical: root.lined ? 1 : 0

    Behavior on lyrical { Move { duration: 2 * Theme.durationMorph } }

    // What is behind, in this item's coordinates, and then in the figures':
    // the ground darkens under them.
    property rect ground: Qt.rect(0, 0, root.width, root.height)
    readonly property rect frame: Qt.rect(
        clock.width / 2 + (root.ground.x - clock.x - clock.width / 2) / clock.scale,
        (root.ground.y - clock.y) / clock.scale,
        root.ground.width / clock.scale, root.ground.height / clock.scale)

    LockClock {
        id: clock

        readonly property real small: clock.stacked ? 0.5 : 0.62
        // 0 in the middle, 1 under the island.
        readonly property real raised: root.aside ? 0 : root.lyrical
        readonly property real standing: Math.max(root.ceiling, root.height / 2 - clock.middle)

        unit: root.type
        x: root.width * (0.5 - (root.aside ? 0.21 * root.lyrical : 0)) - width / 2
        y: clock.standing + (root.ceiling - clock.standing) * clock.raised
        scale: 1 + (clock.small - 1) * clock.raised
        dateScale: 1 + (0.86 / clock.small - 1) * clock.raised
        transformOrigin: Item.Top
    }

    Loader {
        id: loader

        readonly property real under: root.ceiling + clock.foot * clock.small + 30 * root.unit
        // Beside the clock, as far under its middle as over it.
        readonly property real centre: clock.standing + clock.middle
        readonly property real reach: Math.min(loader.centre - root.ceiling, root.floor - loader.centre)
        readonly property real start: root.aside ? loader.centre - loader.reach : loader.under

        active: root.words !== null
        x: root.aside ? root.width * (0.49 + 0.04 * (1 - root.lyrical)) : (root.width - width) / 2
        y: loader.start
        width: root.aside ? root.width * 0.43 : Math.min(root.width * 0.86, 1200 * root.unit)
        height: root.aside ? 2 * loader.reach : root.floor - loader.start
        opacity: root.lyrical
        visible: opacity > 0 || !root.lined
        sourceComponent: root.words
    }
}
