// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P O W E R   D E T A I L                                                │
// │   the power profile · every one the machine has, one press each          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Opened from the power tile, whose press goes between balanced and the last
// other profile picked: here every profile the daemon offers. Sizes are
// `SystemService`'s.
DetailPage {
    id: root

    readonly property var notes: ({
        "power-saver": Tr.t("Quieter, and longer on the battery"),
        "balanced": Tr.t("The machine decides"),
        "performance": Tr.t("As fast as it goes")
    })

    title: Tr.t("Power")
    detail: Tr.t(SystemService.powerLabel)

    Rise {
        order: 1
        width: parent.width

        Column {
            width: parent.width
            spacing: Theme.joinGap

            Repeater {
                model: SystemService.powerProfiles

                ChoiceRow {
                    required property var modelData
                    required property int index

                    place: index
                    count: SystemService.powerProfiles.length
                    icon: modelData.icon
                    title: Tr.t(modelData.label)
                    detail: root.notes[modelData.id] ?? ""
                    active: SystemService.powerProfile === modelData.id
                    onClicked: SystemService.setPowerProfile(modelData.id)
                }
            }
        }
    }

    // On, the charger and the battery each keep the profile picked with them.
    Rise {
        order: 2
        width: parent.width
        visible: SystemService.portable

        DetailSection {
            y: Theme.panelGap
            title: Tr.t("Change with the charger")

            aside: ToggleSwitch {
                checked: SettingsService.powerFollowsCharger
                onToggled: {
                    SettingsService.set("powerFollowsCharger", !SettingsService.powerFollowsCharger)
                    SystemService.followCharger()
                }
            }
        }
    }
}
