// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D E V I C E S   M O D U L E                                            │
// │   the batteries of connected devices · a row each                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// The devices that report a battery (`DeviceService`), a level each. A chip on
// the bar opens it. Its height is declared in `ModuleService.openSize` from the
// number of devices.
Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    ModuleCard {
        id: card

        reading: false

        CardRows {
            Repeater {
                model: DeviceService.devices

                CardLimit {
                    required property var modelData

                    glyph: modelData.glyph
                    name: modelData.name
                    fraction: modelData.level
                    tint: modelData.level < 0.2 ? Theme.indicatorBad : Theme.indicatorGood
                    // The row prints the level itself; the note is only for charging.
                    note: modelData.charging ? Tr.t("Charging") : ""
                }
            }
        }
    }
}
