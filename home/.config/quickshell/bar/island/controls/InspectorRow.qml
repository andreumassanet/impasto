// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I N S P E C T O R   R O W                                              │
// │   one entry of a list being chosen · ticked, and moved along it          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../../theme"
import "../../../components"

// A line of the block inspector's list. `at` is its place among the `count`
// that are on, or -1; the arrows move it along.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property int at: -1
    property int count: 0
    readonly property bool on: root.at >= 0

    signal toggled()
    signal nudged(int delta)

    implicitHeight: 32
    radius: Theme.radiusSmall
    color: hover.hovered ? Theme.islandSurfaceHover : Qt.alpha(Theme.islandSurfaceHover, 0)

    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }

    TapHandler {
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: root.toggled()
    }

    Tick {
        id: tick

        x: 6
        anchors.verticalCenter: parent.verticalCenter
        size: 18
        checked: root.on
        onToggled: root.toggled()
    }

    Icon {
        id: mark

        anchors.left: tick.right
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        size: Theme.iconSmall
        active: root.on
        color: root.on ? Theme.accentInk : Theme.textMuted
    }

    Text {
        anchors.left: mark.right
        anchors.leftMargin: 9
        anchors.right: arrows.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.label
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.weight: Font.Medium
        color: root.on ? Theme.text : Theme.textMuted
    }

    Row {
        id: arrows

        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        width: root.on ? implicitWidth : 0
        visible: root.on

        Repeater {
            model: [{ icon: "up", delta: -1 }, { icon: "down", delta: 1 }]

            Item {
                id: arrow

                required property var modelData

                readonly property bool usable: arrow.modelData.delta < 0
                    ? root.at > 0 : root.at < root.count - 1

                width: 26
                height: 28

                Icon {
                    anchors.centerIn: parent
                    name: arrow.modelData.icon
                    size: 14
                    color: arrowHover.hovered && arrow.usable ? Theme.text : Theme.textMuted
                    opacity: arrow.usable ? 1 : Theme.disabled
                }

                HoverHandler { id: arrowHover }

                // Always takes the press, so a tap never falls through to the
                // line and takes it off.
                TapHandler {
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: if (arrow.usable) root.nudged(arrow.modelData.delta)
                }
            }
        }
    }
}
