// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B A R   S E C T I O N                                                  │
// │   bar · island, layout, workspaces and notifications                     │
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

// Three parts: how the bar is drawn, what it carries (`ModulesPart`), and the
// workspaces its strip shows. What the island shows is `IslandSection`.
SettingsSection {
    id: root

    // The visible part; set by `SettingsPanel`.
    property string tab: ""

    // Another part of this page, by its id.
    signal partRequested(string part)

    // ── STYLE ───────────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "style"

        SettingGroup {
            SettingTiles {
                subject: Tr.t("Style")

                Repeater {
                    model: SettingsService.barStyles

                    PreviewTile {
                        id: styleTile

                        required property var modelData

                        beside: true
                        caption: Tr.t(styleTile.modelData.label)
                        selected: SettingsService.barStyle === styleTile.modelData.id
                        onPicked: SettingsService.set("barStyle", styleTile.modelData.id)

                        BarPreview {
                            ink: styleTile.ink
                            attached: SettingsService.islandAttached
                            barStyle: styleTile.modelData.id
                        }
                    }
                }
            }

            // Locked in one capsule, where the sides sit on its band.
            SettingRow {
                label: Tr.t("Sides")
                locked: SettingsService.barStyle === "island" || SettingsService.barStyle === "bezel"
                reason: Tr.t("In one island the sides sit on its band")

                SegmentedControl {
                    options: [
                        { id: "capsule", label: Tr.t("In capsules") },
                        { id: "bare", label: Tr.t("On the wallpaper") }
                    ]
                    current: SettingsService.barSides
                    onSelected: id => SettingsService.set("barSides", id)
                }
            }

            SettingRow {
                label: Tr.t("Hide until pointed at")

                ToggleSwitch {
                    checked: SettingsService.barAutohide
                    onToggled: checked => SettingsService.set("barAutohide", checked)
                }
            }
        }

        SettingGroup {
            title: Tr.t("Look")

            GroundRow {
                key: "surfaceStyle"
            }

            SettingRow {
                label: Tr.t("Shadow")

                ToggleSwitch {
                    checked: SettingsService.barShadow
                    onToggled: checked => SettingsService.set("barShadow", checked)
                }
            }

            SettingSlider {
                label: Tr.t("Bar height")
                value: SettingsService.barHeight
                from: 24
                to: 48
                unit: " px"
                onMoved: value => SettingsService.set("barHeight", Math.round(value))
            }
        }

        SettingGroup {
            SettingFold {
                SettingSlider {
                    label: Tr.t("Top margin")
                    value: SettingsService.barMargin
                    from: 0
                    to: 32
                    unit: " px"
                    onMoved: value => SettingsService.set("barMargin", Math.round(value))
                }

                SettingSlider {
                    label: Tr.t("Side margin")
                    value: SettingsService.barSideMargin
                    from: 0
                    to: 48
                    unit: " px"
                    onMoved: value => SettingsService.set("barSideMargin", Math.round(value))
                }

                SettingRow {
                    label: Tr.t("Rounded screen corners")

                    ToggleSwitch {
                        checked: SettingsService.screenCorners
                        onToggled: checked => SettingsService.set("screenCorners", checked)
                    }
                }

                SettingRow {
                    label: Tr.t("On every screen")
                    locked: Quickshell.screens.length < 2
                    reason: Tr.t("Only one screen is on")

                    ToggleSwitch {
                        checked: SettingsService.barEverywhere
                        onToggled: checked => SettingsService.set("barEverywhere", checked)
                    }
                }
            }
        }
    }

    // ── LAYOUT ──────────────────────────────────────────────────────────────

    ModulesPart {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "layout"
        onPartRequested: part => root.partRequested(part)
    }

    // The tray items the applications have now, to leave out of the bar.
    SettingGroup {
        visible: root.tab === "layout" && TrayService.all.length > 0
        title: Tr.t("Tray")

        Repeater {
            model: ScriptModel {
                objectProp: "id"
                values: TrayService.all
            }

            SettingRow {
                id: trayRow

                required property var modelData
                readonly property bool shown: Array.from(SettingsService.trayHidden ?? [])
                    .indexOf(trayRow.modelData.id) < 0

                label: trayRow.modelData.tooltipTitle || trayRow.modelData.title || trayRow.modelData.id

                ToggleSwitch {
                    checked: trayRow.shown
                    onToggled: checked => {
                        const rest = Array.from(SettingsService.trayHidden ?? [])
                            .filter(id => id !== trayRow.modelData.id)
                        SettingsService.set("trayHidden", checked ? rest : rest.concat([trayRow.modelData.id]))
                    }
                }
            }
        }
    }

    // ── WORKSPACES ──────────────────────────────────────────────────────────

    SettingGroup {
        visible: root.tab === "workspaces"

        SettingTiles {
            subject: Tr.t("Workspaces")

            WorkspaceStyles {
                Layout.fillWidth: true
            }
        }

        SettingRow {
            label: Tr.t("Applications in the current one")

            ToggleSwitch {
                checked: SettingsService.workspaceApps
                onToggled: checked => SettingsService.set("workspaceApps", checked)
            }
        }

        SettingSlider {
            label: Tr.t("Workspaces shown")
            value: HyprlandService.slots
            from: 1
            to: HyprlandService.maximum
            onMoved: value => SettingsService.set("workspaceCount", Math.round(value))
        }
    }

    SettingGroup {
        visible: root.tab === "workspaces"

        SettingFold {
            SettingSlider {
                label: Tr.t("Workspaces available")
                reading: HyprlandService.maximum > HyprlandService.slots
                    ? Tr.t("Past the ones shown, only while in use") : ""
                // Per screen, each screen has ten.
                value: HyprlandService.maximum
                from: 4
                to: HyprlandService.perScreen ? 10 : 20
                onMoved: value => {
                    const max = Math.round(value)
                    SettingsService.set("workspaceMax", max)
                    // The ceiling cannot end up below the floor.
                    if (SettingsService.workspaceCount > max)
                        SettingsService.set("workspaceCount", max)
                }
            }

            SettingRow {
                label: Tr.t("Numbers while Super is held")

                ToggleSwitch {
                    checked: SettingsService.workspaceNumbersOnSuper
                    onToggled: checked => SettingsService.set("workspaceNumbersOnSuper", checked)
                }
            }

            SettingRow {
                label: Tr.t("With more screens")
                reading: HyprlandService.perScreen
                    ? Tr.t("Ten for each screen: the main one 1–10, the next 11–20")
                    : Tr.t("Every screen shares the same ten")
                locked: Quickshell.screens.length < 2
                reason: Tr.t("Only one screen is on")

                SegmentedControl {
                    options: [
                        { id: "shared", label: Tr.t("Shared") },
                        { id: "screen", label: Tr.t("Per screen") }
                    ]
                    current: SettingsService.workspaceMode
                    onSelected: id => SettingsService.set("workspaceMode", id)
                }
            }

            SettingRow {
                label: Tr.t("Workspace numbers")
                reading: SettingsService.workspaceNumbers === "real"
                    ? Tr.t("Every workspace shows its own number: 23 reads as 23")
                    : Tr.t("A screen numbers its own ten from 1")
                locked: !HyprlandService.perScreen
                reason: Tr.t("Only with one set of workspaces for each screen")

                SegmentedControl {
                    options: [
                        { id: "block", label: Tr.t("From 1") },
                        { id: "real", label: Tr.t("Real") }
                    ]
                    current: SettingsService.workspaceNumbers
                    onSelected: id => SettingsService.set("workspaceNumbers", id)
                }
            }
        }
    }
}
