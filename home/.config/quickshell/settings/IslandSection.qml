// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I S L A N D   S E C T I O N                                            │
// │   island · where it sits, the time, what runs beside it, notifications   │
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

// Two parts: the island at rest (where it meets the top edge, the time, what
// runs beside it, the glance), and the notifications that take it over. The
// shell is the notification daemon, so they are the island's.
SettingsSection {
    id: root

    // The visible part; set by `SettingsPanel`.
    property string tab: ""

    // ── THE ISLAND ──────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "island"

        SettingGroup {
            SettingTiles {
                subject: Tr.t("Position")
                locked: SettingsService.barStyle === "bezel"
                reason: Tr.t("The bezel is always cut into the top edge")

                Repeater {
                    model: [{ id: false, label: Tr.t("Floating") }, { id: true, label: Tr.t("Notch") }]

                    PreviewTile {
                        id: placeTile

                        required property var modelData

                        beside: true
                        caption: placeTile.modelData.label
                        selected: SettingsService.islandAttached === placeTile.modelData.id
                        onPicked: SettingsService.set("islandAttached", placeTile.modelData.id)

                        BarPreview {
                            ink: placeTile.ink
                            attached: placeTile.modelData.id
                            barStyle: SettingsService.barStyle
                        }
                    }
                }
            }

            SettingRow {
                label: Tr.t("A glance on hover")

                ToggleSwitch {
                    checked: SettingsService.islandSummary
                    onToggled: checked => SettingsService.set("islandSummary", checked)
                }
            }

            SettingRow {
                label: Tr.t("Sound bars while music plays")

                ToggleSwitch {
                    checked: SettingsService.islandSpectrum
                    onToggled: checked => SettingsService.set("islandSpectrum", checked)
                }
            }
        }

        // ── CLOCK ───────────────────────────────────────────────────────────

        SettingGroup {
            title: Tr.t("Clock")

            SettingRow {
                label: Tr.t("Clock format")

                SegmentedControl {
                    options: SettingsService.clockFormats.map(
                        entry => ({ id: entry.id, label: Tr.t(entry.label) }))
                    current: SettingsService.clockFormat
                    onSelected: id => SettingsService.set("clockFormat", id)
                }
            }

            SettingRow {
                label: Tr.t("Show the date")

                ToggleSwitch {
                    checked: SettingsService.clockShowsDate
                    onToggled: checked => SettingsService.set("clockShowsDate", checked)
                }
            }

            SettingRow {
                label: Tr.t("Show seconds")

                ToggleSwitch {
                    checked: SettingsService.clockShowsSeconds
                    onToggled: checked => SettingsService.set("clockShowsSeconds", checked)
                }
            }
        }

        // ── BESIDE THE TIME ─────────────────────────────────────────────────
        //
        // Modules shown either side of the time while they run.

        SettingGroup {
            title: Tr.t("Beside the time")
            note: Tr.t("Shown while they run, two at most and in this order. A recording always is, and comes first; click its dot to stop it.")

            Repeater {
                model: SettingsService.besideChoices

                SettingRow {
                    id: besideRow

                    required property string modelData

                    label: besideRow.modelData === "privacy" ? Tr.t("Microphone, camera and screen in use")
                        : besideRow.modelData === "workspace" ? Tr.t("Workspace")
                        : besideRow.modelData === "machine" ? Tr.t("Virtual machines")
                        : Tr.t(ModuleService.entry(besideRow.modelData).name)

                    ToggleSwitch {
                        checked: SettingsService.beside(besideRow.modelData)
                        onToggled: checked => SettingsService.setBeside(besideRow.modelData, checked)
                    }
                }
            }
        }

    }

    // ── NOTIFICATIONS ───────────────────────────────────────────────────────

    SettingGroup {
        visible: root.tab === "notifications"

        // Locked while Do not disturb is on, since nothing is shown.
        SettingSlider {
            label: Tr.t("Time on screen")
            value: SettingsService.notificationTimeout / 1000
            from: 2
            to: 15
            unit: " s"
            locked: NotificationService.doNotDisturb
            reason: Tr.t("Nothing is shown while Do not disturb is on")
            onMoved: value => SettingsService.set(
                "notificationTimeout", Math.round(value) * 1000)
        }

        SettingRow {
            label: Tr.t("Do not disturb")
            reading: NotificationService.doNotDisturb
                ? Tr.t("Kept in the control centre meanwhile") : ""

            ToggleSwitch {
                checked: NotificationService.doNotDisturb
                onToggled: NotificationService.toggleDoNotDisturb()
            }
        }

        SettingRow {
            label: Tr.t("Hold them while you share or watch")
            reading: Tr.t("With the screen shared or a window full screen, and told together after")

            ToggleSwitch {
                checked: SettingsService.holdNotifications
                onToggled: SettingsService.set("holdNotifications", !SettingsService.holdNotifications)
            }
        }

        SettingRow {
            label: Tr.t("Volume and brightness")

            SegmentedControl {
                options: [
                    { id: "island", label: Tr.t("On the island") },
                    { id: "edge", label: Tr.t("On the side") },
                    { id: "off", label: Tr.t("Off") }
                ]
                current: OsdService.levelStyle
                onSelected: id => OsdService.chooseLevels(id)
            }
        }

        SettingRow {
            label: Tr.t("Other changes")
            reading: Tr.t("Microphone, Wi-Fi, Caps Lock, the charger…")

            SegmentedControl {
                options: [
                    { id: "island", label: Tr.t("On the island") },
                    { id: "edge", label: Tr.t("On the side") },
                    { id: "off", label: Tr.t("Off") }
                ]
                current: OsdService.noticeStyle
                onSelected: id => SettingsService.set("osdNotices", id)
            }
        }
    }

    // The applications that have notified this session, and any with a rule.
    SettingGroup {
        visible: root.tab === "notifications" && appRules.count > 0
        title: Tr.t("Per application")

        Repeater {
            id: appRules

            model: ScriptModel {
                values: {
                    const names = Object.keys(SettingsService.notificationRules ?? ({}))
                    for (const entry of NotificationService.history)
                        if (entry.appName && names.indexOf(entry.appName) < 0)
                            names.push(entry.appName)
                    return names.sort()
                }
            }

            SettingRow {
                id: appRow

                required property string modelData
                readonly property string rule: NotificationService.ruleFor(appRow.modelData)

                label: appRow.modelData
                reading: appRow.rule === "mute" ? Tr.t("Closed unseen")
                    : appRow.rule === "silent" ? Tr.t("Kept in the control centre, never shown")
                    : appRow.rule === "popup" ? Tr.t("Shown, never kept")
                    : ""

                SegmentedControl {
                    options: [
                        { id: "", label: Tr.t("Default") },
                        { id: "mute", label: Tr.t("Mute") },
                        { id: "silent", label: Tr.t("Silent") },
                        { id: "popup", label: Tr.t("Popup only") }
                    ]
                    current: appRow.rule
                    onSelected: id => {
                        const rules = Object.assign({}, SettingsService.notificationRules ?? ({}))
                        if (id === "")
                            delete rules[appRow.modelData]
                        else
                            rules[appRow.modelData] = id
                        SettingsService.set("notificationRules", rules)
                    }
                }
            }
        }
    }
}
