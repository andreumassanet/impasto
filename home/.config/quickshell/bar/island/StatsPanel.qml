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

// Four readings over the shape of their last minutes, and a tile per disk
// joined along the foot.
Item {
    id: root

    signal closed()

    readonly property bool warm: !!StatsService.temperature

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

        // ── STORAGE ─────────────────────────────────────────────────────────

        Rise {
            order: 4
            visible: disks.count > 0
            Layout.fillWidth: true
            Layout.preferredHeight: 78

            // Sideways past four, so a tile never gets too narrow to read.
            ListView {
                id: disks

                anchors.fill: parent
                orientation: ListView.Horizontal
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentWidth > width
                clip: interactive
                spacing: Theme.joinGap
                model: ScriptModel {
                    // Never the boot partition, unless it is filling up.
                    values: StatsService.disks.filter(entry => entry.used > 0.75 * entry.total
                        || ["/boot", "/efi", "/boot/efi"].indexOf(entry.target) < 0)
                    objectProp: "target"
                }

                delegate: Rectangle {
                    id: disk

                    required property var modelData
                    required property int index

                    readonly property int shown: Math.max(1, Math.min(4, disks.count))
                    readonly property bool first: disk.index === 0
                    readonly property bool last: disk.index === disks.count - 1
                    readonly property real fraction:
                        disk.modelData.total > 0 ? disk.modelData.used / disk.modelData.total : 0

                    width: (disks.width - (disk.shown - 1) * disks.spacing) / disk.shown
                    height: disks.height
                    topLeftRadius: disk.first ? Theme.radiusMedium : Theme.radiusJoin
                    bottomLeftRadius: topLeftRadius
                    topRightRadius: disk.last ? Theme.radiusMedium : Theme.radiusJoin
                    bottomRightRadius: topRightRadius
                    color: Theme.surfaceIn(QsWindow.window)

                    Icon {
                        id: drive

                        x: Theme.rowPadding
                        y: 16
                        name: "disk"
                        size: Theme.iconLarge
                        color: Theme.textMuted
                    }

                    Text {
                        anchors.left: drive.right
                        anchors.leftMargin: 10
                        anchors.right: free.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: drive.verticalCenter
                        elide: Text.ElideMiddle
                        textFormat: Text.PlainText
                        text: disk.modelData.target
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeRegular
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }

                    // Free space, not used: how much room is left.
                    Text {
                        id: free

                        anchors.right: parent.right
                        anchors.rightMargin: Theme.rowPadding
                        anchors.verticalCenter: drive.verticalCenter
                        textFormat: Text.PlainText
                        text: Tr.t("%1 free").arg(StatsService.bytes(disk.modelData.total - disk.modelData.used))
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.features: ({ "tnum": 1 })
                        color: Theme.textMuted
                    }

                    LoadBar {
                        x: Theme.rowPadding
                        y: 49
                        width: parent.width - 2 * x
                        height: 12
                        fraction: disk.fraction
                        // Warn above 90%.
                        fill: disk.fraction > 0.9 ? Theme.red
                            : disk.fraction > 0.75 ? Theme.yellow : Theme.accentFill
                    }
                }
            }
        }
    }
}
