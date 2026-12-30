// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D I A L                                                                │
// │   a clock's face with its hands                                          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"

// Sixty marks, two hands and, when asked, a second hand. `numerals` writes
// the four quarters; `plain` keeps only the twelve hours, for a small one.
Item {
    id: root

    property var ink: DesktopService.inkFor(null)
    property date now: new Date()
    property bool seconds: false
    property bool numerals: false
    property bool plain: false

    readonly property real unit: root.width / 172
    readonly property real minute: root.now.getMinutes() + (root.seconds ? root.now.getSeconds() / 60 : 0)

    height: root.width

    Repeater {
        model: root.plain ? 12 : 60

        Item {
            id: mark

            required property int index

            readonly property bool major: root.plain || mark.index % 5 === 0
            readonly property bool numbered: root.numerals && !root.plain && mark.index % 15 === 0

            anchors.fill: parent
            visible: !mark.numbered
            rotation: mark.index * (root.plain ? 30 : 6)

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.plain ? Math.max(1.5, 5 * root.unit)
                    : Math.max(1, (mark.major ? 3 : 1.5) * Math.min(1.6, root.unit))
                height: root.plain ? Math.max(3, 14 * root.unit) : (mark.major ? 10 : 6) * root.unit
                radius: width / 2
                color: mark.major ? root.ink.muted : root.ink.lifted
                antialiasing: true
            }
        }
    }

    Repeater {
        model: root.numerals ? [12, 3, 6, 9] : []

        Reading {
            required property int modelData
            required property int index

            readonly property real angle: index * Math.PI / 2
            readonly property real reach: root.width / 2 - 12 * root.unit

            x: root.width / 2 + Math.sin(angle) * reach - width / 2
            y: root.height / 2 - Math.cos(angle) * reach - height / 2
            size: Math.round(17 * root.unit)
            text: `${modelData}`
            color: root.ink.text
        }
    }

    component Hand: Item {
        id: hand

        property real angle: 0
        property real reach: 40
        property real thickness: 8
        property color color: root.ink.text

        anchors.centerIn: parent
        rotation: hand.angle

        Rectangle {
            x: -hand.thickness / 2 * root.unit
            y: -hand.reach * root.unit
            width: hand.thickness * root.unit
            height: hand.reach * root.unit + width / 2
            radius: width / 2
            color: hand.color
            antialiasing: true
        }
    }

    Hand {
        angle: (root.now.getHours() % 12) * 30 + root.minute / 2
        reach: root.plain ? 40 : 44
        thickness: root.plain ? 12 : 8
    }

    Hand {
        angle: root.minute * 6
        reach: root.plain ? 62 : 66
        thickness: root.plain ? 12 : 8
        color: root.plain ? root.ink.accent : root.ink.text
    }

    Hand {
        visible: root.seconds && !root.plain
        angle: root.now.getSeconds() * 6
        reach: 72
        thickness: 2.5
        color: root.ink.accent
    }

    Rectangle {
        anchors.centerIn: parent
        visible: !root.plain
        width: 17 * root.unit
        height: width
        radius: width / 2
        color: root.ink.accent

        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.36
            height: width
            radius: width / 2
            color: root.ink.ground
        }
    }
}
