// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D A Y   P I C K E R                                                    │
// │   month grid date picker                                                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import QtQuick.Layouts

import "../theme"
import "../services"

// A month for picking a day, on a card of its own inside the surface that owns
// it.
//
// 42 cells so the height never changes, Monday first. Today's number is in the
// accent, the selection filled, and days with tasks get a dot (accent while
// any are open, muted once all are done). The wheel pages the month, and the
// arrows do once it holds the keyboard, which a press anywhere on it gives it.
//
//   selected   the day it opens on, as a day key, or ""
//   picked     a day key, or "" for none
//   dismissed  Escape
FocusScope {
    id: root

    property string selected: ""

    signal picked(string day)
    signal dismissed()

    readonly property var weekdays: Tr.t("M T W T F S S").split(" ")
    readonly property int cell: 38
    readonly property int pad: 12

    readonly property date today: TasksService.clock.date

    // Offset in months from the current one.
    property int offsetMonths: 0

    readonly property date shown:
        new Date(root.today.getFullYear(), root.today.getMonth() + root.offsetMonths, 1)
    readonly property int year: root.shown.getFullYear()
    readonly property int month: root.shown.getMonth()
    readonly property int daysInMonth: new Date(root.year, root.month + 1, 0).getDate()
    readonly property int daysInPrevious: new Date(root.year, root.month, 0).getDate()
    readonly property int leadingBlanks: (new Date(root.year, root.month, 1).getDay() + 6) % 7

    implicitWidth: 7 * root.cell + 2 * root.pad
    implicitHeight: column.implicitHeight + 2 * root.pad

    Component.onCompleted: {
        const date = TasksService.dateOf(root.selected) ?? root.today
        root.offsetMonths = (date.getFullYear() - root.today.getFullYear()) * 12
            + date.getMonth() - root.today.getMonth()
    }

    Keys.onEscapePressed: root.dismissed()
    Keys.onLeftPressed: root.offsetMonths -= 1
    Keys.onRightPressed: root.offsetMonths += 1

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusMedium
        color: Theme.surfaceIn(QsWindow.window)
    }

    TapHandler {
        onPressedChanged: if (pressed) root.forceActiveFocus()
    }

    // A month a notch: a touchpad sends many small deltas.
    property real turned: 0

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            root.turned += event.angleDelta.y
            const notches = Math.trunc(root.turned / 120)
            root.turned -= notches * 120
            root.offsetMonths -= notches
        }
    }

    ColumnLayout {
        id: column

        anchors.fill: parent
        anchors.margins: root.pad
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            spacing: 6

            Text {
                textFormat: Text.PlainText
                text: Tr.date(root.shown, "MMMM")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                font.capitalization: Font.Capitalize
                color: Theme.text
            }

            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: root.year
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.features: ({ "tnum": 1 })
                color: Theme.textMuted
            }

            IconButton {
                icon: "left"
                onClicked: root.offsetMonths -= 1
            }

            IconButton {
                icon: "right"
                onClicked: root.offsetMonths += 1
            }
        }

        Grid {
            columns: 7

            Repeater {
                model: root.weekdays

                Text {
                    required property string modelData

                    width: root.cell
                    height: 22
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    textFormat: Text.PlainText
                    text: modelData
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    font.weight: Font.DemiBold
                    color: Theme.textFaint
                }
            }

            Repeater {
                model: 42

                Item {
                    id: day

                    required property int index

                    readonly property int offset: day.index - root.leadingBlanks
                    readonly property bool inMonth: day.offset >= 0 && day.offset < root.daysInMonth
                    readonly property int number: {
                        if (day.offset < 0)
                            return root.daysInPrevious + day.offset + 1
                        if (day.offset >= root.daysInMonth)
                            return day.offset - root.daysInMonth + 1
                        return day.offset + 1
                    }
                    // Day key for this cell, including the spill-over days
                    // of the adjacent months, which can be picked too.
                    readonly property string key: TasksService.dayKey(
                        new Date(root.year, root.month, day.offset + 1))
                    readonly property bool isToday: day.key === TasksService.todayKey
                    readonly property bool chosen: day.key === root.selected
                    readonly property int tasks: TasksService.countOn(day.key)
                    readonly property int pending: TasksService.pendingOn(day.key)

                    width: root.cell
                    height: root.cell

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        // The way from round to square, so that being given a size moves nothing.
                        property real squared: day.chosen ? 1 : 0

                        radius: width / 2 + (Theme.radiusSmall - width / 2) * squared
                        color: day.chosen ? Theme.accentFill
                            : Qt.alpha(Theme.surfaceHoverIn(QsWindow.window),
                                hover.hovered ? Theme.surfaceHoverIn(QsWindow.window).a : 0)

                        Behavior on squared { Move {} }
                        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                    }

                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: day.tasks > 0 ? -2 : 0
                        textFormat: Text.PlainText
                        text: day.number
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: day.chosen || day.isToday ? Font.Bold : Font.Medium
                        font.features: ({ "tnum": 1 })
                        color: day.chosen ? Theme.accentOn
                            : day.isToday ? Theme.accentInk
                            : day.inMonth ? Theme.text : Theme.textFaint
                        opacity: day.inMonth || day.chosen || day.isToday ? 1 : 0.6
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 5
                        width: 4
                        height: 4
                        radius: 2
                        visible: day.tasks > 0
                        color: day.chosen ? Theme.accentOn
                            : (day.pending > 0 ? Theme.accentInk : Theme.textMuted)
                    }

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        gesturePolicy: TapHandler.ReleaseWithinBounds
                        onTapped: root.picked(day.key)
                    }
                }
            }
        }

        // The three days that need no month: the control on its card.
        Row {
            id: quick

            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: Theme.joinGap

            readonly property var entries: [
                { label: Tr.t("Today"), day: TasksService.todayKey },
                { label: Tr.t("Tomorrow"), day: TasksService.shifted(1) },
                { label: Tr.t("No day"), day: "" }
            ]

            Repeater {
                model: quick.entries

                Rectangle {
                    id: pick

                    required property var modelData
                    required property int index

                    readonly property bool on: pick.modelData.day === root.selected

                    width: (quick.width - 2 * quick.spacing) / 3
                    height: Theme.controlSmall
                    radius: Theme.radiusJoin
                    topLeftRadius: pick.index === 0 ? Theme.radiusSmall : radius
                    bottomLeftRadius: topLeftRadius
                    topRightRadius: pick.index === 2 ? Theme.radiusSmall : radius
                    bottomRightRadius: topRightRadius
                    color: pick.on || over.hovered ? Theme.surfaceRaisedIn(QsWindow.window)
                        : Theme.surfaceHoverIn(QsWindow.window)

                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: pick.modelData.label
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: pick.on ? Font.DemiBold : Font.Medium
                        color: pick.on ? Theme.text : Theme.textMuted
                    }

                    HoverHandler {
                        id: over
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        gesturePolicy: TapHandler.ReleaseWithinBounds
                        onTapped: root.picked(pick.modelData.day)
                    }
                }
            }
        }
    }
}
