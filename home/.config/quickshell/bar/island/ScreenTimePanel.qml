// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S C R E E N   T I M E   P A N E L                                      │
// │   screen time · a day, a week or a month of what was in front            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// The time and how it compares over a chart of when, and beside it what took
// it, whose bars wear the shade their group has in the chart. A bar of the
// week or the month opens that day.
ColumnLayout {
    id: root

    signal closed()

    readonly property var report: ScreenTimeService.report
    readonly property string view: ScreenTimeService.view
    readonly property bool daily: root.view === "day"

    // What the pointer is on, said in the chart's corner.
    property string readout: ""

    // Apps or groups in the list on the right.
    property bool byGroup: false

    spacing: Theme.panelGap

    Component.onCompleted: {
        ScreenTimeService.subscribe()
        root.forceActiveFocus()
    }
    Component.onDestruction: ScreenTimeService.release()

    Keys.onLeftPressed: if (ScreenTimeService.canGoBack) ScreenTimeService.step(-1)
    Keys.onRightPressed: if (ScreenTimeService.canGoForward) ScreenTimeService.step(1)

    component Muted: Text {
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLabel
        font.features: ({ "tnum": 1 })
        color: Theme.textMuted
    }

    // A group's shade, off the accent that reads on black.
    function shade(rank: int): color {
        return Theme.rankColorIn(rank, Theme.accentInk, Theme.text)
    }

    // ── WORDS ───────────────────────────────────────────────────────────────

    function dayName(day: string): string {
        const today = ScreenTimeService.today()
        const date = ScreenTimeService.dateOf(day)
        if (day === today)
            return Tr.t("Today")
        const yesterday = new Date()
        yesterday.setDate(yesterday.getDate() - 1)
        if (day === ScreenTimeService.key(yesterday))
            return Tr.t("Yesterday")
        return Tr.date(date, "dddd d MMMM")
    }

    readonly property string periodName: {
        if (!root.report)
            return ""
        if (root.daily)
            return root.dayName(root.report.date)
        const from = ScreenTimeService.dateOf(root.report.from)
        const to = ScreenTimeService.dateOf(root.report.to)
        if (root.view === "month")
            return Tr.date(from, "MMMM yyyy")
        if (ScreenTimeService.current)
            return Tr.t("This week")
        return from.getMonth() === to.getMonth()
            ? `${from.getDate()} – ${Tr.date(to, "d MMMM")}`
            : `${Tr.date(from, "d MMM")} – ${Tr.date(to, "d MMM")}`
    }

    // The day against the week before it; a week or a month against the last.
    readonly property string comparison: {
        if (!root.report)
            return ""
        if (root.daily)
            return ScreenTimeService.against(root.report.total, root.report.baseline)
        const before = root.report.previousAverage
        if (before <= 0)
            return ""
        const change = Math.round((root.report.average - before) / before * 100)
        const last = Tr.t(root.view === "week" ? "than last week" : "than last month")
        return `${Math.abs(change)}% ${Tr.t(change >= 0 ? "more" : "less")} ${last}`
    }

    readonly property bool rising: root.report
        ? (root.daily ? root.report.total > root.report.baseline
            : root.report.average > root.report.previousAverage)
        : false

    // ── HEAD ────────────────────────────────────────────────────────────────

    Rise {
        order: 0
        implicitWidth: 0
        implicitHeight: 0
        Layout.topMargin: Theme.panelTop - Theme.panelPadding
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.panelHeader

        RowLayout {
            anchors.fill: parent
            spacing: Theme.panelGap

            Text {
                Layout.leftMargin: 6
                Layout.fillWidth: true
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: root.periodName.charAt(0).toUpperCase() + root.periodName.slice(1)
                font.family: Theme.fontDisplay
                font.pixelSize: Theme.fontSizeTitle
                font.weight: Font.DemiBold
                color: Theme.text
            }

            SegmentedControl {
                onCard: false
                options: [
                    { id: "day", label: Tr.t("Day") },
                    { id: "week", label: Tr.t("Week") },
                    { id: "month", label: Tr.t("Month") }
                ]
                current: root.view
                onSelected: id => ScreenTimeService.show(id, ScreenTimeService.date)
            }

            RoundButton {
                icon: "left"
                available: ScreenTimeService.canGoBack
                onClicked: ScreenTimeService.step(-1)
            }

            RoundButton {
                icon: "right"
                available: ScreenTimeService.canGoForward
                onClicked: ScreenTimeService.step(1)
            }
        }
    }

    // ── BODY ────────────────────────────────────────────────────────────────

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Theme.panelGap

        Rise {
            order: 1
            implicitWidth: 0
            implicitHeight: 0
            Layout.fillWidth: true
            Layout.fillHeight: true

            Card {
                anchors.fill: parent

                ColumnLayout {
                    anchors.fill: parent
                    visible: !ScreenTimeService.empty
                    spacing: 10

                    // The figure, what it is measured against, and the time
                    // under the pointer.
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                id: figure

                                textFormat: Text.PlainText
                                text: root.report
                                    ? ScreenTimeService.duration(root.daily ? root.report.total : root.report.average)
                                    : " "
                                font.family: Theme.fontDisplay
                                font.pixelSize: Theme.fontSizeFigure
                                font.weight: Font.DemiBold
                                font.features: ({ "tnum": 1 })
                                color: Theme.text
                            }

                            Muted {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignBaseline
                                text: root.daily ? "" : Tr.t("a day")
                                font.pixelSize: Theme.fontSizeRegular
                            }

                            Muted {
                                Layout.alignment: Qt.AlignBaseline
                                text: root.readout
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.text
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            visible: root.comparison !== ""

                            Icon {
                                name: root.rising ? "arrowup" : "arrowdown"
                                size: Theme.iconSmall
                                color: Theme.textMuted
                            }

                            Muted {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: root.comparison
                                font.pixelSize: Theme.fontSizeSmall
                            }
                        }
                    }

                    Chart {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.topMargin: 4
                    }

                    Row {
                        Layout.topMargin: 4
                        spacing: 24

                        Fact {
                            name: Tr.t(root.daily ? "First use" : "Total")
                            value: !root.report ? "—"
                                : !root.daily ? ScreenTimeService.duration(root.report.total)
                                : root.report.first > 0 ? ScreenTimeService.clock(root.report.first) : "—"
                        }

                        Fact {
                            name: Tr.t("Unlocks")
                            value: root.report ? String(root.report.unlocks) : "—"
                        }

                        Fact {
                            name: Tr.t("Notifications")
                            value: root.report ? String(root.report.notifications) : "—"
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    visible: ScreenTimeService.empty
                    width: parent.width * 0.8
                    spacing: 12

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: "hourglass"
                        size: Theme.iconHuge
                        color: Theme.textFaint
                    }

                    Muted {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: Tr.t("Screen time counts from now on, while the session is in use. Come back in a while.")
                        font.pixelSize: Theme.fontSizeRegular
                    }
                }
            }
        }

        // ── MOST USED ───────────────────────────────────────────────────────

        Rise {
            order: 2
            implicitWidth: 0
            implicitHeight: 0
            Layout.preferredWidth: 292
            Layout.fillHeight: true

            Item {
                id: most

                readonly property var entries: root.byGroup ? ScreenTimeService.categories : ScreenTimeService.apps

                anchors.fill: parent

                SegmentedControl {
                    width: parent.width
                    stretch: true
                    onCard: false
                    options: [
                        { id: "apps", label: Tr.t("Apps") },
                        { id: "groups", label: Tr.t("Groups") }
                    ]
                    current: root.byGroup ? "groups" : "apps"
                    onSelected: id => root.byGroup = id === "groups"
                }

                // The rows share the height; what a short list cannot fill
                // without gaping is ground of the same list.
                Column {
                    id: used

                    readonly property int count: Math.min(ScreenTimeService.listed, most.entries.length)
                    readonly property real room: most.height - y
                    readonly property real rowHeight: Math.min(1.6 * Theme.rowHeight,
                        (used.room - (used.count - 1) * Theme.joinGap) / Math.max(1, used.count))
                    readonly property real spare: used.room - used.count * (used.rowHeight + Theme.joinGap)

                    y: Theme.segmentHeight + Theme.panelGap
                    width: parent.width
                    spacing: Theme.joinGap

                    Repeater {
                        model: most.entries.slice(0, ScreenTimeService.listed)

                        UsageRow {
                            required property var modelData
                            required property int index

                            width: parent.width
                            height: used.rowHeight
                            entry: modelData
                            group: root.byGroup
                            first: index === 0
                            last: index === used.count - 1 && used.spare <= 0
                            maximum: most.entries[0]?.seconds ?? 1
                        }
                    }

                    Rectangle {
                        visible: used.spare > 0
                        width: parent.width
                        height: Math.max(0, used.spare)
                        topLeftRadius: used.count === 0 ? Theme.radiusMedium : Theme.radiusJoin
                        topRightRadius: topLeftRadius
                        bottomLeftRadius: Theme.radiusMedium
                        bottomRightRadius: Theme.radiusMedium
                        color: Theme.surfaceIn(QsWindow.window)
                    }
                }
            }
        }
    }

    // A figure under the chart: its name, and the number.
    component Fact: Row {
        id: fact

        property string name: ""
        property string value: ""

        spacing: 6

        Muted {
            text: fact.name
            font.pixelSize: Theme.fontSizeSmall
        }

        Muted {
            text: fact.value
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: Theme.text
        }
    }

    // One application or group: what it is, a bar against the first, the time.
    component UsageRow: Rectangle {
        id: usage

        property var entry: ({})
        property bool group: false
        property real maximum: 1
        property bool first: false
        property bool last: false

        readonly property int rank: usage.group
            ? ScreenTimeService.ranked.indexOf(usage.entry.id)
            : ScreenTimeService.ranked.indexOf(usage.entry.category)

        topLeftRadius: usage.first ? Theme.radiusMedium : Theme.radiusJoin
        topRightRadius: topLeftRadius
        bottomLeftRadius: usage.last ? Theme.radiusMedium : Theme.radiusJoin
        bottomRightRadius: bottomLeftRadius
        color: Theme.surfaceIn(QsWindow.window)

        Item {
            id: badge

            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 26
            height: 26

            Image {
                id: icon

                anchors.fill: parent
                visible: !usage.group && status === Image.Ready
                source: !usage.group && (usage.entry.icon ?? "") !== ""
                    ? Theme.appIcon(usage.entry.icon) : ""
                sourceSize: Qt.size(52, 52)
                asynchronous: true
            }

            Rectangle {
                anchors.centerIn: parent
                width: usage.group ? 12 : parent.width
                height: width
                visible: !icon.visible
                radius: usage.group ? width / 2 : Theme.radiusCap
                color: usage.group ? root.shade(usage.rank) : Theme.surfaceHoverIn(QsWindow.window)

                Text {
                    anchors.centerIn: parent
                    visible: !usage.group
                    textFormat: Text.PlainText
                    text: (usage.entry.name ?? "?").charAt(0).toUpperCase()
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.text
                }
            }
        }

        Text {
            anchors.left: badge.right
            anchors.leftMargin: 12
            anchors.right: time.left
            anchors.rightMargin: 10
            y: parent.height / 2 - height + 1
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: usage.group ? Tr.t(usage.entry.name) : usage.entry.name
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            font.weight: Font.Medium
            color: Theme.text
        }

        Muted {
            id: time

            anchors.right: parent.right
            anchors.rightMargin: Theme.rowPadding
            y: parent.height / 2 - height + 1
            text: ScreenTimeService.duration(usage.entry.seconds)
            font.pixelSize: Theme.fontSizeSmall
        }

        Item {
            anchors.left: badge.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: Theme.rowPadding
            y: parent.height / 2 + 8
            height: 4

            Rectangle {
                property real share: usage.entry.seconds / Math.max(1, usage.maximum)

                width: Math.max(height, parent.width * share)
                height: parent.height
                radius: 2
                color: root.shade(usage.rank)

                Behavior on share { Fade {} }
            }
        }
    }

    // ── CHART ───────────────────────────────────────────────────────────────

    // A bar per hour of the day, or per day of the week or the month, stacked
    // by group, with the daily average dashed across a week or a month.
    component Chart: Item {
        id: chart

        readonly property var stacks: ScreenTimeService.stacks
        readonly property int count: chart.stacks.length
        readonly property real gap: root.daily ? 4 : root.view === "week" ? 14 : 3
        readonly property real slot: (plot.width + chart.gap) / Math.max(1, chart.count)
        readonly property real average: !root.daily && root.report ? root.report.average : 0

        // An hour holds an hour; a day is scaled to the busiest, in whole hours.
        readonly property real ceiling: {
            if (root.daily)
                return 3600
            let most = chart.average
            for (const parts of chart.stacks)
                most = Math.max(most, parts.reduce((a, b) => a + b, 0))
            return Math.max(3600, Math.ceil(most * 1.08 / 3600) * 3600)
        }

        property int hovered: -1

        function bucketDay(index: int): string {
            const date = ScreenTimeService.dateOf(root.report.from)
            date.setDate(date.getDate() + index)
            return ScreenTimeService.key(date)
        }

        function label(index: int): string {
            if (root.daily)
                return index % 6 === 0 ? String(index).padStart(2, "0") : ""
            const date = ScreenTimeService.dateOf(chart.bucketDay(index))
            if (root.view === "week")
                return Tr.date(date, "ddd")
            const day = date.getDate()
            return day === 1 || day % 5 === 0 ? String(day) : ""
        }

        function describe(index: int): string {
            if (index < 0 || index >= chart.count || !root.report)
                return ""
            const seconds = chart.stacks[index].reduce((a, b) => a + b, 0)
            const when = root.daily
                ? `${String(index).padStart(2, "0")}:00`
                : Tr.date(ScreenTimeService.dateOf(chart.bucketDay(index)), "ddd d")
            return `${when} · ${ScreenTimeService.duration(seconds)}`
        }

        Binding {
            target: root
            property: "readout"
            value: chart.describe(chart.hovered)
        }

        Item {
            id: plot

            anchors.fill: parent
            anchors.bottomMargin: 20

            Repeater {
                model: chart.count

                Item {
                    id: bar

                    required property int index

                    readonly property var parts: chart.stacks[bar.index] ?? []

                    x: bar.index * chart.slot
                    width: chart.slot - chart.gap
                    height: plot.height
                    opacity: chart.hovered < 0 || chart.hovered === bar.index ? 1 : 0.6

                    Behavior on opacity { Fade { duration: Theme.durationFast } }

                    Rectangle {
                        anchors.fill: parent
                        radius: Math.min(Theme.radiusJoin, width / 2)
                        color: Theme.surfaceHoverIn(QsWindow.window)
                        opacity: 0.6
                    }

                    // Bottom up: the first group on the floor, the rest on top.
                    Column {
                        anchors.bottom: parent.bottom
                        width: parent.width

                        Repeater {
                            model: bar.parts.length

                            Rectangle {
                                required property int index

                                readonly property int rank: bar.parts.length - 1 - index
                                property real share: Math.min(1, (bar.parts[rank] ?? 0) / chart.ceiling)

                                width: bar.width
                                height: Math.round(plot.height * share)
                                color: root.shade(rank < ScreenTimeService.shades ? rank : -1)

                                Behavior on share { Fade {} }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.leftMargin: -chart.gap / 2
                        anchors.rightMargin: -chart.gap / 2
                        hoverEnabled: true
                        cursorShape: root.daily ? Qt.ArrowCursor : Qt.PointingHandCursor
                        onEntered: chart.hovered = bar.index
                        onExited: if (chart.hovered === bar.index) chart.hovered = -1
                        onClicked: {
                            if (root.daily)
                                return
                            // The bars move under a still pointer.
                            chart.hovered = -1
                            ScreenTimeService.show("day", chart.bucketDay(bar.index))
                        }
                    }
                }
            }

            Shape {
                id: line

                readonly property real level: plot.height * (1 - chart.average / chart.ceiling)

                anchors.fill: parent
                visible: chart.average > 0

                ShapePath {
                    strokeColor: Theme.textMuted
                    strokeWidth: 1
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [3, 3]
                    fillColor: "transparent"
                    startX: 0
                    startY: line.level

                    PathLine { x: plot.width; y: line.level }
                }
            }
        }

        Repeater {
            model: chart.count

            Muted {
                required property int index

                y: chart.height - height
                x: index * chart.slot + (chart.slot - chart.gap - width) / 2
                text: chart.label(index)
            }
        }
    }
}
