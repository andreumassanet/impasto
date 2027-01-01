// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I S L A N D   M O T I O N   P R E V I E W                              │
// │   the island opening and closing, at one preset's pace                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// The island morphing between its resting capsule and a panel, using the
// motion preset being previewed, while `playing`; otherwise at rest.
Item {
    id: root

    // A row from `Theme.motionPresets`.
    property var preset: null
    property bool playing: false
    property color ink: Theme.textMuted

    readonly property real pace: root.preset ? root.preset.scale / 100 : 1
    readonly property bool still: root.pace === 0

    implicitWidth: 92
    implicitHeight: 44

    Rectangle {
        id: isle

        property bool open: false

        x: (parent.width - width) / 2
        width: isle.open ? parent.width - 8 : 46
        height: isle.open ? parent.height - 6 : 14
        radius: isle.open ? Theme.radiusSmall : 7
        topLeftRadius: 0
        topRightRadius: 0
        color: root.ink

        Behavior on width {
            enabled: !root.still
            Morph {}
        }

        Behavior on height {
            enabled: !root.still
            Morph {}
        }

        Timer {
            interval: 1000
            running: root.playing
            repeat: true
            triggeredOnStart: true
            onTriggered: isle.open = !isle.open
            onRunningChanged: if (!running) isle.open = false
        }
    }

    component Morph: NumberAnimation {
        duration: 380 * root.pace
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.moveCurves[root.preset?.curve] ?? Theme.moveCurves.OutCubic
    }
}
