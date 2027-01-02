// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   Q U I C K   T I L E                                                    │
// │   a control centre toggle · icon, name and current state                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// A toggle that states what it is doing ("Bluetooth · WH-1000XM4", not
// "On"): its button paints in and the tile takes the accent's tint.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property string detail: ""
    property bool active: false
    property bool available: true

    // Tiles with a detail view get a chevron, and open it from anywhere on
    // the tile but the button, which is what toggles.
    property bool expandable: false

    signal toggled()
    signal expanded()

    radius: Theme.radiusMedium
    opacity: root.available ? 1 : Theme.disabled
    color: root.active ? Theme.accentTint
        : mouse.containsMouse ? Theme.surfaceHoverIn(QsWindow.window) : Theme.surfaceIn(QsWindow.window)

    Behavior on color { ColorAnimation { duration: Theme.durationFast } }
    Behavior on opacity { Fade {} }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.available
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expandable ? root.expanded() : root.toggled()
    }

    RoundButton {
        id: badge

        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        size: Theme.controlHeight
        icon: root.icon
        active: root.active
        ground: Theme.surfaceHoverIn(QsWindow.window)
        onClicked: if (root.available) root.toggled()
    }

    Column {
        anchors.left: badge.right
        anchors.leftMargin: 11
        anchors.right: parent.right
        anchors.rightMargin: chevron.visible ? 30 : 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            textFormat: Text.PlainText
            text: root.label
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Text {
            width: parent.width
            visible: text !== ""
            textFormat: Text.PlainText
            text: root.detail
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabel
            color: root.active ? Theme.accentInk : Theme.textMuted
        }
    }

    // Only where the words leave it room; the tile opens the same without.
    Icon {
        id: chevron

        visible: root.expandable && root.width >= 190
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        name: "right"
        size: Theme.iconSmall
        color: root.active ? Theme.accentInk : Theme.textMuted
    }
}
