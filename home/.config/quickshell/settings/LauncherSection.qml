// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L A U N C H E R   S E C T I O N                                        │
// │   launcher · results, prefixes and clipboard                             │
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

// Launcher modes are chosen by the first character typed; the sigils are
// listed and changed here.
SettingsSection {
    id: root

    // The visible part; set by `SettingsPanel`.
    property string tab: ""

    // Letters, digits and spaces start an application search, so none of them
    // can be a sigil, and neither can one another mode already uses.
    function accepts(mode: string, sigil: string): bool {
        if (sigil.length !== 1 || /[A-Za-z0-9 ]/.test(sigil))
            return false
        return !LauncherService.modes.some(other =>
            other.id !== mode && other.prefix === sigil)
    }

    // ── RESULTS ─────────────────────────────────────────────────────────────

    SettingGroup {
        visible: root.tab === "results"

        SettingRow {
            label: Tr.t("Order")

            SegmentedControl {
                options: [
                    { id: "recent", label: Tr.t("By use") },
                    { id: "alphabetical", label: Tr.t("Alphabetical") }
                ]
                current: SettingsService.launcherOrder
                onSelected: id => SettingsService.set("launcherOrder", id)
            }
        }

        SettingSlider {
            label: Tr.t("Results shown")
            value: SettingsService.launcherResults
            from: 4
            to: 14
            figure: `${SettingsService.launcherResults} ${Tr.t("rows")}`
            onMoved: value => SettingsService.set("launcherResults", Math.round(value))
        }

        SettingRow {
            label: Tr.t("Shrink to the results")

            ToggleSwitch {
                checked: SettingsService.launcherFits
                onToggled: checked => SettingsService.set("launcherFits", checked)
            }
        }

        SettingRow {
            label: Tr.t("Open with Super alone")

            ToggleSwitch {
                checked: SettingsService.superTapLauncher
                onToggled: checked => SettingsService.set("superTapLauncher", checked)
            }
        }

        // What is typed is added at its end.
        SettingField {
            label: Tr.t("Web search address")
            placeholder: LauncherService.defaultSearchUrl
            value: SettingsService.launcherSearchUrl
            onEdited: value => SettingsService.set("launcherSearchUrl", value.trim())
        }
    }

    // ── SIGILS ──────────────────────────────────────────────────────────────
    //
    // Each sigil is edited in place, at the end of its mode's row. Plain text
    // is the applications, which have none and no row.

    SettingGroup {
        visible: root.tab === "sigils"
        title: Tr.t("Typed first, they change what is searched")

        Repeater {
            model: LauncherService.modes.filter(mode => mode.id !== "apps")

            SettingRow {
                id: mode

                required property var modelData

                label: Tr.t(mode.modelData.label)
                reading: Tr.t(mode.modelData.hint)

                Rectangle {
                    implicitWidth: 40
                    implicitHeight: 36
                    radius: Theme.radiusSmall
                    color: sigil.activeFocus ? Theme.accentTint : keyMouse.hovered
                        ? Theme.surfaceRaisedIn(QsWindow.window) : Theme.surfaceHoverIn(QsWindow.window)

                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    HoverHandler { id: keyMouse; cursorShape: Qt.IBeamCursor }

                    TextInput {
                        id: sigil

                        anchors.fill: parent
                        horizontalAlignment: TextInput.AlignHCenter
                        verticalAlignment: TextInput.AlignVCenter
                        maximumLength: 1
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: Font.DemiBold
                        color: Theme.accentInk
                        selectByMouse: true
                        selectionColor: Theme.accentFill
                        selectedTextColor: Theme.accentOn
                        onActiveFocusChanged: if (activeFocus) selectAll()

                        text: mode.modelData.prefix
                        onTextEdited: {
                            if (root.accepts(mode.modelData.id, sigil.text))
                                SettingsService.setLauncherPrefix(
                                    mode.modelData.id, sigil.text)
                        }
                        // Revert to the stored value, so a rejected
                        // character does not look accepted.
                        onEditingFinished:
                            sigil.text = Qt.binding(() => mode.modelData.prefix)
                    }
                }
            }
        }
    }

    // ── CLIPBOARD ───────────────────────────────────────────────────────────
    //
    // The clipboard history is a launcher mode, so its settings live here.

    SettingGroup {
        visible: root.tab === "clipboard"

        SettingRow {
            label: Tr.t("Keep a history")
            reading: SettingsService.clipboardHistory
                ? Tr.t("Never from a password manager") : ""

            ToggleSwitch {
                checked: SettingsService.clipboardHistory
                onToggled: checked => SettingsService.set("clipboardHistory", checked)
            }
        }

        // Locked rather than hidden while the history is off.
        SettingSlider {
            label: Tr.t("Entries kept")
            value: SettingsService.clipboardKeep
            from: 20
            to: 500
            locked: !SettingsService.clipboardHistory
            reason: Tr.t("No history is being kept")
            onMoved: value => SettingsService.set("clipboardKeep", Math.round(value))
        }

        SettingRow {
            label: Tr.t("Keep images")
            locked: !SettingsService.clipboardHistory
            reason: Tr.t("No history is being kept")

            ToggleSwitch {
                checked: SettingsService.clipboardImages
                onToggled: checked => SettingsService.set("clipboardImages", checked)
            }
        }

        SettingRow {
            label: Tr.t("Empty it on lock")
            locked: !SettingsService.clipboardHistory
            reason: Tr.t("No history is being kept")

            ToggleSwitch {
                checked: SettingsService.clipboardWipeOnLock
                onToggled: checked => SettingsService.set("clipboardWipeOnLock", checked)
            }
        }
    }
}
