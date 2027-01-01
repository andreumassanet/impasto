// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L I V E   G R O U N D                                                  │
// │   the picture behind the lock, moving · four ways                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Effects

import "../theme"

// A picture that fills the screen as the wallpaper does, brought to life by
// one of two styles, and put back as it was painted as `open` rises.
Item {
    id: root

    // The pictures; a new one is faded in over the last.
    property string source: ""

    // The width the pictures are decoded at; a preview needs far less.
    property int detail: 2752

    // "paint", stirred on a board, or "reeded", behind a pane of ribbed glass.
    property string style: "paint"

    // 0 the style whole, 1 the picture as it was painted.
    property real open: 0

    // 0 at rest, 1 awake: a little closer, a little lighter.
    property real awake: 0

    // Darkens it all, for lines of text over it.
    property real dim: 0

    // Whether it moves. Stopped, it slows to a halt and costs nothing.
    property bool moving: false

    // The clock's figures, and the screen as a rectangle in their own
    // coordinates: the ground darkens under them.
    property Item figures: null
    property rect frame: Qt.rect(0, 0, root.width, root.height)

    readonly property bool ready: (root.onSecond ? second : first).status === Image.Ready || root.swap > 0

    // Qt keeps a compiled shader by its address, so a changed one needs an
    // address it has not seen: raise `revision` with every change to
    // ground.frag.
    readonly property int revision: 2

    // ── PICTURES ────────────────────────────────────────────────────────────
    //
    // Two, turn about: the one not shown takes the new picture and is faded
    // in once it has loaded.

    property bool onSecond: false
    property real swap: 0

    onSourceChanged: root.take()
    Component.onCompleted: root.take()

    function take(): void {
        const shown = root.onSecond ? second : first
        if (root.source === "" || String(shown.source) === root.source)
            return
        if (String(shown.source) === "") {
            shown.source = root.source
            return
        }
        const next = root.onSecond ? first : second
        next.source = root.source
        root.settle(next)
    }

    function settle(image: Image): void {
        if (image.status !== Image.Ready || String(image.source) !== root.source)
            return
        root.onSecond = image === second
        root.swap = root.onSecond ? 1 : 0
    }

    Behavior on swap {
        NumberAnimation { duration: 2 * Theme.durationMorph; easing.type: Easing.InOutCubic }
    }

    component Picture: Image {
        anchors.fill: parent
        asynchronous: true
        mipmap: true
        cache: false
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: root.detail
        onStatusChanged: root.settle(this)
    }

    Item {
        id: canvas

        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true

        Picture { id: first }
        Picture { id: second; opacity: root.swap }
    }

    // ── MOVEMENT ────────────────────────────────────────────────────────────

    property real time: 40
    property real pace: root.moving ? 1 : 0

    Behavior on pace { NumberAnimation { duration: 2500; easing.type: Easing.InOutSine } }

    FrameAnimation {
        running: root.pace > 0 && root.visible
        onTriggered: root.time += Math.min(0.1, frameTime) * root.pace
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
        visible: root.ready

        readonly property real style: root.style === "reeded" ? 1 : 0
        readonly property real time: root.time
        readonly property real open: root.open
        readonly property real awake: root.awake
        readonly property real dim: root.dim
        readonly property size res: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        readonly property point lamp: Qt.point(0.3 + 0.18 * Math.sin(root.time * 0.23),
            0.22 + 0.1 * Math.cos(root.time * 0.31))
        readonly property var pic: canvas
        readonly property var wide: wide

        fragmentShader: `${Qt.resolvedUrl("ground.frag.qsb")}?r=${root.revision}`
    }
}
