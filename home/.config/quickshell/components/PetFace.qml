// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   F A C E                                                        │
// │   one creature, drawn · the style the setting names                      │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"
import "../services"
import "./pets"

// One pet, drawn in one of the four styles. The record and mood are
// properties rather than read from PetService because the shelf and settings
// draw the whole family at once.
//
// An egg until it hatches, a star pinned on at level fifteen. What it does is
// timed here, so every style shares one clock: `lively` blinks and reacts, a
// hop when it is played with and a mouthful when it is fed, and `bobs` is the
// idle life of a pet that is the thing looked at.
Item {
    id: root

    property var record: PetService.pet
    property string mood: PetService.mood
    property real size: 40
    property bool lively: false
    property bool bobs: false

    // One of `PetService.styles`. A property rather than a read of the
    // setting, so the settings tiles can draw all four at once.
    property string style: SettingsService.petStyle

    readonly property bool egg: !(root.record && root.record.hatchedAt > 0)
    readonly property int level: (root.record && root.record.level) ?? 1
    readonly property bool starred: !root.egg && root.level >= 15
    readonly property bool asleep: root.mood === "asleep"
    readonly property var kind: PetService.speciesOf(root.record)

    readonly property color coat: ({
        dot: Theme.petDot,
        sprout: Theme.petSprout,
        ember: Theme.petEmber,
        sol: Theme.petSol,
        drift: Theme.petDrift
    })[root.kind.id] ?? Theme.petDot

    // 1 open, 0 shut.
    property real blink: 1
    // 0 shut, 1 a mouthful.
    property real chew: 0
    // Off the ground, and pressed into it, in shares of the size.
    property real lift: 0
    property real squash: 0

    implicitWidth: root.size
    implicitHeight: root.size
    width: root.size
    height: root.size

    transform: [
        Scale {
            origin.x: root.size / 2
            origin.y: root.size * 0.94
            xScale: 1 + root.squash
            yScale: 1 - root.squash
        },
        Translate { y: -root.lift * root.size }
    ]

    // ── MOTION ──────────────────────────────────────────────────────────────

    // These timings are part of the character, not motion tokens.
    SequentialAnimation {
        running: root.visible && root.lively && Theme.lively && !root.asleep && !root.egg
        loops: Animation.Infinite
        // Stopped mid-blink, the eyes would stay half shut.
        onRunningChanged: if (!running) root.blink = 1

        PauseAnimation { duration: 2800 }
        NumberAnimation { target: root; property: "blink"; to: 0.15; duration: 70 }
        NumberAnimation { target: root; property: "blink"; to: 1; duration: 110 }
    }

    SequentialAnimation {
        running: root.visible && root.bobs && Theme.lively && !root.asleep && !hop.running
        loops: Animation.Infinite

        NumberAnimation { target: root; property: "lift"; to: 0.03; duration: 1400; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "lift"; to: 0; duration: 1400; easing.type: Easing.InOutSine }
    }

    // Asleep it only breathes.
    SequentialAnimation {
        running: root.visible && root.bobs && Theme.lively && root.asleep && !root.egg
        loops: Animation.Infinite
        onRunningChanged: if (!running) root.squash = 0

        NumberAnimation { target: root; property: "squash"; to: 0.025; duration: 1900; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "squash"; to: 0; duration: 1900; easing.type: Easing.InOutSine }
    }

    SequentialAnimation {
        id: hop

        NumberAnimation { target: root; property: "squash"; to: 0.08; duration: 70 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "squash"; to: -0.05; duration: 130; easing.type: Easing.OutQuad }
            NumberAnimation { target: root; property: "lift"; to: 0.13; duration: 130; easing.type: Easing.OutQuad }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "squash"; to: 0; duration: 190 }
            NumberAnimation { target: root; property: "lift"; to: 0; duration: 190; easing.type: Easing.OutBounce }
        }
    }

    SequentialAnimation {
        id: munch

        loops: 4
        onStopped: {
            root.chew = 0
            root.squash = 0
        }

        ParallelAnimation {
            NumberAnimation { target: root; property: "chew"; to: 1; duration: 110 }
            NumberAnimation { target: root; property: "squash"; to: 0; duration: 110 }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "chew"; to: 0.05; duration: 130 }
            NumberAnimation { target: root; property: "squash"; to: 0.03; duration: 130 }
        }
    }

    // Out of the egg.
    onEggChanged: if (!root.egg && root.lively) hop.restart()

    Connections {
        target: PetService
        enabled: root.lively

        function onFed(): void { munch.restart() }
        function onPlayed(): void { hop.restart() }
        function onCelebrated(level: int): void { hop.restart() }
        function onBrought(index: int): void { hop.restart() }
    }

    // ── DRAWING ─────────────────────────────────────────────────────────────

    readonly property var styles: ({
        plush: plush,
        pixel: pixel,
        paper: paper,
        creature: creature
    })

    Loader {
        anchors.fill: parent
        sourceComponent: root.styles[root.style] ?? creature
    }

    Component {
        id: plush

        PetPlush {
            kind: root.kind; coat: root.coat; size: root.size
            mood: root.mood; egg: root.egg; starred: root.starred
            blink: root.blink; chew: root.chew
        }
    }

    Component {
        id: pixel

        PetPixel {
            kind: root.kind; coat: root.coat; size: root.size
            mood: root.mood; egg: root.egg; starred: root.starred
            blink: root.blink; chew: root.chew
        }
    }

    Component {
        id: paper

        PetPaper {
            kind: root.kind; coat: root.coat; size: root.size
            mood: root.mood; egg: root.egg; starred: root.starred
            blink: root.blink; chew: root.chew
        }
    }

    Component {
        id: creature

        PetCreature {
            kind: root.kind; coat: root.coat; size: root.size
            mood: root.mood; egg: root.egg; starred: root.starred
            blink: root.blink; chew: root.chew
        }
    }

    Text {
        visible: root.asleep && !root.egg && root.lively
        anchors.left: parent.right
        anchors.leftMargin: -root.size * 0.12
        anchors.top: parent.top
        anchors.topMargin: -root.size * 0.04
        text: "z"
        font.family: Theme.fontFamily
        font.weight: Font.DemiBold
        font.pixelSize: Math.round(root.size * 0.24)
        color: Theme.textMuted
    }
}
