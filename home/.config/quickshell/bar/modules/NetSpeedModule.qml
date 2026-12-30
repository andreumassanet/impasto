// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N E T   S P E E D   M O D U L E                                        │
// │   the traffic · speed now, totals, the route out, recent history         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Download and upload on the chip (`ModuleService`); the detail charts both on
// one ceiling so the two compare, under the machine's address. Everything is
// `StatsService`'s sampler, which runs from boot. The connection itself is the
// network module's.
Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    readonly property real ceiling: Math.max(1024,
        ...StatsService.downHistory, ...StatsService.upHistory)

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
                    icon: "arrowdown"
                    title: Tr.t("Download")
                    reading: StatsService.rate(StatsService.networkDown)
                    series: StatsService.downHistory
                    maximum: root.ceiling
                    accent: Theme.accentInk
                }

                StatCard {
                    width: (card.width - Theme.panelGap) / 2
                    height: Theme.cardReading
                    icon: "arrowup"
                    title: Tr.t("Upload")
                    detail: StatsService.networkAddress !== "" ? StatsService.networkAddress : Tr.t("Offline")
                    reading: StatsService.rate(StatsService.networkUp)
                    series: StatsService.upHistory
                    maximum: root.ceiling
                    accent: Theme.textMuted
                }
            }
        }
    }
}
