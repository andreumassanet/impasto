// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S T A T S   P A N E L                                                  │
// │   system statistics · load, memory and history                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// Four readings over the shape of their last minutes, and along the foot the
// graphics card, a tile per disk and, only when there are any, what failed.
Item {
    id: root

    signal closed()

    readonly property bool warm: !!StatsService.temperature

    Presence { service: StatsService }

    // A card that is asleep or does not say its load has no tile to fill.
    readonly property var feet: [
        ...StatsService.graphics.filter(card => card.asleep || card.load !== null)
            .map((card, index, cards) => ({
                key: card.id, icon: "gpu",
                title: cards.length > 1 ? `GPU ${index + 1}` : Tr.t("Graphics"),
                note: card.asleep ? Tr.t("Asleep") : `${card.load.toFixed(0)}%`,
                fraction: (card.load ?? 0) / 100, warns: false, names: ""
            })),
        // Never the boot partition, unless it is filling up.
        ...StatsService.disks.filter(entry => entry.used > 0.75 * entry.total
                || ["/boot", "/efi", "/boot/efi"].indexOf(entry.target) < 0)
            .map(entry => ({
                key: entry.target, icon: "disk", title: entry.target,
                // Free space, not used: how much room is left.
                note: Tr.t("%1 free").arg(StatsService.bytes(entry.total - entry.used)),
                fraction: entry.total > 0 ? entry.used / entry.total : 0, warns: true, names: ""
            })),
        ...(StatsService.failed.length === 0 ? [] : [{
            key: "failed", icon: "alert",
            title: Tr.t("Failed services"), note: "", fraction: 0, warns: false,
            names: StatsService.failed.map(name => name.replace(/\.service$/, "")).join(", ")
        }])
    ]

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: Theme.panelTop - Theme.panelPadding
        spacing: Theme.panelGap

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.panelGap

            // ── WHAT IT IS DOING ────────────────────────────────────────────

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: Theme.panelGap

                Rise {
                    order: 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    StatCard {
                        anchors.fill: parent
                        icon: "cpu"
                        title: Tr.t("Processor")
                        reading: `${StatsService.cpu.toFixed(0)}%`
                        detail: Tr.t("load %1").arg(StatsService.load[0].toFixed(2))
                        series: StatsService.cpuHistory

                        // Per core, because an average hides a single pinned core.
                        Row {
                            id: cores

                            readonly property int count: Math.max(1, StatsService.cores.length)
                            readonly property real bar: Math.min(10, (parent.width - (cores.count - 1) * spacing) / cores.count)

                            anchors.right: parent.right
                            height: parent.height
                            spacing: cores.count > 24 ? 2 : 4

                            Repeater {
                                model: cores.count

                                Rectangle {
                                    id: core

                                    required property int index

                                    readonly property real load: StatsService.cores[core.index] ?? 0

                                    width: cores.bar
                                    height: cores.height
                                    radius: Math.min(width / 2, 4)
                                    color: Theme.surfaceHoverIn(QsWindow.window)

                                    Rectangle {
                                        id: level

                                        property real share: Math.min(1, core.load / 100)

                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        height: Math.max(4, parent.height * level.share)
                                        radius: Math.min(parent.radius, height / 2)
                                        color: core.load > 80 ? Theme.red : Theme.accentFill

                                        Behavior on share { Fade {} }
                                        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                                    }
                                }
                            }
                        }
                    }
                }

                Rise {
                    order: 2
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    StatCard {
                        anchors.fill: parent
                        icon: "memory"
                        title: Tr.t("Memory")
                        reading: `${(StatsService.memoryFraction * 100).toFixed(0)}%`
                        detail: Tr.t("%1 of %2").arg(StatsService.bytes(StatsService.memoryUsed))
                            .arg(StatsService.bytes(StatsService.memoryTotal))
                        series: StatsService.memoryHistory
                        accent: Theme.green

                        // Once there is any to speak of.
                        Column {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            visible: StatsService.swapFraction >= 0.01
                            width: Math.min(parent.width, 116)
                            spacing: 6

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignRight
                                textFormat: Text.PlainText
                                text: Tr.t("Swap %1").arg(StatsService.bytes(StatsService.swapUsed))
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLabel
                                font.features: ({ "tnum": 1 })
                                color: Theme.textMuted
                            }

                            LoadBar {
                                width: parent.width
                                height: 6
                                fraction: StatsService.swapFraction
                                fill: Theme.yellow
                            }
                        }
                    }
                }
            }

            // ── WHAT IT COSTS, WHAT IT MOVES ────────────────────────────────

            // The network takes the whole column where nothing reads a
            // temperature.
            Item {
                id: aside

                readonly property real half: (height - Theme.panelGap) / 2

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1

                Rise {
                    order: 1
                    width: aside.width
                    height: aside.half
                    visible: root.warm

                    StatCard {
                        anchors.fill: parent
                        icon: "thermometer"
                        title: Tr.t("Temperature")
                        reading: root.warm ? `${StatsService.temperature.celsius}°` : "—"
                        detail: StatsService.thermalWord
                        // Degrees have no natural ceiling worth drawing against,
                        // so the line scales to the range actually seen.
                        maximum: 0
                        series: StatsService.temperatureHistory
                        accent: root.warm && StatsService.temperature.celsius > 80 ? Theme.red : Theme.yellow
                    }
                }

                Rise {
                    order: 3
                    y: root.warm ? aside.half + Theme.panelGap : 0
                    width: aside.width
                    height: aside.height - y

                    StatCard {
                        anchors.fill: parent
                        icon: "traffic"
                        title: Tr.t("Network")
                        reading: StatsService.rate(StatsService.networkDown)
                        detail: `↑ ${StatsService.rate(StatsService.networkUp)}`
                        maximum: 0
                        series: StatsService.downHistory
                        against: StatsService.upHistory
                    }
                }
            }
        }

        // ── THE FOOT ────────────────────────────────────────────────────────

        Rise {
            order: 4
            visible: feet.count > 0
            Layout.fillWidth: true
            Layout.preferredHeight: 78

            // Sideways past four, so a tile never gets too narrow to read.
            ListView {
                id: feet

                anchors.fill: parent
                orientation: ListView.Horizontal
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentWidth > width
                clip: interactive
                spacing: Theme.joinGap
                model: ScriptModel {
                    values: root.feet
                    objectProp: "key"
                }

                delegate: Rectangle {
                    id: foot

                    required property var modelData
                    required property int index

                    readonly property int shown: Math.max(1, Math.min(4, feet.count))
                    readonly property bool first: foot.index === 0
                    readonly property bool last: foot.index === feet.count - 1
                    readonly property bool broken: foot.modelData.key === "failed"

                    width: (feet.width - (foot.shown - 1) * feet.spacing) / foot.shown
                    height: feet.height
                    topLeftRadius: foot.first ? Theme.radiusMedium : Theme.radiusJoin
                    bottomLeftRadius: topLeftRadius
                    topRightRadius: foot.last ? Theme.radiusMedium : Theme.radiusJoin
                    bottomRightRadius: topRightRadius
                    color: Theme.surfaceIn(QsWindow.window)

                    Icon {
                        id: drive

                        x: Theme.rowPadding
                        y: 16
                        name: foot.modelData.icon
                        size: Theme.iconLarge
                        color: foot.broken ? Theme.red : Theme.textMuted
                    }

                    Text {
                        anchors.left: drive.right
                        anchors.leftMargin: 10
                        anchors.right: free.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: drive.verticalCenter
                        elide: Text.ElideMiddle
                        textFormat: Text.PlainText
                        text: foot.modelData.title
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeRegular
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }

                    Text {
                        id: free

                        anchors.right: parent.right
                        anchors.rightMargin: Theme.rowPadding
                        anchors.verticalCenter: drive.verticalCenter
                        textFormat: Text.PlainText
                        text: foot.modelData.note
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.features: ({ "tnum": 1 })
                        color: Theme.textMuted
                    }

                    Text {
                        x: Theme.rowPadding
                        y: 46
                        visible: foot.broken
                        width: parent.width - 2 * x
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: foot.modelData.names
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textMuted
                    }

                    LoadBar {
                        visible: !foot.broken
                        x: Theme.rowPadding
                        y: 49
                        width: parent.width - 2 * x
                        height: 12
                        fraction: foot.modelData.fraction
                        // A disk warns above 90%.
                        fill: !foot.modelData.warns || foot.modelData.fraction <= 0.75 ? Theme.accentFill
                            : foot.modelData.fraction > 0.9 ? Theme.red : Theme.yellow
                    }
                }
            }
        }
    }
}
