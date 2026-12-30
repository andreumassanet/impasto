// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B A T T E R Y   M O D U L E                                            │
// │   battery · charge ring, time remaining when open                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"
import "../widgets"

// The ring shows the charge; the detail adds what UPower knows beyond it, in
// one line, and the power profile of power-profiles-daemon, which the card can
// change.
Item {
    id: root

    property bool compact: false

    implicitWidth: holder.implicitWidth
    implicitHeight: holder.implicitHeight

    Loader {
        id: holder
        anchors.fill: parent
        sourceComponent: root.compact ? chip : detail
    }

    // Ring face; `ChipFace` draws the percentage beside it.
    Component {
        id: chip

        Item {
            BatteryWidget {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                size: Theme.capsuleHeight
            }
        }
    }

    Component {
        id: detail

        ModuleCard {
            title: BatteryService.stateWord
            // The time left, blank for a minute or two after the cable
            // changes; the draw; the health, where the cell reports it.
            subtitle: [
                BatteryService.span,
                BatteryService.watts > 0 ? `${BatteryService.watts.toFixed(1)} W` : "",
                BatteryService.healthKnown ? Tr.t("%1% health").arg(BatteryService.health) : ""
            ].filter(part => part !== "").join(" · ")
            figure: `${BatteryService.percent}%`
            figureColor: ModuleService.tintOf("battery")

            mark: RingIndicator {
                anchors.fill: parent
                thickness: Theme.cardGaugeLine
                progress: BatteryService.percent / 100
                fillColor: BatteryService.tint

                Behavior on fillColor { ColorAnimation { duration: Theme.durationMedium } }

                Icon {
                    anchors.centerIn: parent
                    name: BatteryService.charging ? "bolt" : BatteryService.icon
                    size: 40
                    active: true
                    color: BatteryService.tint
                }
            }

            // Only where power-profiles-daemon answers.
            Rise {
                order: 1
                visible: SystemService.powerAvailable
                width: parent.width
                height: Theme.segmentHeight

                SegmentedControl {
                    width: parent.width
                    stretch: true
                    labelled: true
                    onCard: false
                    options: SystemService.powerProfiles.map(profile =>
                        ({ id: profile.id, label: Tr.t(profile.label), icon: profile.icon }))
                    current: SystemService.powerProfile
                    onSelected: id => SystemService.setPowerProfile(id)
                }
            }
        }
    }
}
