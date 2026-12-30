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
}
