// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W I D G E T S   S E C T I O N                                          │
// │   desktop · arranging, the widgets' look, and when they leave            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../theme"
import "../services"
import "../components"

// The desktop under the windows: the way into arranging it, the look every
// widget follows unless it has its own, and what leaves when a window opens.
// Widgets are placed, resized and styled on the desktop itself; this page
// only enters that mode.
SettingsSection {
    id: root

    // Unused: this page has no parts, but `SettingsPanel` sets it on all pages.
    property string tab: ""

    // `SettingsPanel` closes the window on this.
    signal arranging()

    SettingGroup {
        SettingRow {
            label: Tr.t("Arrange the desktop")
            reading: DesktopService.widgets.length > 0
                ? `${DesktopService.widgets.length} ${Tr.t("on the wallpaper")}`
                : Tr.t("Nothing on the wallpaper yet")

            PillButton {
                text: Tr.t("Edit")
                icon: "widgets"
                active: true
                onClicked: {
                    // The card opens on the screen this window is on.
                    DesktopService.edit(true, root.QsWindow.window?.screen?.name
                        || MonitorService.effectivePrimaryName)
                    root.arranging()
                }
            }
        }
    }

    // Every widget follows these unless it was given an opacity of its own.
    SettingGroup {
        title: Tr.t("Look")

        GroundRow {
            key: "desktopGround"
        }

        SettingSlider {
            label: Tr.t("Opacity")
            value: SettingsService.desktopOpacity
            from: 0
            to: 100
            stepSize: 5
            unit: "%"
            onMoved: value => SettingsService.set("desktopOpacity", Math.round(value))
        }

        SettingRow {
            label: Tr.t("Shadow")

            ToggleSwitch {
                checked: SettingsService.widgetShadow
                onToggled: checked => SettingsService.set("widgetShadow", checked)
            }
        }
    }

    SettingGroup {
        title: Tr.t("While a window is open")

        SettingRow {
            label: Tr.t("Hide the notes on the edges")

            ToggleSwitch {
                checked: SettingsService.deckOnEmpty
                onToggled: checked => SettingsService.set("deckOnEmpty", checked)
            }
        }

        SettingRow {
            label: Tr.t("Hide the spectrum")

            ToggleSwitch {
                checked: SettingsService.spectrumOnEmpty
                onToggled: checked => SettingsService.set("spectrumOnEmpty", checked)
            }
        }
    }
}
