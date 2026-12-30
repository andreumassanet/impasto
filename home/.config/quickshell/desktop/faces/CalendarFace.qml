// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C A L E N D A R   F A C E                                              │
// │   the month, one day, or the week · with what is due                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// A day with something on it wears a dot, and pressed turns the widget into
// that day's list. The month comes back through the arrow or when the pointer
// leaves, so it never stays on a stale day.
WidgetFace {
    id: root

    readonly property date today: clock.date
    property string picked: ""

    Component.onCompleted: AgendaService.subscribe()
    Component.onDestruction: AgendaService.release()

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    HoverHandler {
        onHoveredChanged: {
            if (!hovered)
                root.picked = ""
        }
    }

    readonly property string dueLine: {
        const events = AgendaService.on(TasksService.todayKey).length
        const due = TasksService.countOn(TasksService.todayKey)
        const parts = []
        if (events > 0)
            parts.push(events === 1 ? Tr.t("1 event") : Tr.t("%1 events").arg(events))
        if (due > 0)
            parts.push(Tr.t("%1 of %2 to do").arg(TasksService.pendingOn(TasksService.todayKey)).arg(due))
        return parts.length > 0 ? parts.join(" · ") : Tr.t("Nothing due today")
    }

    Loader {
        anchors.fill: parent
        opacity: root.picked === "" ? 1 : 0
        visible: opacity > 0
        sourceComponent: root.variant === "week" ? week : root.variant === "day" ? day : month

        Behavior on opacity { Fade { duration: Theme.durationFast } }
    }

    DayTasks {
        anchors.fill: parent
        day: root.picked
        ink: root.ink
        opacity: root.picked !== "" ? 1 : 0
        visible: opacity > 0
        onBack: root.picked = ""

        Behavior on opacity { Fade { duration: Theme.durationFast } }
    }

    component Month: Item {
        id: sheet

        property bool lettered: true
        readonly property var cells: {
            const year = root.today.getFullYear()
            const index = root.today.getMonth()
            const list = new Array((new Date(year, index, 1).getDay() + 6) % 7).fill(0)
            const total = new Date(year, index + 1, 0).getDate()
            for (let date = 1; date <= total; date++)
                list.push(date)
            return list
        }
        readonly property int lines: Math.ceil(sheet.cells.length / 7)
        readonly property int head: sheet.lettered ? 22 : 0
        readonly property real across: sheet.width / 7
        readonly property real down: (sheet.height - sheet.head) / sheet.lines
        readonly property int type: sheet.down < 24 ? Theme.fontSizeLabel
            : sheet.down > 38 ? Theme.fontSizeRegular : Theme.fontSizeSmall

        Repeater {
            model: sheet.lettered ? Tr.t("M T W T F S S").split(" ") : []

            Words {
                required property string modelData
                required property int index

                x: index * sheet.across
                width: sheet.across
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                font.pixelSize: Theme.fontSizeLabel
                color: root.ink.faint
            }
        }

        Repeater {
            model: sheet.cells

            Item {
                id: cell

                required property int modelData
                required property int index

                readonly property bool now: cell.modelData === root.today.getDate()
                readonly property string key: cell.modelData === 0 ? "" : TasksService.dayKey(
                    new Date(root.today.getFullYear(), root.today.getMonth(), cell.modelData))
                readonly property int tasks: cell.key !== "" ? TasksService.countOn(cell.key) : 0
                readonly property bool ahead: cell.key !== "" && (AgendaService.on(cell.key).length > 0
                    || TasksService.pendingOn(cell.key) > 0)
                readonly property bool marked: cell.tasks > 0 || cell.ahead
                // Still to come, or late.
                readonly property bool live: cell.modelData >= root.today.getDate()
                    || cell.key !== "" && TasksService.pendingOn(cell.key) > 0

                x: cell.index % 7 * sheet.across
                y: sheet.head + Math.floor(cell.index / 7) * sheet.down
                width: sheet.across
                height: sheet.down

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height, 38) - (sheet.down < 24 ? 0 : 2)
                    height: width
                    radius: width / 2
                    color: cell.now ? root.ink.fill : root.ink.raised
                    visible: cell.now || press.containsMouse && cell.marked
                }

                Words {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: cell.marked && sheet.down >= 24 ? -2 : 0
                    visible: cell.modelData > 0
                    text: `${cell.modelData}`
                    font.pixelSize: sheet.type
                    font.weight: cell.now ? Font.DemiBold : Font.Medium
                    color: cell.now ? root.ink.on
                        : cell.modelData < root.today.getDate() ? root.ink.faint : root.ink.text
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height / 2 + sheet.type * 0.6
                    visible: cell.marked
                    width: 4
                    height: 4
                    radius: 2
                    color: cell.now ? root.ink.on : cell.live ? root.ink.accent : root.ink.faint
                }

                MouseArea {
                    id: press

                    anchors.fill: parent
                    enabled: cell.marked
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked = cell.key
                }
            }
        }
    }

    // The weekday and the date, as large as the square lets them.
    component Leaf: Item {
        Words {
            x: root.pad
            y: root.pad - 2
            text: Tr.date(root.today, "dddd")
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.DemiBold
            color: root.ink.accent
        }

        Reading {
            x: root.pad - 4
            y: root.pad + 14
            size: root.scaled(96)
            text: `${root.today.getDate()}`
            color: root.ink.text
        }

        Words {
            x: root.pad
            y: root.side - height - root.pad + 2
            width: parent.width - 2 * root.pad
            text: root.small ? root.dueLine : Tr.date(root.today, "MMMM yyyy")
            font.pixelSize: root.small ? Theme.fontSizeSmall : Theme.fontSizeMedium
            color: root.ink.muted
        }

        MouseArea {
            anchors.fill: parent
            enabled: TasksService.countOn(TasksService.todayKey) + AgendaService.on(TasksService.todayKey).length > 0
            cursorShape: Qt.PointingHandCursor
            onClicked: root.picked = TasksService.todayKey
        }
    }

    Component {
        id: month

        Item {
            Leaf {
                visible: root.wide
                width: root.side
                height: root.side
            }

            Words {
                visible: !root.wide
                x: root.pad
                y: root.pad - 2
                text: Tr.date(root.today, "MMMM")
                font.pixelSize: root.large ? Theme.fontSizeLarge : Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: root.ink.text
            }

            Words {
                visible: root.large
                x: parent.width - width - root.pad
                y: root.pad - 2
                text: Tr.date(root.today, "yyyy")
                font.pixelSize: Theme.fontSizeLarge
                color: root.ink.faint
            }

            Month {
                x: root.wide ? root.half - 4 : root.small ? 10 : 12
                y: root.wide ? 16 : root.small ? 40 : root.pad + 34
                width: parent.width - x - 12
                height: root.wide ? parent.height - 30 : root.small ? parent.height - y - 12
                    : parent.height * 0.66 - y
                lettered: !root.small
            }

            Agenda {
                visible: root.large
                x: root.pad
                y: parent.height * 0.66 + 10
                width: parent.width - 2 * root.pad
                ink: root.ink
                now: root.today
                most: 3
            }
        }
    }

    Component {
        id: day

        Item {
            Leaf {
                width: root.small ? parent.width : root.side
                height: root.side
            }

            Agenda {
                visible: root.wide
                x: root.half
                y: root.pad + 2
                width: parent.width - x - root.pad
                ink: root.ink
                now: root.today
                most: 4
            }

            Loader {
                active: root.large
                x: root.pad
                y: root.side
                width: parent.width - 2 * root.pad
                height: parent.height - y - root.pad
                sourceComponent: Column {
                    spacing: 16

                    WeekStrip {
                        width: parent.width
                        height: root.scaled(74)
                        ink: root.ink
                        today: root.today
                        onPicked: day => root.picked = day
                    }

                    Agenda {
                        width: parent.width
                        ink: root.ink
                        now: root.today
                        most: 3
                    }
                }
            }
        }
    }

    Component {
        id: week

        Item {
            Words {
                x: root.pad
                y: root.pad - 2
                text: Tr.date(root.today, "dddd d")
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
                color: root.ink.text
            }

            Words {
                x: parent.width - width - root.pad
                y: root.pad
                text: Tr.date(root.today, "MMMM")
                color: root.ink.muted
            }

            WeekStrip {
                x: root.pad - 2
                y: root.pad + 32
                width: parent.width - 2 * x
                height: parent.height - y - 46
                ink: root.ink
                today: root.today
                onPicked: day => root.picked = day
            }

            Words {
                x: root.pad
                y: parent.height - height - root.pad + 2
                width: parent.width - 2 * root.pad
                text: TasksService.pendingOn(TasksService.todayKey) === 0 && TasksService.next
                    ? `${TasksService.next.text} · ${TasksService.dueLabel(TasksService.next.due)}` : root.dueLine
                color: root.ink.muted
            }
        }
    }
}
