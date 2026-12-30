// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S T A T S   M O D U L E                                                │
// │   system load · ring, sparklines when open                               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// CPU load on the chip; the detail shows CPU and memory with recent history.
// Cores, disks and temperatures are in the stats panel. The ring steps through
// the indicator hues like the battery's.
Item {
    id: root

    property bool compact: false

    implicitWidth: holder.implicitWidth
    implicitHeight: holder.implicitHeight

    readonly property color loadTint: {
        if (StatsService.cpu >= 90)
            return Theme.indicatorBad
        if (StatsService.cpu >= 70)
            return Theme.indicatorWarn
        return Theme.indicator
    }

    Loader {
        id: holder
        anchors.fill: parent
        sourceComponent: root.compact ? chip : detail
    }

    Component {
        id: chip

        Item {
            RingIndicator {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.capsuleHeight
                height: Theme.capsuleHeight
                thickness: 2.5
                progress: StatsService.cpu / 100
                trackColor: Theme.indicatorDim
                fillColor: root.loadTint

                Behavior on fillColor {
                    ColorAnimation { duration: Theme.durationMedium }
                }

                Icon {
                    anchors.centerIn: parent
                    name: "cpu"
                    size: Math.round(Theme.capsuleHeight * 0.5)
                    color: Theme.indicator
                }
            }
        }
    }

    Component {
        id: detail

        ModuleCard {
            id: card

            reading: false

            Rise {
                order: 1
                width: parent.width
                height: Theme.cardReading

                Row {
                    spacing: Theme.panelGap

                    StatCard {
                        width: (card.width - Theme.panelGap) / 2
                        height: Theme.cardReading
                        icon: "cpu"
                        title: Tr.t("Processor")
                        reading: StatsService.ready ? `${StatsService.cpu.toFixed(0)}%` : "—"
                        detail: StatsService.temperature ? `${StatsService.temperature.celsius}°` : ""
                        series: StatsService.cpuHistory
                        accent: root.loadTint === Theme.indicator ? Theme.accentInk : root.loadTint
                    }

                    StatCard {
                        width: (card.width - Theme.panelGap) / 2
                        height: Theme.cardReading
                        icon: "memory"
                        title: Tr.t("Memory")
                        reading: StatsService.memoryTotal > 0
                            ? `${Math.round(StatsService.memoryFraction * 100)}%` : "—"
                        detail: StatsService.bytes(StatsService.memoryUsed)
                        series: StatsService.memoryHistory
                        accent: Theme.indicatorGood
                    }
                }
            }
        }
    }
}
