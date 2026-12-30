// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D O C K   S E C T I O N                                                │
// │   dock · position, pinned apps and behaviour                             │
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

// Where it is and when it hides, what is kept on it, and its look. Icon order
// is changed by dragging on the dock itself.
SettingsSection {
    id: root

    // Unused: this page has no parts, but `SettingsPanel` sets it on all pages.
    property string tab: ""

    readonly property var edges: [
        { id: "bottom", label: Tr.t("Bottom") },
        { id: "left", label: Tr.t("Left") },
        { id: "right", label: Tr.t("Right") }
    ]

    readonly property var alignments: [
        { id: "start", label: Tr.t("Start") },
        { id: "center", label: Tr.t("Middle") },
        { id: "end", label: Tr.t("End") }
    ]

    // Everything but the main switch is locked while the dock is off.
    readonly property bool off: !SettingsService.dockEnabled

    // The row about more than one screen is locked with only one.
    readonly property int screens: Quickshell.screens.length
    readonly property string offReason: Tr.t("The dock is off")

    SettingGroup {
        SettingRow {
            label: Tr.t("Show the dock")

            ToggleSwitch {
                checked: SettingsService.dockEnabled
                onToggled: checked => SettingsService.set("dockEnabled", checked)
            }
        }

        SettingTiles {
            subject: Tr.t("Edge")
            locked: root.off
            reason: root.offReason

            Repeater {
                model: root.edges

                PreviewTile {
                    id: tile

                    required property var modelData

                    beside: true
                    caption: tile.modelData.label
                    selected: SettingsService.dockEdge === tile.modelData.id
                    onPicked: SettingsService.set("dockEdge", tile.modelData.id)

                    // The dock on the offered edge of a small screen, at the
                    // end it is set to.
                    Rectangle {
                        readonly property bool upright: tile.modelData.id !== "bottom"
                        readonly property string alignment: SettingsService.dockAlignment
                        readonly property real along: alignment === "start" ? 4
                            : alignment === "end" ? (upright ? 36 - height : 58 - width) - 4
                            : (upright ? 36 - height : 58 - width) / 2

                        width: upright ? 6 : 28
                        height: upright ? 20 : 6
                        radius: 3
                        color: tile.ink
                        x: tile.modelData.id === "left" ? 4
                            : tile.modelData.id === "right" ? 58 - width - 4 : along
                        y: upright ? along : 36 - height - 4

                        Behavior on x { Move {} }
                        Behavior on y { Move {} }
                    }
                }
            }
        }

        SettingRow {
            label: Tr.t("Alignment")
            locked: root.off
            reason: root.offReason

            SegmentedControl {
                options: root.alignments
                current: SettingsService.dockAlignment
                onSelected: id => SettingsService.set("dockAlignment", id)
            }
        }

        SettingRow {
            label: Tr.t("Hide until pointed at")
            locked: root.off
            reason: root.offReason

            ToggleSwitch {
                checked: SettingsService.dockAutohide
                onToggled: checked => SettingsService.set("dockAutohide", checked)
            }
        }

        SettingRow {
            label: Tr.t("Stay out on an empty workspace")
            locked: root.off || !SettingsService.dockAutohide
            reason: root.off ? root.offReason : Tr.t("The dock never hides")

            ToggleSwitch {
                checked: SettingsService.dockAutohideWindows
                onToggled: checked => SettingsService.set("dockAutohideWindows", checked)
            }
        }
    }

    // Not locked while the dock is off: the launcher uses this list too.
    SettingGroup {
        title: Tr.t("Kept on it")
        note: Tr.t("Their order is changed by dragging them on the dock. They lead the launcher's list too.")

        KeptApplications {}
    }

    SettingGroup {
        title: Tr.t("Look")

        SettingSlider {
            label: Tr.t("Icon size")
            value: SettingsService.dockIconSize
            from: 28
            to: 72
            stepSize: 2
            unit: " px"
            locked: root.off
            reason: root.offReason
            onMoved: value => SettingsService.set("dockIconSize", Math.round(value))
        }

        GroundRow {
            key: "dockGround"
            locked: root.off
            reason: root.offReason
        }

        SettingSlider {
            label: Tr.t("Opacity")
            value: SettingsService.dockOpacity
            from: 20
            to: 100
            stepSize: 5
            unit: "%"
            locked: root.off
            reason: root.offReason
            onMoved: value => SettingsService.set("dockOpacity", Math.round(value))
        }

        SettingRow {
            label: Tr.t("Shadow")
            locked: root.off
            reason: root.offReason

            ToggleSwitch {
                checked: SettingsService.dockShadow
                onToggled: checked => SettingsService.set("dockShadow", checked)
            }
        }
    }

    SettingGroup {
        SettingFold {
            SettingRow {
                label: Tr.t("Launcher button")
                locked: root.off
                reason: root.offReason

                ToggleSwitch {
                    checked: SettingsService.dockLauncher
                    onToggled: checked => SettingsService.set("dockLauncher", checked)
                }
            }

            SettingRow {
                label: Tr.t("Open applications")
                locked: root.off
                reason: root.offReason

                ToggleSwitch {
                    checked: SettingsService.dockRunning
                    onToggled: checked => SettingsService.set("dockRunning", checked)
                }
            }

            SettingRow {
                label: Tr.t("Magnify on hover")
                locked: root.off
                reason: root.offReason

                ToggleSwitch {
                    checked: SettingsService.dockMagnify
                    onToggled: checked => SettingsService.set("dockMagnify", checked)
                }
            }

            SettingRow {
                label: Tr.t("On every screen")
                locked: root.off || root.screens < 2
                reason: root.off ? root.offReason : Tr.t("Only one screen is on")

                ToggleSwitch {
                    checked: SettingsService.dockEverywhere
                    onToggled: checked => SettingsService.set("dockEverywhere", checked)
                }
            }
        }
    }
}
