// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B A R   P R E V I E W                                                  │
// │   the bar's style, drawn small                                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// A pictogram of a screen's top edge with the bar on it: whether the island
// touches the edge, where the sides sit, and whether it is one capsule. Fills
// the tile it is in, whose own ground is the screen, and is drawn in one ink.
Item {
    id: root

    property bool attached: false

    // One of `SettingsService.barStyles`.
    property string barStyle: "grouped"
    property color ink: Theme.textMuted

    readonly property bool bezel: root.barStyle === "bezel"
    readonly property bool unified: root.barStyle === "island"
    // The bezel's island is always cut into the edge.
    readonly property bool cut: root.attached || root.bezel

    anchors.fill: parent

    Rectangle {
        visible: root.bezel
        width: parent.width
        height: 7
        color: root.ink
    }

    // The island.
    Rectangle {
        id: island

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.cut ? 0 : 5
        width: root.unified ? 40 : 16
        height: root.bezel ? 12 : root.cut ? 10 : 7
        radius: Math.min(5, height / 2)
        topLeftRadius: root.cut ? 0 : radius
        topRightRadius: root.cut ? 0 : radius
        color: root.ink

        Behavior on y { Move {} }
        Behavior on height { Move {} }
    }

    // The two sides: against the island when grouped, at the edges when
    // spread.
    Repeater {
        model: root.unified || root.bezel ? 0 : 2

        Rectangle {
            required property int index

            readonly property int away: root.barStyle === "spread" ? 5 : 10

            x: index === 0 ? away : root.width - away - width
            y: 5
            width: 9
            height: 5
            radius: height / 2
            color: root.ink
        }
    }
}
