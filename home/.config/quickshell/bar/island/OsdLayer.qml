// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   O S D   L A Y E R                                                      │
// │   transient events · icon, level bar and reading                         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../components"

// One layer for every ephemeral event: its icon, its level where it has one,
// and its reading. The icon draws the level too, so a volume going up fills
// its waves. In the one-capsule style it is `slim`, a capsule tall.
Item {
    id: root

    property string icon: ""
    property string label: ""
    property real progress: -1
    property bool slim: false

    readonly property bool hasLevel: root.progress >= 0
    readonly property int inset: root.slim ? 14 : 22
    readonly property int gap: root.slim ? 12 : 16

    Icon {
        id: mark

        x: root.hasLevel ? root.inset : (root.width - width - 12 - reading.width) / 2
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        size: root.slim ? Theme.iconBar : 24
        active: true
        color: Theme.indicator

        Binding on level {
            when: root.hasLevel
            value: Math.max(0, Math.min(1, root.progress))
        }
    }

    Rectangle {
        anchors.left: mark.right
        anchors.leftMargin: root.gap
        anchors.right: reading.left
        anchors.rightMargin: root.gap
        anchors.verticalCenter: parent.verticalCenter
        visible: root.hasLevel
        height: root.slim ? 6 : 10
        radius: height / 2
        color: Theme.surfaceRaisedIn(QsWindow.window)

        Rectangle {
            // The share moves and not the width, which grows with the island.
            property real share: Math.min(1, Math.max(0, root.progress))

            width: Math.max(parent.height, parent.width * share)
            height: parent.height
            radius: height / 2
            color: Theme.indicator

            Behavior on share { Move { duration: Theme.durationFast } }
        }
    }

    Text {
        id: reading

        // Room for three digits, so the bar holds still; some readings are
        // words (a picked colour, a new best).
        x: root.hasLevel ? root.width - width - root.inset : mark.x + mark.width + 12
        anchors.verticalCenter: parent.verticalCenter
        width: root.hasLevel ? Math.max(root.slim ? 36 : 44, implicitWidth)
            : Math.min(implicitWidth, root.width - mark.width - 12 - 2 * root.inset)
        horizontalAlignment: root.hasLevel ? Text.AlignRight : Text.AlignLeft
        textFormat: Text.PlainText
        text: root.label
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: root.slim ? Theme.fontSizeSmall : Theme.fontSizeMedium
        font.weight: Font.DemiBold
        font.features: ({ "tnum": 1 })
        color: Theme.indicator
    }
}
