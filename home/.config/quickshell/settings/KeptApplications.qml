// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   K E P T   A P P L I C A T I O N S                                      │
// │   pinned applications list · shared by dock and launcher                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

import "../theme"
import "../services"
import "../components"

// The kept (pinned) applications, one row each, and a row to add one, whose
// matches open under it as you type. Stored as the dock's pinned list, but
// the launcher also ranks them first, so the rows stay editable while the
// dock is off. Sits in a `SettingGroup`.
ColumnLayout {
    id: root

    readonly property string term: search.text.trim().toLowerCase()

    // Every application the launcher indexes, minus those already kept.
    readonly property var offered: {
        if (root.term === "")
            return []
        const list = []
        for (const app of LauncherService.applications) {
            if (DockService.isPinned(app.id))
                continue
            if (!app.name.toLowerCase().includes(root.term)
                    && !app.keywords.includes(root.term))
                continue
            list.push(app)
        }
        return list
    }

    Layout.fillWidth: true
    spacing: Theme.joinGap

    SettingBlock {
        visible: DockService.pinnedCount === 0

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Tr.t("Nothing kept yet.")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }
    }

    Repeater {
        model: ScriptModel {
            values: DockService.pinned
        }

        Item {
            id: kept

            required property string modelData

            readonly property var entry: DockService.entryOf(kept.modelData)

            Layout.fillWidth: true
            implicitHeight: Theme.rowTall

            SettingGround {}

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.rowPadding
                anchors.rightMargin: Theme.rowPadding - 6
                spacing: Theme.rowGap

                AppPicture {
                    size: 30
                    icon: kept.entry ? kept.entry.icon : ""
                }

                // An uninstalled entry keeps its place and says so.
                SettingLabel {
                    Layout.fillWidth: true
                    label: kept.entry ? kept.entry.name
                        : kept.modelData.replace(/\.desktop$/, "")
                    reading: kept.entry ? "" : Tr.t("This application is no longer installed")
                    alarm: !kept.entry
                }

                RoundButton {
                    icon: "close"
                    size: Theme.controlSmall
                    quiet: true
                    iconColor: Theme.textMuted
                    onClicked: DockService.unpin(kept.modelData)
                }
            }
        }
    }

    // ── ADD ─────────────────────────────────────────────────────────────────

    SettingRow {
        label: Tr.t("Add an application")

        TextEntry {
            id: search

            icon: "search"
            placeholder: Tr.t("Search applications")
            onAccepted: {
                if (root.offered.length > 0)
                    DockService.pin(root.offered[0].id)
            }
        }
    }

    SettingBlock {
        visible: root.offered.length > 0
        padding: 6

        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(root.offered.length, 6) * 42
            clip: true
            model: ScriptModel {
                values: root.offered
            }
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: option

                required property var modelData

                width: ListView.view.width
                height: 42
                radius: Theme.radiusMedium - 6
                color: optionMouse.containsMouse ? Theme.surfaceHoverIn(QsWindow.window)
                    : Qt.alpha(Theme.surfaceHoverIn(QsWindow.window), 0)

                Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 14
                    spacing: Theme.rowGap

                    AppPicture {
                        size: 24
                        icon: option.modelData.icon ?? ""
                    }

                    Text {
                        Layout.fillWidth: true
                        text: option.modelData.name
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeRegular
                        color: Theme.text
                    }

                    Icon {
                        visible: optionMouse.containsMouse
                        name: "plus"
                        size: Theme.iconSmall
                        color: Theme.accentInk
                    }
                }

                MouseArea {
                    id: optionMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: DockService.pin(option.modelData.id)
                }
            }
        }
    }

    // The application's own icon, or a plain one where it has none.
    component AppPicture: Item {
        property string icon: ""
        property int size: 24

        implicitWidth: size
        implicitHeight: size

        IconImage {
            id: picture

            anchors.fill: parent
            source: parent.icon !== "" ? Theme.appIcon(parent.icon) : ""
            visible: status === Image.Ready
        }

        Icon {
            anchors.centerIn: parent
            visible: !picture.visible
            name: "grid"
            size: Math.round(parent.size * 0.8)
            color: Theme.textMuted
        }
    }
}
