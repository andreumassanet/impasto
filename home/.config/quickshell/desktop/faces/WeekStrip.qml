// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W E E K   S T R I P                                                    │
// │   the seven days round today                                             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"

// Monday first. A day with something on it wears a dot, and pressed asks for
// its list.
Row {
    id: root

    property var ink: DesktopService.inkFor(null)
    property date today: new Date()
    property bool pickable: true

    signal picked(string day)

    Repeater {
        model: 7

        Item {
            id: day

            required property int index

            readonly property date date: new Date(root.today.getFullYear(), root.today.getMonth(),
                root.today.getDate() - (root.today.getDay() + 6) % 7 + day.index)
            readonly property bool current: day.date.getDate() === root.today.getDate()
            readonly property string key: TasksService.dayKey(day.date)
            readonly property bool marked: TasksService.countOn(day.key) > 0
                || AgendaService.on(day.key).length > 0

            width: root.width / 7
            height: root.height

            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: 2
                anchors.rightMargin: 2
                radius: Math.min(width / 2, Theme.radiusMedium)
                color: day.current ? root.ink.fill : root.ink.raised
            }

            Words {
                y: Math.round(parent.height * 0.14)
                anchors.horizontalCenter: parent.horizontalCenter
                text: Tr.initial(day.date)
                font.pixelSize: Theme.fontSizeLabel
                color: day.current ? root.ink.on : root.ink.muted
            }

            Words {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: Math.round(parent.height * 0.1)
                text: `${day.date.getDate()}`
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                color: day.current ? root.ink.on : root.ink.text
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round(parent.height * 0.86) - 2
                visible: day.marked
                width: 5
                height: 5
                radius: 2.5
                color: day.current ? root.ink.on : root.ink.accent
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.pickable && day.marked
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(day.key)
            }
        }
    }
}
