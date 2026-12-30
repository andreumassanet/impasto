// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L A Y O U T   P I C K E R                                              │
// │   every keyboard layout X knows, and the order they are loaded in        │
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

// Hyprland passes the comma-separated list to xkb, which loads the layouts as
// groups in order: the first is the starting layout and the switch key cycles
// through the rest. Shows only the chosen layouts until Edit is pressed.
SettingBlock {
    id: root

    subject: Tr.t("Layouts, in order")

    // The stored value: a comma-separated list, possibly empty.
    property string current: ""

    property bool expanded: false

    signal changed(string value)

    readonly property var chosen: root.current
        .split(",")
        .map(entry => entry.trim())
        .filter(entry => entry !== "")

    property string filter: ""

    readonly property var matches: {
        const term = root.filter.trim().toLowerCase()
        if (term === "")
            return CompositorService.layouts
        return CompositorService.layouts.filter(
            entry => entry.label.toLowerCase().includes(term)
                || entry.id.toLowerCase().includes(term))
    }

    function toggle(id: string): void {
        const next = root.chosen.slice()
        const at = next.indexOf(id)
        if (at >= 0) {
            // Keep at least one layout loaded.
            if (next.length === 1)
                return
            next.splice(at, 1)
        } else {
            next.push(id)
        }
        root.changed(next.join(","))
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        SettingLabel {
            Layout.fillWidth: true
            label: Tr.t("Layouts, in order")
            reading: root.chosen.length > 1 ? Tr.t("The first is the one you start on") : ""
        }

        PillButton {
            text: root.expanded ? Tr.t("Done") : Tr.t("Edit")
            icon: root.expanded ? "check" : "plus"
            active: root.expanded
            onClicked: {
                root.expanded = !root.expanded
                if (root.expanded)
                    search.input.forceActiveFocus()
            }
        }
    }

    Flow {
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: root.chosen

            PillButton {
                required property string modelData
                required property int index

                text: CompositorService.labelForLayout(modelData)
                icon: root.chosen.length > 1 ? "close" : ""
                onClicked: root.toggle(modelData)
            }
        }
    }

    TextEntry {
        id: search

        visible: root.expanded
        Layout.fillWidth: true
        icon: "search"
        placeholder: Tr.t("Search {} layouts")
            .replace("{}", CompositorService.layouts.length)
        onEdited: text => root.filter = text
    }

    ListView {
        visible: root.expanded
        Layout.fillWidth: true
        Layout.preferredHeight: root.expanded ? 220 : 0
        clip: true
        spacing: 1
        model: ScriptModel {
            values: root.matches
        }
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
            id: row

            required property var modelData
            readonly property bool taken: root.chosen.indexOf(row.modelData.id) >= 0

            width: ListView.view.width
            height: 38
            radius: Theme.radiusSmall
            color: rowMouse.containsMouse ? Theme.surfaceHoverIn(QsWindow.window)
                : Qt.alpha(Theme.surfaceHoverIn(QsWindow.window), 0)

            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 9
                anchors.rightMargin: 9
                spacing: 10

                // Keeps its place, so the names line up.
                Icon {
                    opacity: row.taken ? 1 : 0
                    name: "check"
                    size: Theme.iconSmall
                    color: Theme.accentInk
                }

                Text {
                    Layout.fillWidth: true
                    text: row.modelData.label
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeRegular
                    font.weight: row.taken ? Font.DemiBold : Font.Normal
                    color: Theme.text
                }

                Text {
                    text: row.modelData.id
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textMuted
                }
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggle(row.modelData.id)
            }
        }
    }
}
