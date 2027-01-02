// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S L I D E R   R O W                                                    │
// │   a level control · icon, track and reading                              │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"

// The whole tile is the track. The icon and the figure sit at its head, over
// the fill, so nothing is covered at any level; the icon mutes, and shows the
// level itself. What it opens is a tile joined to its end.
Item {
    id: root

    property string icon: ""
    property int value: 0
    property int from: 0
    property int to: 100

    // Whose level it is, before the figure, and a picture in the icon's place.
    property string label: ""
    property string picture: ""

    // What the reading is counted in.
    property string unit: "%"
    property bool available: true
    property bool dimmed: false
    property bool expandable: false
    // The mark is a button, `iconClicked`; otherwise it is part of the track.
    property bool iconActs: false
    // Read in place of the figure while dimmed: "Muted".
    property string dimmedText: ""

    readonly property real position: (Math.max(root.from, Math.min(root.to, root.value)) - root.from)
        / Math.max(1, root.to - root.from)
    readonly property color ink: root.dimmed ? Theme.textMuted : Theme.accentOn

    signal moved(int value)
    signal iconClicked()
    signal expandClicked()

    implicitHeight: 48
    opacity: root.available ? 1 : Theme.disabled

    Rectangle {
        id: track

        width: root.width - (root.expandable ? more.width + Theme.joinGap : 0)
        height: parent.height
        radius: Theme.radiusMedium
        topRightRadius: root.expandable ? Theme.radiusJoin : radius
        bottomRightRadius: topRightRadius
        color: Theme.surfaceIn(QsWindow.window)

        Rectangle {
            id: fill

            // Square-ended while short of the end, the tile's own corner at it.
            readonly property real tip: Math.max(8, track.topRightRadius - (track.width - width))
            // The share moves and not the width, which grows with the panel.
            property real share: root.position

            width: Math.max(42, track.width * share)
            height: parent.height
            radius: track.radius
            topRightRadius: tip
            bottomRightRadius: tip
            color: root.dimmed ? Theme.surfaceHoverIn(QsWindow.window) : Theme.accentFill

            Behavior on share { enabled: !drag.pressed; Fade {} }
            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: drag.pressed ? 26 : 18
                radius: width / 2
                color: Theme.accentOn
                opacity: root.dimmed || fill.width < reading.x + reading.width + 22 ? 0 : 0.9

                Behavior on height { Fade { duration: Theme.durationFast } }
                Behavior on opacity { Fade { duration: Theme.durationFast } }
            }
        }

        Icon {
            id: mark

            anchors.verticalCenter: parent.verticalCenter
            x: 14
            visible: !face.visible
            name: root.icon
            size: Theme.iconMedium
            active: !root.dimmed
            color: root.ink

            Binding on level { when: mark.live; value: root.position }
        }

        Image {
            id: face

            anchors.verticalCenter: parent.verticalCenter
            x: 12
            width: 24
            height: 24
            visible: root.picture !== "" && status === Image.Ready
            source: root.picture
            sourceSize: Qt.size(48, 48)
            asynchronous: true
            opacity: root.dimmed ? Theme.disabled : 1
        }

        Row {
            id: reading

            x: 46
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Text {
                visible: text !== ""
                width: Math.min(implicitWidth, track.width - 130)
                textFormat: Text.PlainText
                text: root.label
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: root.ink
            }

            Text {
                textFormat: Text.PlainText
                text: root.dimmed && root.dimmedText !== "" ? root.dimmedText : `${root.value}${root.unit}`
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: root.label === "" ? Font.DemiBold : Font.Medium
                font.features: ({ "tnum": 1 })
                color: root.ink
                opacity: root.label === "" ? 1 : 0.8
            }
        }

        MouseArea {
            id: drag

            function reach(x: real): void {
                const at = Math.max(0, Math.min(1, x / track.width))
                root.moved(Math.round(root.from + at * (root.to - root.from)))
            }

            anchors.fill: parent
            enabled: root.available
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            property bool onIcon: false

            onPressed: event => {
                onIcon = root.iconActs && event.x < 42
                if (!onIcon)
                    reach(event.x)
            }
            onPositionChanged: event => {
                if (Math.abs(event.x - 21) > 24)
                    onIcon = false
                if (!onIcon)
                    reach(event.x)
            }
            onReleased: if (onIcon) root.iconClicked()
        }
    }

    Rectangle {
        id: more

        visible: root.expandable
        anchors.right: parent.right
        width: root.height
        height: root.height
        radius: Theme.radiusMedium
        topLeftRadius: Theme.radiusJoin
        bottomLeftRadius: Theme.radiusJoin
        color: opener.containsMouse ? Theme.surfaceHoverIn(QsWindow.window) : Theme.surfaceIn(QsWindow.window)

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

        Icon {
            anchors.centerIn: parent
            name: "right"
            size: Theme.iconSmall
            color: Theme.textMuted
        }

        MouseArea {
            id: opener

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expandClicked()
        }
    }
}
