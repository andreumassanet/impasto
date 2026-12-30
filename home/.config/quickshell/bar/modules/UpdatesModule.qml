// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   U P D A T E S   M O D U L E                                            │
// │   updates · pending count, installed in a terminal                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Pending update count; the detail lists the first few pending, when it was
// checked, and opens the packages panel. No upgrade button: pacman needs a
// terminal and a password, which the panel's Update provides.
Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    Component.onCompleted: UpdatesService.subscribe()
    Component.onDestruction: UpdatesService.release()

    ModuleCard {
        id: card

        reading: false
        title: {
            if (UpdatesService.count === 0)
                return Tr.t("Up to date")
            return UpdatesService.count === 1
                ? Tr.t("1 update") : Tr.t("%1 updates").arg(UpdatesService.count)
        }
        // Flag results from the fallback, which reads the last synced
        // database; checkupdates is current and needs no label.
        subtitle: {
            if (UpdatesService.checking)
                return Tr.t("Checking…")
            const parts = []
            if (UpdatesService.tool === "pacman")
                parts.push(Tr.t("as of the last sync"))
            if (UpdatesService.age !== "")
                parts.push(Tr.t("checked %1").arg(UpdatesService.age))
            return parts.join(" · ")
        }

        actions: RoundButton {
            icon: "refresh"
            available: !UpdatesService.checking
            onClicked: UpdatesService.refresh()
        }

        CardRows {
            // The first three, with the version each goes to.
            Repeater {
                model: UpdatesService.updates.slice(0, 3)

                CardFact {
                    required property var modelData

                    beside: true
                    icon: "package"
                    name: modelData.name
                    value: modelData.source === "aur" ? `${modelData.to} · AUR` : modelData.to
                }
            }

            // Modules can't reach the island, so this requests the panel,
            // opened on the updates list.
            JoinedRow {
                width: parent.width
                icon: "update"
                title: UpdatesService.count > 3 ? Tr.t("and %1 more").arg(UpdatesService.count - 3)
                    : Tr.t("Packages")
                active: UpdatesService.count > 0
                onClicked: {
                    PackagesService.view = "updates"
                    ModuleService.requestPanel("packages")
                }

                Icon {
                    name: "right"
                    size: Theme.iconMedium
                    color: Theme.textMuted
                }
            }
        }
    }
}
