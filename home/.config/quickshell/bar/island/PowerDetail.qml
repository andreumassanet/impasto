// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P O W E R   D E T A I L                                                │
// │   the power profile · every one the machine has, one press each          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../../theme"
import "../../services"

// Opened from the power tile, whose press goes between balanced and the last
// other profile picked: here every profile the daemon offers, the night
// light's presets in shape. Sizes are `SystemService`'s.
ColumnLayout {
    id: root

    signal back()

    spacing: Theme.detailGap

    DetailHeading {
        title: Tr.t("Power")
        detail: Tr.t(SystemService.powerLabel)
        onBack: root.back()
    }

    DetailSection {
        title: Tr.t("Profile")

        Repeater {
            model: SystemService.powerProfiles

            DetailChoice {
                required property var modelData

                text: `${modelData.icon}   ${Tr.t(modelData.label)}`
                chosen: SystemService.powerProfile === modelData.id
                onPicked: SystemService.setPowerProfile(modelData.id)
            }
        }
    }

    // On, each source keeps its own profile and the list above sets the one
    // in use.
    DetailSection {
        title: Tr.t("Charger")

        DetailChoice {
            text: Tr.t("One profile on the charger, one on battery")
            chosen: SettingsService.powerFollowsCharger
            onPicked: {
                SettingsService.set("powerFollowsCharger", !SettingsService.powerFollowsCharger)
                SystemService.followCharger()
            }
        }
    }

    Item { Layout.fillHeight: true }
}
