// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S T A T   C A R D                                                      │
// │   a figure, its history and whatever detail belongs under it             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Widgets

import "../theme"

// A reading, large, over the shape of its last minutes, which runs to the
// card's own edges. Children go beside the figure, on the right.
ClippingRectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string reading: ""
    property string detail: ""
    property var series: []
    // A second line on the same axis, without a wash.
    property var against: []
    property real maximum: 1
    property color accent: Theme.accentInk

    default property alias extra: beside.data

    radius: Theme.radiusMedium
    color: Theme.surfaceIn(QsWindow.window)

    Sparkline {
        id: line

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: parent.height * 0.48
        values: root.series
        filled: true
        // One ceiling for the two lines, so they can be compared.
        maximum: root.maximum > 0 ? root.maximum
            : root.series.concat(root.against).reduce((most, value) => Math.max(most, value), 0)
        stroke: root.accent
    }

    Sparkline {
        anchors.fill: line
        visible: root.against.length > 1
        values: root.against
        filled: true
        wash: 0
        maximum: line.maximum
        stroke: Theme.textFaint
    }

    Icon {
        id: mark

        x: Theme.rowPadding
        y: 14
        name: root.icon
        size: Theme.iconLarge
        active: true
        color: root.accent
    }

    Text {
        id: name

        anchors.left: mark.right
        anchors.leftMargin: 8
        anchors.verticalCenter: mark.verticalCenter
        textFormat: Text.PlainText
        text: root.title
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.weight: Font.DemiBold
        color: Theme.textMuted
    }

    Text {
        anchors.left: name.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: Theme.rowPadding
        anchors.verticalCenter: mark.verticalCenter
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.detail
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.features: ({ "tnum": 1 })
        color: Theme.textFaint
    }

    Text {
        id: figure

        x: Theme.rowPadding
        y: 42
        textFormat: Text.PlainText
        text: root.reading
        font.family: Theme.fontDisplay
        font.pixelSize: Theme.fontSizeFigure
        font.weight: Font.DemiBold
        font.features: ({ "tnum": 1 })
        color: Theme.text
    }

    Item {
        id: beside

        anchors.left: figure.right
        anchors.leftMargin: 24
        anchors.right: parent.right
        anchors.rightMargin: Theme.rowPadding
        anchors.verticalCenter: figure.verticalCenter
        height: 30
    }
}
