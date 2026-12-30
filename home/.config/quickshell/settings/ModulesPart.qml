// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M O D U L E S   P A R T                                                │
// │   module chips · appearance and bar contents                             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"
import "../services"
import "../components"

// The Layout part of the bar's page: the bar itself, arranged (`LayoutEditor`),
// then how every piece on it reads, shown on that same bar. Settings that
// belong to individual modules are on the Modules page.
ColumnLayout {
    id: root

    // Another part of the page, by its id.
    signal partRequested(string part)

    // The editor draws its own surfaces: the bar, which is this part's preview,
    // and the catalogue under it.
    LayoutEditor {
        Layout.fillWidth: true
        onPartRequested: part => root.partRequested(part)
    }

    // Every piece follows these unless it was given its own on the bar above.
    SettingGroup {
        title: Tr.t("Every piece")
        note: Tr.t("One picked on the bar above can have a look of its own.")

        SettingRow {
            label: Tr.t("Shape")

            SegmentedControl {
                options: SettingsService.chipShapes.map(
                    entry => ({ id: entry.id, label: Tr.t(entry.label) }))
                current: SettingsService.chipShape
                onSelected: id => SettingsService.set("chipShape", id)
            }
        }

        SettingRow {
            label: Tr.t("Figure")

            SegmentedControl {
                options: SettingsService.chipFigures.map(
                    entry => ({ id: entry.id, label: Tr.t(entry.label) }))
                current: SettingsService.chipFigure
                onSelected: id => SettingsService.set("chipFigure", id)
            }
        }

        // Only a figure that waits for the pointer has somewhere to choose.
        SettingRow {
            label: Tr.t("Where it opens")
            locked: SettingsService.chipFigure !== "hover"
            reason: Tr.t("Only for a figure on hover")

            SegmentedControl {
                options: SettingsService.chipHovers.map(
                    entry => ({ id: entry.id, label: Tr.t(entry.label) }))
                current: SettingsService.chipHover
                onSelected: id => SettingsService.set("chipHover", id)
            }
        }
    }
}
