// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I N P U T   S E C T I O N                                              │
// │   keyboard and pointer settings                                          │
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

// Keyboard and pointer. Stored in the shell's settings and pushed to Hyprland
// at login and after every reload; `hypr/modules/input.lua` holds the
// defaults.
SettingsSection {
    id: root

    // Unused: this page has no parts, but `SettingsPanel` sets it on all pages.
    property string tab: ""

    Component.onCompleted: {
        CompositorService.load()
        CompositorService.loadLayouts()
        CompositorService.loadShake()
    }

    // The `grp:` one is the switch key's; any other came from a file of the
    // user's and is kept.
    readonly property var keyboardOptions:
        CompositorService.value("input:kb_options", "").split(",").filter(entry => entry !== "")

    readonly property int layoutCount: CompositorService.chosenLayouts.length

    SettingGroup {
        title: Tr.t("Keyboard")

        LayoutPicker {
            chosen: CompositorService.chosenLayouts
            onChanged: ids => CompositorService.chooseLayouts(ids)
        }

        // Locked rather than hidden while only one layout is loaded.
        SettingRow {
            label: Tr.t("Switch between them")
            locked: root.layoutCount <= 1
            reason: Tr.t("Only one layout is loaded")

            SegmentedControl {
                options: CompositorService.layoutSwitches.map(
                    entry => ({ id: entry.id, label: Tr.t(entry.label) }))
                current: root.keyboardOptions.find(entry => entry.startsWith("grp:")) ?? ""
                onSelected: id => CompositorService.remember("input:kb_options",
                    root.keyboardOptions.filter(entry => !entry.startsWith("grp:"))
                        .concat(id !== "" ? [id] : []).join(","))
            }
        }

        SettingSlider {
            label: Tr.t("Key repeat rate")
            value: CompositorService.value("input:repeat_rate", 40)
            from: 10
            to: 60
            unit: "/s"
            onMoved: value => CompositorService.remember("input:repeat_rate", Math.round(value))
        }

        SettingRow {
            label: Tr.t("On-screen keyboard")
            reading: SettingsService.osk ? Tr.t("Shown and hidden by its key, in Keys") : ""

            ToggleSwitch {
                checked: SettingsService.osk
                onToggled: checked => SettingsService.set("osk", checked)
            }
        }
    }

    SettingGroup {
        title: Tr.t("Pointer")

        // Zero is the device's own speed.
        SettingSlider {
            label: Tr.t("Sensitivity")
            value: CompositorService.value("input:sensitivity", 0)
            from: -1
            to: 1
            stepSize: 0.05
            decimals: 2
            onMoved: value => CompositorService.remember("input:sensitivity", value.toFixed(2))
        }

        SettingRow {
            label: Tr.t("Cursor colour")

            SettingColours {
                current: SettingsService.cursorColor
                onChosen: id => SettingsService.set("cursorColor", id)
            }
        }

        SettingSlider {
            label: Tr.t("Cursor size")
            value: SettingsService.cursorSize
            from: 16
            to: 48
            unit: " px"
            onMoved: value => SettingsService.set("cursorSize", Math.round(value))
        }

        // Locked, with the reason, when hypr-dynamic-cursors is not loaded.
        SettingRow {
            label: Tr.t("Shake to find")
            reading: Tr.t("Shaking the mouse makes the cursor large for a moment")
            locked: !CompositorService.shakeAvailable
            reason: Tr.t("Needs the cursor plugin — run ./setup plugins")

            ToggleSwitch {
                checked: SettingsService.shakeToFind
                onToggled: checked => SettingsService.set("shakeToFind", checked)
            }
        }
    }
}
