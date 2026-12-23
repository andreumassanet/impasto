// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L   A   R   G   E   S                                                  │
// │   4×4 widget faces                                                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

import "../../theme"
import "../../services"
import "../../components"

// 4×4 faces, for modules with more to show. The same grid: the mark, label and
// reading stay in place and the extra content goes in the middle. Media and the
// calendar are written out, because their content is the widget. The analogue
// clock is `analogue/Dial.qml`.
Item {
    id: root

    property string moduleId: ""

    // Colours resolved by the widget. Faces read this rather than `Theme`.
    property var ink: DesktopService.inkFor(null)

    // The desktop row, for faces that draw what it names (a note).
    property var row: null

    readonly property var components: ({
        calendar: calendarLarge,
        weather: weatherLarge,
        stats: statsLarge,
        screentime: screenTimeLarge,
        markets: marketsLarge,
        media: mediaLarge,
        claude: claudeLarge,
        codex: codexLarge,
        notes: notesLarge,
        tasks: tasksLarge,
        photo: photoLarge,
        spectrum: spectrumLarge
    })

    Loader {
        anchors.fill: parent
        sourceComponent: root.components[root.moduleId] ?? null
    }

    // ── ON THE GRID ─────────────────────────────────────────────────────────

    Component {
        id: weatherLarge

        WidgetFace {

            ink: root.ink
            id: weather

            readonly property var hoursAhead: {
                const hour = WeatherService.clock.date.getHours()
                return (WeatherService.available ? (WeatherService.hourly ?? []) : [])
                    .filter(block => block.tomorrow || block.hour > hour)
                    .slice(0, 4)
            }

            label: WeatherService.place || Tr.t("Weather")
            reading: WeatherService.available ? `${WeatherService.temperature}°` : "--°"
            note: !WeatherService.available ? Tr.t("no forecast")
                : WeatherService.description !== ""
                ? `${WeatherService.description} · ${Tr.t("feels %1°").arg(WeatherService.feelsLike)} · ${WeatherService.high}° / ${WeatherService.low}°`
                : `${Tr.t("feels %1°").arg(WeatherService.feelsLike)} · ${WeatherService.high}° / ${WeatherService.low}°`

            Text {
                anchors.centerIn: parent
                text: WeatherService.available ? WeatherService.glyph : "󰅤"
                font.family: Theme.fontMono
                font.pixelSize: 34
                color: weatherArt1.shown ? "transparent" : root.ink.text

                WeatherArt {
                    id: weatherArt1

                    name: WeatherService.available ? WeatherService.icon : ""
                }
            }

            body: [
                Item {
                    anchors.fill: parent

                    // Divided arithmetically: a Layout sizes from its
                    // children's implicit widths, not from the space it was
                    // given.
                    Row {
                        anchors.fill: parent

                        Repeater {
                            model: ScriptModel {
                                values: weather.hoursAhead
                            }

                            Item {
                                id: block

                                required property var modelData

                                width: parent.width / Math.max(1, weather.hoursAhead.length)
                                height: parent.height

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: {
                                            const hour = `${block.modelData.hour}`.padStart(2, "0")
                                            return block.modelData.tomorrow
                                                ? `${hour}:00⁺` : `${hour}:00`
                                        }
                                        font.family: Theme.fontMono
                                        font.pixelSize: Theme.fontSizeLabel
                                        color: root.ink.muted
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: block.modelData.glyph
                                        font.family: Theme.fontMono
                                        font.pixelSize: 26
                                        color: weatherArt2.shown ? "transparent" : root.ink.text

                                        WeatherArt {
                                            id: weatherArt2

                                            name: block.modelData.icon ?? ""
                                        }
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: `${block.modelData.temperature}°`
                                        font.family: Theme.fontMono
                                        font.pixelSize: Theme.fontSizeSmall
                                        color: root.ink.text
                                    }
                                }
                            }
                        }
                    }
                }
            ]
        }
    }

    Component {
        id: statsLarge

        WidgetFace {

            ink: root.ink
            label: Tr.t("System")
            reading: `${StatsService.cpu.toFixed(0)}%`
            note: `${Tr.t("load")} ${StatsService.load[0].toFixed(2)} · ${StatsService.window}`

            Text {
                anchors.centerIn: parent
                text: "󰻠"
                font.family: Theme.fontMono
                font.pixelSize: 30
                color: root.ink.text
            }

            // Three traces rather than four cards: at this size the recent
            // history is what is worth showing.
            body: [
                Column {
                    anchors.fill: parent
                    spacing: 10

                    Repeater {
                        model: [
                            { title: Tr.t("Processor"), reading: `${StatsService.cpu.toFixed(0)}%`,
                              series: StatsService.cpuHistory },
                            { title: Tr.t("Memory"),
                              reading: `${StatsService.bytes(StatsService.memoryUsed)}`,
                              series: StatsService.memoryHistory },
                            { title: Tr.t("Network"),
                              reading: StatsService.rate(StatsService.networkDown),
                              series: StatsService.downHistory }
                        ]

                        Item {
                            id: trace

                            required property var modelData

                            width: parent.width
                            height: (parent.height - 20) / 3

                            Text {
                                id: traceTitle

                                anchors.left: parent.left
                                anchors.top: parent.top
                                text: trace.modelData.title
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLabel
                                color: root.ink.muted
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.top: parent.top
                                text: trace.modelData.reading
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSizeLabel
                                color: root.ink.text
                            }

                            Sparkline {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: traceTitle.bottom
                                anchors.bottom: parent.bottom
                                anchors.topMargin: 2
                                values: trace.modelData.series
                                stroke: root.ink.accent
                            }
                        }
                    }
                }
            ]
        }
    }

    Component {
        id: claudeLarge

        WidgetFace {

            ink: root.ink
            label: "Claude"
            reading: ClaudeService.available ? ClaudeService.compact(ClaudeService.blockTokens) : "—"
            note: !ClaudeService.available ? Tr.t("no usage found")
                : `${Tr.t("this block")} · ${ClaudeService.messages(ClaudeService.blockMessages)} · ${ClaudeService.resetsIn}`

            ClaudeMark {
                anchors.centerIn: parent
                width: 34
                height: 34
                color: ClaudeService.tint
            }

            body: [
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    spacing: 16
                    visible: ClaudeService.available

                    // The percentage comes from the account's response headers,
                    // the same figure as the usage page. Without the account,
                    // the bar shows the block's elapsed time instead.
                    Column {
                        width: parent.width
                        spacing: 7

                        Text {
                            text: ClaudeService.sessionMeasured
                                ? `${Tr.t("block")} · ${ClaudeService.percent(ClaudeService.sessionFraction)}`
                                : Tr.t("block · against the busiest on record")
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: root.ink.muted
                        }

                        UsageBar {

                            trackColor: root.ink.raised
                            width: parent.width
                            progress: ClaudeService.gauge
                            fillColor: ClaudeService.tint
                        }
                    }

                    Column {
                        width: parent.width
                        spacing: 7

                        Text {
                            text: ClaudeService.weeklyMeasured
                                ? `${Tr.t("week")} · ${ClaudeService.percent(ClaudeService.weeklyFraction)}`
                                : `${Tr.t("week")} · ${ClaudeService.compact(ClaudeService.weekTokens)}`
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: root.ink.muted
                        }

                        UsageBar {

                            trackColor: root.ink.raised
                            width: parent.width
                            progress: ClaudeService.weeklyMeasured
                                ? ClaudeService.weeklyFraction
                                : (ClaudeService.peakWeekTokens > 0
                                    ? ClaudeService.weekTokens / ClaudeService.peakWeekTokens : 0)
                            fillColor: root.ink.accent
                        }
                    }

                    Text {
                        width: parent.width
                        text: `${Tr.t("busiest block")} · ${ClaudeService.compact(ClaudeService.peakBlockTokens)}`
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: root.ink.muted
                    }
                }
            ]
        }
    }

    // Every window the plan has, each with its bar; one past its reset shows
    // an empty bar until Codex runs again.
    Component {
        id: codexLarge

        WidgetFace {

            ink: root.ink
            label: "Codex"
            reading: CodexService.figure
            note: !CodexService.available ? Tr.t("no usage found")
                : [CodexService.plan, CodexService.age].filter(part => part !== "").join(" · ")

            CodexMark {
                anchors.centerIn: parent
                width: 34
                height: 34
                color: CodexService.tint
            }

            body: [
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    spacing: 16
                    visible: CodexService.available

                    Repeater {
                        model: CodexService.limits

                        Column {
                            id: window

                            required property var modelData
                            readonly property bool running: CodexService.current(window.modelData)

                            width: parent.width
                            spacing: 7

                            Text {
                                width: parent.width
                                text: window.running
                                    ? `${CodexService.windowLine(window.modelData)} · ${Math.round(window.modelData.used * 100)}%`
                                    : `${window.modelData.name.toLowerCase()} · ${Tr.t("renewed")}`
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                color: root.ink.muted
                            }

                            UsageBar {

                                trackColor: root.ink.raised
                                width: parent.width
                                progress: window.running ? window.modelData.used : 0
                                fillColor: window.modelData.used >= 0.85 ? Theme.indicatorBad
                                    : window.modelData.used >= 0.6 ? Theme.indicatorWarn : root.ink.accent
                            }
                        }
                    }
                }
            ]
        }
    }

    // ── CUSTOM FACES ────────────────────────────────────────────────────────

    Component {
        id: calendarLarge

        Item {
            id: month

            readonly property date today: calendarClock.date

            // Calendar events (`AgendaService`) beside the tasks, while shown.
            Component.onCompleted: AgendaService.subscribe()
            Component.onDestruction: AgendaService.release()

            // Pressing a day with tasks turns the widget into that day's list,
            // as in the control centre's month. The month returns via the arrow
            // or when the pointer leaves, so the widget never stays on a stale
            // day.
            property string picked: ""

            HoverHandler {
                onHoveredChanged: {
                    if (!hovered)
                        month.picked = ""
                }
            }

            readonly property var cells: {
                const year = month.today.getFullYear()
                const index = month.today.getMonth()
                const shift = (new Date(year, index, 1).getDay() + 6) % 7
                const total = new Date(year, index + 1, 0).getDate()
                const list = []
                for (let blank = 0; blank < shift; blank++)
                    list.push(0)
                for (let date = 1; date <= total; date++)
                    list.push(date)
                while (list.length % 7 !== 0)
                    list.push(0)
                return list
            }

            SystemClock {
                id: calendarClock
                precision: SystemClock.Minutes
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 10
                opacity: month.picked === "" ? 1 : 0
                visible: opacity > 0

                Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: Tr.date(month.today, "MMMM")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLarge
                        font.weight: Font.DemiBold
                        color: root.ink.text
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: Tr.date(month.today, "yyyy")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: root.ink.muted
                    }
                }

                Grid {
                    id: grid

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 7

                    readonly property real cellWidth: width / 7
                    readonly property real cellHeight: height / 7

                    Repeater {
                        model: Tr.t("M T W T F S S").split(" ")

                        Item {
                            required property var modelData

                            width: grid.cellWidth
                            height: grid.cellHeight

                            Text {
                                anchors.centerIn: parent
                                text: parent.modelData
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLabel
                                font.weight: Font.DemiBold
                                color: root.ink.muted
                            }
                        }
                    }

                    Repeater {
                        model: month.cells

                        Item {
                            id: cell

                            required property int modelData

                            readonly property bool today:
                                cell.modelData === month.today.getDate()
                            readonly property string key: cell.modelData > 0
                                ? TasksService.dayKey(new Date(month.today.getFullYear(),
                                    month.today.getMonth(), cell.modelData)) : ""
                            readonly property int tasks: cell.key !== "" ? TasksService.countOn(cell.key) : 0
                            readonly property int pending: cell.key !== "" ? TasksService.pendingOn(cell.key) : 0
                            readonly property int events: cell.key !== "" ? AgendaService.on(cell.key).length : 0
                            readonly property bool marked: cell.tasks > 0 || cell.events > 0
                            readonly property bool picked: cell.key !== "" && month.picked === cell.key && !cell.today

                            width: grid.cellWidth
                            height: grid.cellHeight

                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.min(parent.width, parent.height) - 6
                                height: width
                                radius: width / 2
                                visible: cell.today || cell.picked
                                color: cell.today ? root.ink.accent : "transparent"
                                border.color: root.ink.accent
                                border.width: cell.picked ? 1 : 0
                            }

                            Text {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: cell.marked ? -1 : 0
                                visible: cell.modelData > 0
                                text: `${cell.modelData}`
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: cell.today ? Font.DemiBold : Font.Normal
                                color: cell.today ? root.ink.accentText : root.ink.text
                            }

                            // A task due that day, or an event.
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 4
                                visible: cell.marked
                                width: 3
                                height: 3
                                radius: 1.5
                                color: cell.today ? root.ink.accentText
                                    : (cell.pending > 0 || cell.events > 0 ? root.ink.accent : root.ink.muted)
                            }

                            HoverHandler {
                                enabled: cell.marked
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                enabled: cell.marked
                                gesturePolicy: TapHandler.ReleaseWithinBounds
                                onTapped: month.picked = cell.key
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: root.ink.dim
                }

                // Today under the month: what is still to come of its events
                // and then its tasks, two rows at most.
                ColumnLayout {
                    id: agenda

                    readonly property string day: TasksService.todayKey
                    readonly property var due: TasksService.on(agenda.day)
                    readonly property string now: Qt.formatTime(month.today, "HH:mm")
                    readonly property var coming: AgendaService.on(agenda.day)
                        // An end before the start runs past midnight.
                        .filter(event => event.allDay || (event.endTime || event.time) > agenda.now
                            || (event.endTime !== "" && event.endTime < event.time))

                    Layout.fillWidth: true
                    spacing: 3

                    Text {
                        Layout.fillWidth: true
                        text: {
                            const name = agenda.day === TasksService.todayKey ? Tr.t("Today")
                                : Tr.date(TasksService.dateOf(agenda.day), "dddd d")
                            const n = agenda.due.length
                            const left = agenda.due.filter(task => task.state !== "done").length
                            const parts = []
                            if (agenda.coming.length > 0)
                                parts.push(agenda.coming.length === 1 ? Tr.t("1 event")
                                    : Tr.t("%1 events").arg(agenda.coming.length))
                            if (n > 0)
                                parts.push(Tr.t("%1 of %2 to do").arg(left).arg(n))
                            return parts.length === 0 ? `${name} · ${Tr.t("nothing due")}` : `${name} · ${parts.join(" · ")}`
                        }
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLabel
                        font.weight: Font.DemiBold
                        color: root.ink.muted
                    }

                    Repeater {
                        model: agenda.coming.slice(0, 2)

                        EventLine {
                            required property var modelData

                            Layout.fillWidth: true
                            event: modelData
                            ink: root.ink
                        }
                    }

                    Repeater {
                        model: ScriptModel {
                            values: agenda.due.slice(0, Math.max(0, 2 - agenda.coming.length))
                            objectProp: "key"
                        }

                        TaskRow {
                            required property var modelData

                            Layout.fillWidth: true
                            task: modelData
                            dated: false
                            ink: ({
                                text: root.ink.text, muted: root.ink.muted, accent: root.ink.accent,
                                accentText: root.ink.accentText, raised: root.ink.raised, red: Theme.red
                            })
                            onOpened: {
                                TasksService.open(modelData.key)
                                ModuleService.requestPanel("board")
                            }
                        }
                    }
                }
            }

            // ── ONE DAY ─────────────────────────────────────────────────────

            DayTasks {
                anchors.fill: parent
                anchors.margins: 22
                day: month.picked
                opacity: month.picked !== "" ? 1 : 0
                visible: opacity > 0
                ink: ({
                    text: root.ink.text, muted: root.ink.muted, accent: root.ink.accent,
                    accentText: root.ink.accentText, raised: root.ink.raised,
                    red: Theme.red, rule: root.ink.dim
                })
                onBack: month.picked = ""

                Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }
            }
        }
    }

    // Album art at a useful size, with the transport under it.
    Component {
        id: mediaLarge

        Item {
            // As large as the room left after the text and the transport; sized
            // to the face's width it would push both out of a square face.
            ClippingRectangle {
                id: sleeve

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 22
                width: Math.min(parent.width - 44,
                                parent.height - 22 - 14 - 18 - info.implicitHeight)
                height: width
                radius: width * Theme.pictureCorner
                // None behind a picture: a player may send its logo on transparency.
                color: largeArt.visible ? "transparent" : root.ink.raised

                Image {
                    id: largeArt

                    anchors.fill: parent
                    source: MediaService.artUrl
                    visible: source != "" && status === Image.Ready
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 400
                    sourceSize.height: 400
                }

                Text {
                    anchors.centerIn: parent
                    visible: MediaService.artUrl === ""
                    text: "󰎇"
                    font.family: Theme.fontMono
                    font.pixelSize: 54
                    color: root.ink.muted
                }
            }

            ColumnLayout {
                id: info

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: sleeve.bottom
                anchors.bottom: parent.bottom
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.topMargin: 14
                anchors.bottomMargin: 18
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: MediaService.title !== "" ? MediaService.title
                        : (MediaService.available ? MediaService.identity : Tr.t("Nothing playing"))
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.DemiBold
                    color: root.ink.text
                }

                Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: MediaService.available ? MediaService.artist : Tr.t("no player")
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: root.ink.muted
                }

                Item { Layout.fillHeight: true }

                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 18
                    enabled: MediaService.available
                    opacity: MediaService.available ? 1 : 0.4

                    IconButton {

                        iconColor: root.ink.text
                        icon: "󰒮"
                        iconSize: 16
                        onClicked: MediaService.previous()
                    }

                    IconButton {

                        iconColor: root.ink.text
                        icon: MediaService.playing ? "󰏤" : "󰐊"
                        iconSize: 18
                        onClicked: MediaService.toggle()
                    }

                    IconButton {

                        iconColor: root.ink.text
                        icon: "󰒭"
                        iconSize: 16
                        onClicked: MediaService.next()
                    }
                }
            }
        }
    }

    // A note is its text at any size; see `NoteFace`.
    Component {
        id: notesLarge

        NoteFace { ink: root.ink; row: root.row; family: "4x4" }
    }

    // A picture of your own; see `PhotoFace`.
    Component {
        id: photoLarge

        PhotoFace { ink: root.ink; row: root.row; family: "4x4" }
    }

    // The 2×2 with its middle filled in: the next six tasks, soonest first,
    // each with its day and checkbox.
    Component {
        id: tasksLarge

        WidgetFace {

            ink: root.ink
            label: Tr.t("Tasks")
            reading: `${TasksService.pending}`
            note: TasksService.pending === 0
                ? (TasksService.count === 0 ? Tr.t("nothing yet") : Tr.t("all done"))
                : TasksService.summary
            tint: TasksService.overdue.length > 0 ? Theme.red : root.ink.text

            Text {
                anchors.centerIn: parent
                text: "󰄲"
                font.family: Theme.fontMono
                font.pixelSize: 30
                color: root.ink.text
            }

            body: [
                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    spacing: 2

                    Repeater {
                        model: ScriptModel {
                            values: TasksService.queue.slice(0, 6)
                            objectProp: "key"
                        }

                        TaskRow {
                            required property var modelData

                            width: parent.width
                            task: modelData
                            ink: ({
                                text: root.ink.text, muted: root.ink.muted, accent: root.ink.accent,
                                accentText: root.ink.accentText, raised: root.ink.raised, red: Theme.red
                            })
                            onOpened: {
                                TasksService.open(modelData.key)
                                ModuleService.requestPanel("board")
                            }
                        }
                    }
                }
            ]
        }
    }

    // The bars in a capsule; see `SpectrumFace`.
    Component {
        id: spectrumLarge

        SpectrumFace { ink: root.ink; row: root.row; family: "4x4" }
    }

    // The first pair charted across the middle, and the next ones under it.
    Component {
        id: marketsLarge

        WidgetFace {

            ink: root.ink
            label: MarketsService.lead ? `${MarketsService.lead.base}/${MarketsService.lead.quote}` : Tr.t("Markets")
            note: !MarketsService.lead
                ? (MarketsService.pairs.length === 0 ? Tr.t("nothing on the list") : Tr.t("no prices")
)
                : `${MarketsService.change(MarketsService.lead)} · ${MarketsService.lead.period}`
            noteTint: MarketsService.lead ? MarketsService.tint(MarketsService.lead) : root.ink.muted

            Text {
                anchors.centerIn: parent
                text: MarketsService.glyph(MarketsService.lead)
                font.family: Theme.fontMono
                font.pixelSize: 34
                color: root.ink.text
            }
            reading: MarketsService.price(MarketsService.lead)

            body: [
                Column {
                    id: marketsRows

                    anchors.fill: parent
                    spacing: 8

                    readonly property var rows: MarketsService.others.slice(0, 3)

                    Sparkline {
                        width: parent.width
                        height: parent.height - marketsRows.rows.length * 26
                        values: MarketsService.shape(MarketsService.lead)
                        stroke: MarketsService.tint(MarketsService.lead)
                        thickness: 2
                    }

                    Repeater {
                        model: ScriptModel {
                            values: marketsRows.rows
                        }

                        Item {
                            id: other

                            required property var modelData

                            width: parent.width
                            height: 18

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: `${other.modelData.base}/${other.modelData.quote}`
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                color: root.ink.muted
                            }

                            Text {
                                id: otherChange

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: 64
                                horizontalAlignment: Text.AlignRight
                                text: MarketsService.change(other.modelData)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLabel
                                font.features: { "tnum": 1 }
                                color: MarketsService.tint(other.modelData)
                            }

                            Text {
                                anchors.right: otherChange.left
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: MarketsService.price(other.modelData)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.DemiBold
                                font.features: { "tnum": 1 }
                                color: root.ink.text
                            }
                        }
                    }
                }
            ]
        }
    }

    // Today by the hour, and the three most used under it.
    Component {
        id: screenTimeLarge

        WidgetFace {
            ink: root.ink
            label: Tr.t("Screen time")
            reading: ScreenTimeService.duration(ScreenTimeService.todayTotal)
            note: ScreenTimeService.todayNote

            UsageRing {
                anchors.fill: parent
                anchors.margins: 4
                parts: ScreenTimeService.todayParts
                thickness: 5
                accent: root.ink.accent
                ink: root.ink.text
            }

            body: [
                Column {
                    id: screenTimeRows

                    anchors.fill: parent
                    spacing: 8

                    readonly property var rows: ScreenTimeService.todayDigest.apps.slice(0, 3)

                    UsageBars {
                        width: parent.width
                        height: parent.height - screenTimeRows.rows.length * 26
                        stacks: ScreenTimeService.todayDigest.stacks
                        ceiling: 3600
                        gap: 2
                        accent: root.ink.accent
                        ink: root.ink.text
                    }

                    Repeater {
                        model: screenTimeRows.rows

                        Item {
                            id: used

                            required property var modelData

                            width: parent.width
                            height: 18

                            Image {
                                id: usedIcon

                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                sourceSize: Qt.size(32, 32)
                                asynchronous: true
                                source: (used.modelData.icon ?? "") !== ""
                                    ? Theme.appIcon(used.modelData.icon) : ""
                            }

                            Text {
                                anchors.left: usedIcon.right
                                anchors.leftMargin: 8
                                anchors.right: usedTime.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                textFormat: Text.PlainText
                                text: used.modelData.name
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                color: root.ink.text
                            }

                            Text {
                                id: usedTime

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: ScreenTimeService.duration(used.modelData.seconds)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                font.features: { "tnum": 1 }
                                color: root.ink.muted
                            }
                        }
                    }
                }
            ]
        }
    }
}
