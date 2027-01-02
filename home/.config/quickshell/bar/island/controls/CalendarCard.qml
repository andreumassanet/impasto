// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C A L E N D A R   C A R D                                              │
// │   the current month, with today marked                                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../../theme"
import "../../../services"
import "../../../components"

// A month grid from plain date arithmetic; Qt's Calendar costs more to style
// than 42 cells cost to lay out.
//
// Days with tasks due or calendar events (khal, `AgendaService`) get a dot.
// Clicking one turns the card into that day's list, events and then tasks,
// with a way back in the corner. `roomy`, a click picks the day and its list
// goes under the month, with the hours a word away. A task row opens the task
// on the board.
Card {
    id: root

    signal panelRequested(string panel)

    // The day shown instead of the month, as a day key; "" for the month.
    property string picked: ""

    property bool roomy: false
    // The day listed under a roomy month: today until another is clicked.
    readonly property string listed: AgendaService.listed

    onPickedChanged: if (root.roomy) AgendaService.hourly = root.picked !== ""

    // Weeks start on Monday; JavaScript counts from Sunday, hence the shift
    // wherever a weekday index is used.
    // One key, split: the letters repeat, so they cannot be keys one by one.
    readonly property var weekdays: Tr.t("M T W T F S S").split(" ")

    // By the minute, for the line at now in a day's hours.
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property date today: clock.date

    // Months away from the current one; the header offers a way back when
    // nonzero.
    property int offsetMonths: 0

    readonly property date shown:
        new Date(root.today.getFullYear(), root.today.getMonth() + root.offsetMonths, 1)

    readonly property int year: root.shown.getFullYear()
    readonly property int month: root.shown.getMonth()

    readonly property int daysInMonth: new Date(root.year, root.month + 1, 0).getDate()
    readonly property int daysInPrevious: new Date(root.year, root.month, 0).getDate()

    // Column of the 1st, with Sunday moved to the end.
    readonly property int leadingBlanks: (new Date(root.year, root.month, 1).getDay() + 6) % 7

    // Today is only marked in its own month.
    readonly property bool showingThisMonth: root.offsetMonths === 0

    // Back on the current month whenever the card comes up.
    Presence {
        service: AgendaService
        onBegan: {
            root.offsetMonths = 0
            if (root.roomy) {
                AgendaService.chosen = ""
                AgendaService.hourly = false
            }
            AgendaService.show(root.shown)
        }
    }
    onShownChanged: AgendaService.show(root.shown)

    // ── DAY ─────────────────────────────────────────────────────────────────

    ColumnLayout {
        id: dayPage

        anchors.fill: parent
        visible: root.picked !== ""
        spacing: 6

        readonly property var date: TasksService.dateOf(root.picked)
        readonly property var due: TasksService.on(root.picked)
        readonly property var events: AgendaService.on(root.picked)

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            IconButton {
                icon: "left"
                onClicked: root.picked = ""
            }

            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: dayPage.date ? Tr.date(dayPage.date, "dddd d MMMM") : ""
                elide: Text.ElideRight
                font.family: root.roomy ? Theme.fontDisplay : Theme.fontFamily
                font.pixelSize: root.roomy ? Theme.fontSizeTitle : Theme.fontSizeRegular
                font.weight: Font.DemiBold
                color: Theme.text
            }
        }

        // The week around it, a press away.
        Row {
            id: week

            readonly property var monday: {
                const date = dayPage.date
                return date ? new Date(date.getFullYear(), date.getMonth(),
                    date.getDate() - (date.getDay() + 6) % 7) : null
            }

            visible: root.roomy
            Layout.fillWidth: true
            Layout.preferredHeight: 54
            Layout.bottomMargin: 4

            Repeater {
                model: week.monday ? 7 : 0

                Item {
                    id: weekday

                    required property int index

                    readonly property date date: new Date(week.monday.getFullYear(),
                        week.monday.getMonth(), week.monday.getDate() + weekday.index)
                    readonly property string key: TasksService.dayKey(weekday.date)
                    readonly property bool chosen: weekday.key === root.picked
                    readonly property bool isToday: weekday.key === TasksService.todayKey

                    width: week.width / 7
                    height: week.height

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        textFormat: Text.PlainText
                        text: root.weekdays[weekday.index]
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLabel
                        font.weight: Font.DemiBold
                        color: Theme.textFaint
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: 34
                        height: 34
                        radius: height / 2
                        color: weekday.chosen ? Theme.accentFill
                            : dayMouse.containsMouse ? Theme.surfaceHoverIn(QsWindow.window) : "transparent"

                        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                        Text {
                            anchors.centerIn: parent
                            textFormat: Text.PlainText
                            text: weekday.date.getDate()
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeRegular
                            font.weight: weekday.chosen || weekday.isToday ? Font.DemiBold : Font.Medium
                            font.features: ({ "tnum": 1 })
                            color: weekday.chosen ? Theme.accentOn
                                : weekday.isToday ? Theme.accentInk : Theme.text
                        }
                    }

                    MouseArea {
                        id: dayMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.picked = weekday.key
                    }
                }
            }
        }

        // All-day events, a pill each, above the hours.
        Repeater {
            model: dayPage.events.filter(event => event.allDay)

            Rectangle {
                id: whole

                required property var modelData

                Layout.fillWidth: true
                Layout.preferredHeight: 26
                radius: height / 2
                color: Theme.accentTintHigh

                Text {
                    x: 12
                    width: parent.width - 24
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: `${whole.modelData.title}  ·  ${Tr.t("All day")}`
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.text
                }
            }
        }

        // The whole day, scrolled: each event a block from its start to its
        // end against the hours on the left, side by side where they
        // overlap, and on today a line where the time is now. It opens on
        // now, or on the first event of another day.
        Flickable {
            id: hours

            readonly property var timed: dayPage.events.filter(event => !event.allDay)
                .map(event => {
                    const from = hours.minutesOf(event.time)
                    const to = Math.max(from + 15, event.endTime !== "" ? hours.minutesOf(event.endTime) : from + 60)
                    return Object.assign({ from: from, to: to }, event)
                })
            readonly property bool today: root.picked === TasksService.dayKey(root.today)
            readonly property int now: root.today.getHours() * 60 + root.today.getMinutes()
            readonly property int earliest: hours.timed.reduce((m, e) => Math.min(m, e.from), 24 * 60)
            readonly property int first: 0
            readonly property int last: 24 * 60
            // Room above midnight and below the end of the day for their labels.
            readonly property int pad: 10
            readonly property real perMinute: 48 / 60
            readonly property int gutter: 50

            // Each event's column, and how many columns its overlapping
            // neighbours make.
            readonly property var lanes: {
                const placed = []
                for (const event of hours.timed) {
                    const busy = placed.filter(other => other.from < event.to && event.from < other.to)
                    let lane = 0
                    while (busy.some(other => other.lane === lane))
                        lane += 1
                    placed.push(Object.assign({ lane: lane }, event))
                }
                return placed.map(event => Object.assign({
                    lanes: 1 + placed.filter(other => other.from < event.to && event.from < other.to)
                        .reduce((m, other) => Math.max(m, other.lane), 0)
                }, event))
            }

            function minutesOf(time: string): int {
                const parts = String(time).split(":")
                return parts.length < 2 ? 0 : parseInt(parts[0]) * 60 + parseInt(parts[1])
            }

            function yOf(minutes: int): real {
                return hours.pad + (minutes - hours.first) * hours.perMinute
            }

            // Where it opens: an hour before now, or before the first event.
            function settle(): void {
                const at = hours.today ? hours.now : hours.earliest
                hours.contentY = Math.max(0, Math.min(hours.contentHeight - hours.height,
                    hours.yOf(at - 60)))
            }

            visible: hours.timed.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 120
            Layout.topMargin: 4
            clip: true
            contentWidth: hours.width
            contentHeight: hours.yOf(hours.last) + hours.pad
            boundsBehavior: Flickable.StopAtBounds
            onVisibleChanged: if (hours.visible) settler.restart()
            onTimedChanged: settler.restart()

            // A turn later, once laid out; a timer, unlike `Qt.callLater`,
            // goes with the card when the panel closes.
            Timer {
                id: settler
                interval: 0
                onTriggered: hours.settle()
            }

            Repeater {
                model: Math.floor((hours.last - hours.first) / 60) + 1

                Item {
                    required property int index

                    readonly property int minutes: hours.first + index * 60

                    width: hours.width
                    y: hours.yOf(minutes)

                    Text {
                        y: -height / 2
                        width: hours.gutter - 10
                        // Out of the way of the time it is now.
                        visible: !hours.today || Math.abs(parent.minutes - hours.now) > 16
                        horizontalAlignment: Text.AlignRight
                        textFormat: Text.PlainText
                        text: `${String(Math.floor(parent.minutes / 60)).padStart(2, "0")}:00`
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLabel
                        font.features: ({ "tnum": 1 })
                        color: Theme.textFaint
                    }

                    Rectangle {
                        x: hours.gutter
                        width: hours.width - hours.gutter
                        height: 1
                        color: Theme.hairline
                    }
                }
            }

            // Filled while it is on, tinted before, faint once over.
            Repeater {
                model: hours.lanes

                Rectangle {
                    id: block

                    required property var modelData

                    z: 1

                    readonly property bool past: hours.today ? block.modelData.to <= hours.now
                        : root.picked < TasksService.todayKey
                    readonly property bool on: hours.today && !block.past && block.modelData.from <= hours.now
                    readonly property real lane: (hours.width - hours.gutter) / block.modelData.lanes
                    readonly property bool tall: block.height >= 40

                    x: hours.gutter + block.modelData.lane * block.lane
                    y: hours.yOf(block.modelData.from) + 1
                    width: block.lane - (block.modelData.lane + 1 < block.modelData.lanes ? 3 : 0)
                    height: Math.max(20, (block.modelData.to - block.modelData.from) * hours.perMinute - 2)
                    radius: Math.min(Theme.radiusSmall, height / 2)
                    color: block.on ? Theme.accentFill : block.past ? Theme.accentTint : Theme.accentTintHigh
                    clip: true

                    Column {
                        x: 12
                        y: block.tall ? 8 : (block.height - height) / 2
                        width: parent.width - 24
                        spacing: 1

                        Text {
                            width: parent.width
                            textFormat: Text.PlainText
                            text: block.modelData.title
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                            color: block.on ? Theme.accentOn : block.past ? Theme.textMuted : Theme.text
                        }

                        // The hours are the block's own place; where it is, is not.
                        Text {
                            width: parent.width
                            visible: block.tall && text !== ""
                            textFormat: Text.PlainText
                            text: block.modelData.location
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeLabel
                            color: block.on ? Theme.accentOn : Theme.textMuted
                            opacity: block.on ? 0.8 : 1
                        }

                        Text {
                            width: parent.width
                            visible: block.height >= 62
                            textFormat: Text.PlainText
                            text: `${block.modelData.time} – ${block.modelData.endTime}`
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeLabel
                            font.features: ({ "tnum": 1 })
                            color: block.on ? Theme.accentOn : Theme.textMuted
                            opacity: block.on ? 0.8 : 1
                        }
                    }
                }
            }

            // Now, on today, under the event it crosses.
            Item {
                visible: hours.today
                // On a whole pixel, or the thin line blurs into grey.
                y: Math.round(hours.yOf(hours.now))
                width: hours.width

                Rectangle {
                    x: hours.gutter
                    width: hours.width - hours.gutter
                    height: 2
                    radius: 1
                    color: Theme.redFill
                }

                Rectangle {
                    x: hours.gutter - width
                    y: 1 - height / 2
                    width: nowText.implicitWidth + 12
                    height: 18
                    radius: height / 2
                    color: Theme.redFill

                    Text {
                        id: nowText

                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: Qt.formatDateTime(root.today, "HH:mm")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLabel
                        font.weight: Font.DemiBold
                        font.features: ({ "tnum": 1 })
                        color: Theme.accentOn
                    }
                }
            }
        }

        Repeater {
            model: ScriptModel {
                values: dayPage.due
                objectProp: "key"
            }

            TaskRow {
                required property var modelData

                Layout.fillWidth: true
                task: modelData
                dated: false
                onOpened: {
                    TasksService.open(modelData.key)
                    root.panelRequested("board")
                }
            }
        }

        Item {
            visible: !hours.visible
            Layout.fillHeight: true
        }
    }

    // ── MONTH ───────────────────────────────────────────────────────────────

    Item {
        id: head

        width: parent.width
        height: root.roomy ? Theme.panelHeader : Theme.controlSmall
        visible: root.picked === ""

        Text {
            id: name

            x: root.roomy ? 6 : 0
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: Tr.date(root.shown, "MMMM")
            font.family: Theme.fontDisplay
            font.pixelSize: root.roomy ? Theme.fontSizeTitle : Theme.fontSizeLarge
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Text {
            anchors.left: name.right
            anchors.leftMargin: 8
            anchors.baseline: name.baseline
            textFormat: Text.PlainText
            text: root.year
            font.family: Theme.fontFamily
            font.pixelSize: root.roomy ? Theme.fontSizeMedium : Theme.fontSizeSmall
            font.features: ({ "tnum": 1 })
            color: Theme.textMuted
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.roomy ? 6 : 0

            // The way back, only once away.
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.showingThisMonth
                text: Tr.t("Today")
                onClicked: root.offsetMonths = 0
            }

            RoundButton {
                size: root.roomy ? Theme.controlHeight : Theme.controlSmall
                iconSize: root.roomy ? Theme.iconMedium : Theme.iconSmall
                quiet: !root.roomy
                icon: "left"
                onClicked: root.offsetMonths -= 1
            }

            RoundButton {
                size: root.roomy ? Theme.controlHeight : Theme.controlSmall
                iconSize: root.roomy ? Theme.iconMedium : Theme.iconSmall
                quiet: !root.roomy
                icon: "right"
                onClicked: root.offsetMonths += 1
            }

            // A task on the day listed, opened on the board to be written.
            RoundButton {
                visible: root.roomy
                icon: "plus"
                onClicked: {
                    TasksService.setDue(TasksService.create(), root.listed)
                    root.panelRequested("board")
                }
            }
        }
    }

    Item {
        id: grid

        readonly property int weekHeader: root.roomy ? 28 : 20
        readonly property real cellWidth: grid.width / 7
        readonly property real cellHeight: root.roomy ? Theme.calendarWeek : (grid.height - grid.weekHeader) / 6
        // Weeks too short for a dot under the figure carry it beside.
        readonly property bool tight: !root.roomy && grid.cellHeight < 26
        // A pill as wide as the week allows, or a disc in a taller block.
        readonly property real pillHeight: root.roomy ? grid.cellHeight - 4 : Math.min(grid.cellWidth, grid.cellHeight, 36)
        readonly property real pillWidth: root.roomy || grid.tight ? grid.cellWidth - 8 : grid.pillHeight

        y: head.height + (root.roomy ? 0 : 4)
        width: parent.width
        height: root.roomy ? grid.weekHeader + 6 * Theme.calendarWeek : parent.height - y
        visible: root.picked === ""

        // The wheel pages the month, one a notch: a touchpad sends many small
        // turns, added up to the 120 of one.
        property real turned: 0

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                grid.turned += event.angleDelta.y
                const notches = Math.trunc(grid.turned / 120)
                grid.turned -= notches * 120
                root.offsetMonths -= notches
            }
        }

        Repeater {
            model: root.weekdays

            Text {
                required property string modelData
                required property int index

                x: index * grid.cellWidth
                width: grid.cellWidth
                height: grid.weekHeader
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                textFormat: Text.PlainText
                text: modelData
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.textFaint
            }
        }

        // The day listed, sliding to the one clicked; today has its own.
        Rectangle {
            readonly property var date: TasksService.dateOf(root.listed)
            readonly property int at: date ? root.leadingBlanks + date.getDate() - 1 : 0
            readonly property bool here: date !== null && date.getMonth() === root.month
                && date.getFullYear() === root.year

            x: at % 7 * grid.cellWidth + (grid.cellWidth - width) / 2
            y: grid.weekHeader + Math.floor(at / 7) * grid.cellHeight + (grid.cellHeight - height) / 2
            width: grid.pillWidth
            height: grid.pillHeight
            radius: height / 2
            color: Theme.accentTintHigh
            opacity: root.roomy && here && root.listed !== TasksService.todayKey ? 1 : 0

            Behavior on x { Move {} }
            Behavior on y { Move {} }
            Behavior on opacity { Fade {} }
        }

        // Always 42 cells, so the height doesn't change between five- and
        // six-row months.
        Repeater {
            model: 42

            Item {
                id: cell

                required property int index

                readonly property int offset: cell.index - root.leadingBlanks
                readonly property bool inMonth: cell.offset >= 0 && cell.offset < root.daysInMonth
                readonly property int day: {
                    if (cell.offset < 0)
                        return root.daysInPrevious + cell.offset + 1
                    if (cell.offset >= root.daysInMonth)
                        return cell.offset - root.daysInMonth + 1
                    return cell.offset + 1
                }
                readonly property bool isToday: cell.inMonth
                    && root.showingThisMonth
                    && cell.day === root.today.getDate()

                // Tasks due that day, for days in the month shown.
                readonly property string key: cell.inMonth
                    ? TasksService.dayKey(new Date(root.year, root.month, cell.day)) : ""
                readonly property int tasks: cell.key !== "" ? TasksService.countOn(cell.key) : 0
                readonly property int pending: cell.key !== "" ? TasksService.pendingOn(cell.key) : 0
                readonly property int events: cell.key !== "" ? AgendaService.on(cell.key).length : 0
                readonly property bool marked: cell.tasks > 0 || cell.events > 0
                // In the block only a day with something on it opens.
                readonly property bool live: root.roomy ? cell.inMonth : cell.marked

                x: cell.index % 7 * grid.cellWidth
                y: grid.weekHeader + Math.floor(cell.index / 7) * grid.cellHeight
                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    anchors.centerIn: parent
                    width: grid.pillWidth
                    height: grid.pillHeight
                    radius: height / 2
                    color: cell.isToday ? Theme.accentFill
                        : cellHover.hovered && root.listed !== cell.key ? Theme.surfaceHoverIn(QsWindow.window)
                        : "transparent"

                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    Text {
                        id: figure
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: cell.marked && !grid.tight ? -2 : 0
                        textFormat: Text.PlainText
                        text: cell.day
                        font.family: Theme.fontFamily
                        font.pixelSize: root.roomy ? Theme.fontSizeMedium : Theme.fontSizeSmall
                        font.weight: cell.isToday ? Font.DemiBold : Font.Medium
                        font.features: ({ "tnum": 1 })
                        color: cell.isToday ? Theme.accentOn
                            : cell.inMonth ? Theme.text : Theme.textFaint
                        // Days from the neighbouring months are dimmed.
                        opacity: cell.inMonth ? 1 : 0.6
                    }

                    // Tasks due or events: accent while a task is open or an
                    // event is on, muted once every task is done.
                    Rectangle {
                        x: grid.tight ? figure.x + figure.width + 2 : (parent.width - width) / 2
                        y: grid.tight ? (parent.height - height) / 2
                            : parent.height - height - (root.roomy ? 5 : 3)
                        visible: cell.marked
                        width: root.roomy ? 5 : 4
                        height: width
                        radius: width / 2
                        color: cell.isToday ? Theme.accentOn
                            : (cell.pending > 0 || cell.events > 0 ? Theme.accentInk : Theme.textMuted)
                    }
                }

                HoverHandler {
                    id: cellHover
                    enabled: cell.live
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    enabled: cell.live
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: {
                        if (root.roomy)
                            AgendaService.chosen = cell.key
                        else
                            root.picked = cell.key
                    }
                }
            }
        }
    }

    // ── LISTED DAY ──────────────────────────────────────────────────────────

    Item {
        id: agenda

        readonly property var date: TasksService.dateOf(root.listed)
        readonly property var events: AgendaService.on(root.listed)
        readonly property var rows: agenda.events.map(event => ({ event: event, task: null }))
            .concat(TasksService.on(root.listed).map(task => ({ event: null, task: task })))

        y: grid.y + grid.height + Theme.panelGap
        width: parent.width
        height: Math.max(0, parent.height - y)
        visible: root.roomy && root.picked === ""

        CardHeading {
            text: !agenda.date ? "" : root.listed === TasksService.todayKey
                ? `${Tr.t("Today")} · ${Tr.date(agenda.date, "dddd d")}` : Tr.date(agenda.date, "dddd d MMMM")
            action: agenda.events.some(event => !event.allDay) ? Tr.t("Hours") : ""
            onActed: root.picked = root.listed
        }

        JoinedRow {
            y: Theme.cardTitled
            width: parent.width
            visible: agenda.rows.length === 0
            interactive: false
            icon: "calendar"
            title: Tr.t("Nothing on this day")
        }

        ListView {
            id: rows

            y: Theme.cardTitled
            width: parent.width
            height: Math.max(0, parent.height - y)
            visible: agenda.rows.length > 0
            clip: true
            spacing: Theme.joinGap
            boundsBehavior: Flickable.StopAtBounds
            model: agenda.rows

            delegate: Item {
                id: slot

                required property var modelData
                required property int index

                width: rows.width
                height: Theme.rowHeight

                JoinedRow {
                    readonly property var event: slot.modelData.event

                    anchors.fill: parent
                    visible: event !== null
                    interactive: false
                    first: slot.index === 0
                    last: slot.index === agenda.rows.length - 1
                    icon: "calendar"
                    iconColor: Theme.accentInk
                    title: event?.title ?? ""
                    detail: !event ? "" : (event.allDay ? [Tr.t("All day")] : [`${event.time}–${event.endTime}`])
                        .concat(event.location ? [event.location] : []).join(" · ")
                }

                TaskLine {
                    anchors.fill: parent
                    visible: slot.modelData.task !== null
                    first: slot.index === 0
                    last: slot.index === agenda.rows.length - 1
                    task: slot.modelData.task
                    dated: false
                    onOpened: {
                        TasksService.open(slot.modelData.task.key)
                        root.panelRequested("board")
                    }
                }
            }
        }
    }
}
