// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D E T A I L   H E R O                                                  │
// │   what a radio is doing · its switch, its name and its state             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../components"

// The card at the head of the Wi-Fi and Bluetooth pages, tinted while the
// radio is on. `action` is a word to press before the switch, or empty.
Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string detail: ""
    property string action: ""
    property bool on: false
    property bool available: true

    signal toggled()
    signal acted()

    implicitHeight: Theme.detailHero
    radius: Theme.radiusMedium
    color: root.on ? Theme.accentTint : Theme.surfaceIn(QsWindow.window)

    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

    RoundButton {
        id: badge

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 48
        iconSize: Theme.iconLarge
        icon: root.icon
        active: root.on
        available: root.available
        ground: Theme.surfaceHoverIn(QsWindow.window)
        onClicked: root.toggled()
    }

    Column {
        anchors.left: badge.right
        anchors.leftMargin: 14
        anchors.right: tail.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            textFormat: Text.PlainText
            text: root.title
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Text {
            width: parent.width
            textFormat: Text.PlainText
            text: root.detail
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.features: ({ "tnum": 1 })
            color: root.on ? Theme.accentInk : Theme.textMuted
        }
    }

    Row {
        id: tail

        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14

        TextAction {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.action !== ""
            text: root.action
            onClicked: root.acted()
        }

        ToggleSwitch {
            anchors.verticalCenter: parent.verticalCenter
            enabled: root.available
            checked: root.on
            onToggled: root.toggled()
        }
    }
}
