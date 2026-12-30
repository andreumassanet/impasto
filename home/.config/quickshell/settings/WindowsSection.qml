// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W I N D O W S   S E C T I O N                                          │
// │   windows · layout, shape, depth and animation                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"
import "../services"
import "../components"

// Everything Hyprland does to a window: how windows are laid out and shaped,
// what shows through them, and how they move.
//
// These values are stored in the shell's settings and pushed to Hyprland at
// login and after every reload. `hypr/modules/look.lua` holds the defaults
// and is never written.
SettingsSection {
    id: root

    // Unused: this page has no parts, but `SettingsPanel` sets it on all pages.
    property string tab: ""

    Component.onCompleted: {
        CompositorService.load()
        CompositorService.loadGlass()
    }

    SettingGroup {
        SettingRow {
            label: Tr.t("Layout")

            SegmentedControl {
                options: CompositorService.windowLayouts.map(
                    entry => ({ id: entry.id, label: Tr.t(entry.label) }))
                current: CompositorService.windowLayout
                onSelected: id => CompositorService.remember("general:layout", id)
            }
        }

        SettingSlider {
            label: Tr.t("Window rounding")
            value: CompositorService.value("decoration:rounding", 22)
            from: 0
            to: 30
            unit: " px"
            onMoved: value => CompositorService.remember("decoration:rounding", Math.round(value))
        }

        SettingSlider {
            label: Tr.t("Inner gap")
            value: CompositorService.value("general:gaps_in", 7)
            from: 0
            to: 20
            unit: " px"
            onMoved: value => CompositorService.remember("general:gaps_in", Math.round(value))
        }

        SettingSlider {
            label: Tr.t("Outer gap")
            value: CompositorService.value("general:gaps_out", 18)
            from: 0
            to: 40
            unit: " px"
            onMoved: value => CompositorService.remember("general:gaps_out", Math.round(value))
        }

        SettingSlider {
            label: Tr.t("Border width")
            value: CompositorService.value("general:border_size", 0)
            from: 0
            to: 6
            figure: CompositorService.value("general:border_size", 0) === 0
                ? Tr.t("None") : `${CompositorService.value("general:border_size", 0)} px`
            onMoved: value => CompositorService.remember("general:border_size", Math.round(value))
        }
    }

    SettingGroup {
        title: Tr.t("Look")
        note: Tr.t("Blur and refraction show behind what lets something through, such as the terminal. Refraction bends it, like wet glass.")

        SettingSlider {
            label: Tr.t("Blur")
            value: CompositorService.value("decoration:blur:enabled", 0)
                ? CompositorService.value("decoration:blur:size", 6) : 0
            from: 0
            to: 12
            figure: {
                const on = CompositorService.value("decoration:blur:enabled", 0)
                const size = CompositorService.value("decoration:blur:size", 6)
                return on ? `${Tr.t("size")} ${size}` : Tr.t("Off")
            }
            onMoved: value => {
                const size = Math.round(value)
                CompositorService.remember("decoration:blur:enabled", size === 0 ? "false" : "true")
                if (size > 0)
                    CompositorService.remember("decoration:blur:size", size)
            }
        }

        SettingRow {
            label: Tr.t("Shadow")

            ToggleSwitch {
                checked: SettingsService.windowShadow
                onToggled: checked => SettingsService.set("windowShadow", checked)
            }
        }

        SettingSlider {
            label: Tr.t("Inactive opacity")
            value: Math.round(CompositorService.value("decoration:inactive_opacity", 1) * 100)
            from: 60
            to: 100
            unit: "%"
            onMoved: value => CompositorService.remember(
                "decoration:inactive_opacity", (Math.round(value) / 100).toFixed(2))
        }

        // Locked, with the reason, when the hyprglass plugin is not loaded.
        SettingRow {
            label: Tr.t("Refraction")
            locked: !CompositorService.glassAvailable
            reason: Tr.t("Needs the refraction plugin — run ./setup plugins")

            ToggleSwitch {
                checked: SettingsService.windowGlass
                onToggled: checked => SettingsService.set("windowGlass", checked)
            }
        }
    }

    SettingGroup {
        title: Tr.t("Animation")

        SettingTiles {
            subject: Tr.t("Preset")

            Repeater {
                model: Motion.presets

                PreviewTile {
                    id: tile

                    required property var modelData

                    stageHeight: 52
                    caption: Tr.t(tile.modelData.label)
                    selected: SettingsService.animationPreset === tile.modelData.id
                    onPicked: SettingsService.set("animationPreset", tile.modelData.id)

                    MotionPreview {
                        anchors.centerIn: parent
                        preset: tile.modelData
                        playing: tile.hovered
                        ink: tile.ink
                    }
                }
            }
        }
    }
}
