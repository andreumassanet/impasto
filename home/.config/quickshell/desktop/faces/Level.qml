// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L E V E L                                                              │
// │   a level as a column or a beam, filled as far as it goes                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Dragged, turned with the wheel, and tapped on its icon. `row` lays it down.
Rectangle {
    id: root

    property var ink: DesktopService.inkFor(null)
    property string icon: ""
    property bool row: false
    property bool off: false
    property bool available: true
    // 0 to 1; `reading` is what is written.
    property real value: 0
    property string reading: ""
    property color fill: root.ink.fill
    property color on: root.ink.on

    signal moved(real value)
    signal tapped()

    readonly property real level: Math.max(0, Math.min(1, root.value))
    readonly property real length: root.row ? root.width : root.height
    readonly property bool covered: root.level * root.length > 52

    radius: Theme.radiusMedium
    color: root.ink.raised
    opacity: root.available ? 1 : Theme.disabled

    Rectangle {
        id: filled

        // The share moves and not the size, which is the widget's to change.
        property real share: root.level
        readonly property real extent: share > 0 ? Math.max(radius * 1.4, root.length * share) : 0

        anchors.bottom: parent.bottom
        width: root.row ? extent : parent.width
        height: root.row ? parent.height : extent
        radius: parent.radius
        color: root.off ? root.ink.lifted : root.fill

        Behavior on share { enabled: !drag.pressed; Move { duration: Theme.durationMedium } }
        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
    }

    Words {
        x: root.row ? parent.width - width - 16 : (parent.width - width) / 2
        y: root.row ? (parent.height - height) / 2 : 14
        visible: root.reading !== ""
        text: root.reading
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.DemiBold
        color: root.level > (root.row ? 0.96 : 0.86) && !root.off ? root.on : root.ink.text
    }

    MouseArea {
        id: drag

        function send(event: var): void {
            root.moved(Math.max(0, Math.min(1, root.row ? event.x / width : 1 - event.y / height)))
        }

        anchors.fill: parent
        enabled: root.available
        cursorShape: Qt.PointingHandCursor
        onPressed: event => send(event)
        onPositionChanged: event => send(event)
        // 5% a notch: a touchpad sends many small deltas.
        property real turned: 0
        onWheel: event => {
            turned += event.angleDelta.y
            const notches = Math.trunc(turned / 120)
            turned -= notches * 120
            if (notches !== 0)
                root.moved(Math.max(0, Math.min(1, root.level + notches * 0.05)))
        }
    }

    Icon {
        id: symbol

        x: root.row ? 16 : (parent.width - width) / 2
        y: root.row ? (parent.height - height) / 2 : parent.height - height - 16
        name: root.icon
        size: Theme.iconHuge
        active: true
        color: root.covered && !root.off ? root.on : root.ink.text

        MouseArea {
            anchors.fill: parent
            anchors.margins: -10
            cursorShape: Qt.PointingHandCursor
            onClicked: root.tapped()
        }
    }
}
