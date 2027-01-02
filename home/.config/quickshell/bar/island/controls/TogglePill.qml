// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T O G G L E   P I L L                                                  │
// │   a switch as a pill with its name under it · squarer while on           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../../theme"
import "../../../components"

// A pill where a tile has no room (`TogglesBlock`), its name under it. All of
// it switches it; the right button, or holding it, opens its page where there
// is one, which the levels and the battery open too.
Item {
    id: root

    property string icon: ""
    property string label: ""
    property bool active: false
    property bool available: true
    property bool expandable: false

    signal toggled()
    signal expanded()

    opacity: root.available ? 1 : Theme.disabled

    Rectangle {
        id: shape

        width: parent.width
        height: parent.height - name.height - 5
        // The way from round to square, so that being given a size moves nothing.
        property real squared: root.active ? 1 : 0

        radius: height / 2 + ((Theme.radiusMedium - 4) - height / 2) * squared
        color: root.active ? Theme.accentFill
            : mouse.containsMouse ? Theme.surfaceHoverIn(QsWindow.window) : Theme.surfaceIn(QsWindow.window)
        scale: mouse.pressed ? Theme.pressed : 1

        Behavior on squared { Move {} }
        Behavior on scale { Move { duration: Theme.durationMedium } }
        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

        Icon {
            anchors.centerIn: parent
            name: root.icon
            size: Theme.iconLarge
            active: root.active
            color: root.active ? Theme.accentOn : Theme.text
        }
    }

    Text {
        id: name

        anchors.bottom: parent.bottom
        width: parent.width
        height: Theme.fontSizeLabel + 5
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        textFormat: Text.PlainText
        text: root.label
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLabel
        font.weight: Font.Medium
        color: root.active ? Theme.text : Theme.textMuted

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: root.available
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.LeftButton)
                root.toggled()
            else if (root.expandable)
                root.expanded()
        }
        onPressAndHold: if (root.expandable) root.expanded()
    }
}
