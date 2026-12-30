// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S C R E E N   T I M E   M O D U L E                                    │
// │   screen time · today on the chip; the hours and the most used           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Today's total on the chip. The detail is the day in brief — the ring by
// group, the hours, the three most used — and opens the whole panel.
Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    Component.onCompleted: ScreenTimeService.follow()
    Component.onDestruction: ScreenTimeService.unfollow()

    ModuleCard {
        id: card

        figure: ScreenTimeService.duration(ScreenTimeService.todayTotal)
        title: Tr.t("Today")
        subtitle: ScreenTimeService.todayLead ? ScreenTimeService.todayAgainst : ScreenTimeService.todayNote

        mark: UsageRing {
            anchors.fill: parent
            parts: ScreenTimeService.todayParts
            thickness: Theme.cardGaugeLine

            Icon {
                anchors.centerIn: parent
                name: "hourglass"
                size: 36
                active: true
            }
        }

        Rise {
            order: 1
            width: parent.width
            height: Theme.cardStrip

            Card {
                width: parent.width
                height: parent.height

                UsageBars {
                    anchors.fill: parent
                    stacks: ScreenTimeService.todayDigest.stacks
                    ceiling: 3600
                    gap: 3
                }
            }
        }

        // Modules can't reach the island, so this requests the panel.
        CardRows {
            order: 2
            title: Tr.t("Most used")
            action: Tr.t("Open")
            onActed: ModuleService.requestPanel("screentime")

            Repeater {
                model: ScreenTimeService.todayDigest.apps.slice(0, 3)

                CardFact {
                    required property var modelData

                    beside: true
                    name: modelData.name
                    value: ScreenTimeService.duration(modelData.seconds)
                }
            }

            CardFact {
                visible: ScreenTimeService.todayDigest.apps.length === 0
                name: ScreenTimeService.todayNote
            }
        }
    }
}
