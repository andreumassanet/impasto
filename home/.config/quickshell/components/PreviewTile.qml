// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P R E V I E W   T I L E                                                │
// │   settings option shown as a preview                                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

import "../theme"

// An option shown as a live miniature of the real thing (a chip, the clock in
// the offered format) and its caption: under it, or beside it when it is a
// pictogram (`beside`). Built from the same components as the shell, so it
// follows the palette and cannot go stale the way a screenshot would.
Rectangle {
    id: root

    property bool selected: false
    property string caption: ""
    property bool beside: false
    // Fixed stage height so tiles in a row line up.
    property int stageHeight: root.beside ? 36 : 62

    default property alias stage: stage.data

    signal picked()

    // For previews that react to hover.
    readonly property alias hovered: mouse.containsMouse
    // What a pictogram in it is drawn in.
    readonly property color ink: root.selected ? Theme.accentInk : Theme.textMuted

    readonly property int inset: root.beside ? 14 : 6

    implicitWidth: 128
    implicitHeight: root.beside ? root.stageHeight + 2 * root.inset : root.stageHeight + root.inset + 32
    // Share a row's width evenly.
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    radius: Theme.radiusMedium
    color: root.selected ? Theme.accentTint
        : mouse.containsMouse ? Theme.surfaceHoverIn(QsWindow.window) : Theme.surfaceIn(QsWindow.window)
    scale: mouse.pressed ? 0.98 : 1

    Behavior on color { ColorAnimation { duration: Theme.durationFast } }
    Behavior on scale { Move { duration: Theme.durationMedium } }

    ClippingRectangle {
        id: stage

        x: root.inset
        y: root.inset
        width: root.beside ? 58 : root.width - 2 * root.inset
        height: root.stageHeight
        radius: root.beside ? 9 : Theme.radiusMedium - root.inset
        color: !root.beside ? "transparent" : root.selected ? Theme.accentTintHigh
            : Theme.surfaceHoverIn(QsWindow.window)

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
    }

    Text {
        x: root.beside ? stage.x + stage.width + 14 : 6
        width: root.width - x - (root.beside ? 10 : 6)
        y: root.beside ? (root.height - height) / 2
            : stage.y + stage.height + (root.height - stage.y - stage.height - height) / 2
        horizontalAlignment: root.beside ? Text.AlignLeft : Text.AlignHCenter
        textFormat: Text.PlainText
        text: root.caption
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: root.beside ? Theme.fontSizeRegular : Theme.fontSizeSmall
        font.weight: root.selected ? Font.DemiBold : Font.Medium
        color: root.selected ? Theme.accentInk : root.beside ? Theme.text : Theme.textMuted
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked()
    }
}
