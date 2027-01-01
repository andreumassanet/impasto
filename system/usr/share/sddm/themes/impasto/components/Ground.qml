// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G R O U N D                                                            │
// │   the boot's drop of paint, opened over the whole screen                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Effects

import "."

// Drawn by ground.frag, from nothing but a square of noise.
Item {
    id: root

    // 0 the drop the boot splash leaves, 1 the whole screen.
    property real open: 0

    // The drop's radius, 0 gone to 1 as the boot left it.
    property real size: 1

    // Whether the paint moves. Stopped, it slows to a halt and costs nothing.
    property bool moving: false

    // The clock's figures, and the screen as a rectangle in their own
    // coordinates: the ground darkens under them.
    property Item figures: null
    property rect frame: Qt.rect(0, 0, root.width, root.height)

    Image {
        id: noise

        visible: false
        smooth: false
        source: Qt.resolvedUrl("../grain.png")
    }

    // ── MOVEMENT ────────────────────────────────────────────────────────────

    // Radians round the loop: the splash's eight seconds while it is a drop,
    // and most of a minute once it is the ground.
    property real turn: 0
    property real pace: root.moving ? 1 : 0

    Behavior on pace { NumberAnimation { duration: 2500; easing.type: Easing.InOutSine } }

    FrameAnimation {
        running: root.pace > 0 && root.visible
        onTriggered: root.turn = (root.turn + Math.min(0.1, frameTime) * root.pace
            * 2 * Math.PI / (8 + 42 * root.open)) % (2 * Math.PI)
    }

    // ── FIGURES ─────────────────────────────────────────────────────────────

    // An eighth of the screen, so the blur reaches eight times as far.
    Item {
        id: wide

        width: Math.ceil(root.width / 8)
        height: Math.ceil(root.height / 8)
        visible: false
        layer.enabled: true
        layer.smooth: true

        ShaderEffectSource {
            id: tiny

            anchors.fill: parent
            visible: false
            sourceItem: root.figures
            sourceRect: root.frame
            textureSize: Qt.size(wide.width, wide.height)
        }

        MultiEffect {
            anchors.fill: parent
            source: tiny
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: Math.max(2, Math.round(root.height / 34))
        }
    }

    ShaderEffect {
        anchors.fill: parent

        readonly property real turn: root.turn
        readonly property real open: root.open
        readonly property real size: root.size
        readonly property real unit: Math.min(width / 1920, height / 1080) * Screen.devicePixelRatio
        readonly property size res: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        readonly property var grain: noise
        readonly property var wide: wide

        fragmentShader: Qt.resolvedUrl("../ground.frag.qsb")
    }
}
