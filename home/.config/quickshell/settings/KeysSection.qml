// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   K E Y S   S E C T I O N                                                │
// │   every binding hyprland has, with what it does                          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"
import "../services"
import "../components"

// Bindings are read from the running compositor. Lua binds are closures, so
// hyprctl reports their dispatcher as `__lua`; the description every bind in
// keybinds.lua carries is what identifies it.
//
// Every profile holds a combination for every bind and keybinds.lua binds the
// active profile's (`ShortcutService`), so the shell's and the compositor's
// keys are both edited here. Mouse binds are shown but not editable.
SettingsSection {
    id: root

    // The visible part; set by `SettingsPanel`.
    property string tab: ""

    Component.onCompleted: HyprlandService.loadBinds()

    // While something is typed both parts show what matches.
    property string filter: ""
    readonly property string term: root.filter.trim().toLowerCase()
    readonly property bool searching: root.term !== ""

    // By a name, in English or as it is shown, or by the combination.
    function matches(names: var, combination: string): bool {
        return combination.toLowerCase().includes(root.term)
            || names.some(name => name.toLowerCase().includes(root.term)
                || Tr.t(name).toLowerCase().includes(root.term))
    }

    readonly property var own: ShortcutService.catalogue.filter(entry =>
        root.matches([entry.label], ShortcutService.current(entry.description)))

    component NoMatch: Text {
        Layout.fillWidth: true
        Layout.topMargin: 12
        Layout.bottomMargin: 12
        horizontalAlignment: Text.AlignHCenter
        text: Tr.t("No binding matches that")
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.textMuted
    }

    // By category. A bind the profile leaves unbound has a row too.
    readonly property var groups: {
        const groups = []
        for (const row of SettingsIndex.binds) {
            if (!root.matches([row.action, row.category], row.combination))
                continue
            const group = groups.find(group => group.name === row.category)
            if (group)
                group.items.push(row)
            else
                groups.push({ name: row.category, items: [row] })
        }
        return groups
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8

        TextEntry {
            Layout.fillWidth: true
            icon: "search"
            onCard: false
            text: root.filter
            placeholder: Tr.t("Find a key or an action")
            onEdited: text => root.filter = text
        }

        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 15
            text: Tr.t("Click a combination to change it. The mouse's are fixed.")
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }
    }

    NoMatch {
        visible: root.searching && root.own.length === 0 && root.groups.length === 0
    }

    // ── THE SHELL'S OWN ─────────────────────────────────────────────────────

    SettingGroup {
        visible: (root.searching || root.tab === "shell") && root.own.length > 0
        title: root.searching ? Tr.t("The shell") : ""

        Repeater {
            model: root.own

            ShortcutRow {
                required property var modelData

                description: modelData.description
                label: modelData.label
            }
        }
    }

    // ── HYPRLAND'S ──────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.searching || root.tab === "compositor"
        spacing: root.spacing

        // A Repeater, not a ListView: the page already scrolls, and a nested
        // viewport would compete for the wheel.
        Repeater {
            model: root.searching || root.tab === "compositor" ? root.groups : []

            // Each group on its own, after the page: together they are most
            // of a hundred rows.
            Loader {
                id: group

                required property var modelData

                Layout.fillWidth: true
                asynchronous: true

                sourceComponent: SettingGroup {
                    title: Tr.t(group.modelData.name)

                    Repeater {
                        model: group.modelData.items

                        ShortcutRow {
                            required property var modelData

                            description: modelData.description
                            label: modelData.action
                        }
                    }
                }
            }
        }
    }
}
