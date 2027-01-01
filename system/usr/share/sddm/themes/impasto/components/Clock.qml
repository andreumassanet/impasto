// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C L O C K                                                              │
// │   the date, and the time under it on one line                            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Effects

import "."

// The lock screen's clock, to the same numbers.
Item {
    id: root

    // "inline" or "stacked".
    property string style: "inline"

    property date now: new Date()

    // One pixel of a 1080-line screen.
    property real unit: 1

    readonly property bool stacked: root.style === "stacked"

    readonly property int dateSize: Math.round(30 * root.unit)
    readonly property int size: Math.round((root.stacked ? 330 : 340) * root.unit)

    // Inter's figures stand 0.727 of the size over the baseline, and the line
    // starts 0.242 above them.
    readonly property real figure: 0.727
    readonly property real leading: 0.242

    readonly property int gap: Math.round(38 * root.unit)
    readonly property int stackedGap: Math.round(26 * root.unit)

    // The top of the figures and their foot, from the top.
    readonly property real head: day.height + root.gap
    readonly property real foot: root.head + root.size * root.figure
        + (root.stacked ? root.size * root.figure + root.stackedGap : 0)
    // The middle of the figures, which is what stands in the middle.
    readonly property real middle: (root.head + root.foot) / 2

    readonly property alias figures: figures

    readonly property string time: Qt.formatDateTime(root.now, "HH:mm")
    readonly property var parts: root.time.split(":")

    implicitWidth: Math.max(day.implicitWidth, root.stacked
        ? Math.max(high.implicitWidth, low.implicitWidth) : line.implicitWidth)
    implicitHeight: root.foot

    Text {
        id: day

        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDateTime(root.now, "dddd, d MMMM")
        font.family: Theme.fontDisplay
        font.pixelSize: root.dateSize
        font.weight: Font.DemiBold
        color: Theme.text

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 0.8
            shadowOpacity: 0.5
            shadowVerticalOffset: 1
            shadowColor: Theme.island
        }
    }

    // Shown and hidden by opacity: a change of `visible` never reaches a
    // texture taken of a hidden item.
    Item {
        id: figures

        anchors.fill: parent

        Figures {
            id: line

            size: root.size
            y: root.head - Math.round(root.size * root.leading)
            opacity: root.stacked ? 0 : 1
            text: root.time
        }

        Figures {
            id: high

            size: root.size
            y: root.head - Math.round(root.size * root.leading)
            opacity: root.stacked ? 1 : 0
            text: root.parts[0] ?? ""
        }

        Figures {
            id: low

            size: root.size
            y: high.y + Math.round(root.size * root.figure) + root.stackedGap
            opacity: root.stacked ? 1 : 0
            text: root.parts.slice(1).join(":")
        }
    }
}
