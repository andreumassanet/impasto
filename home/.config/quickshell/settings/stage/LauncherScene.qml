// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L A U N C H E R   S C E N E                                            │
// │   the launcher as tall as it is set to be · its modes, or what was copied│
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell.Widgets

import "../../theme"
import "../../services"
import "../../components"

// The launcher whole, with the rows it would open on: the applications in the
// order chosen, the modes and their sigils, or the last things copied.
Item {
    id: root

    property string tab: "results"

    readonly property int wide: 620
    readonly property int count: root.tab === "sigils" ? LauncherService.modes.length : SettingsService.launcherResults
    readonly property int rowHeight: LauncherService.rowHeight
    readonly property real tall: Theme.panelTop + LauncherService.fieldHeight + LauncherService.gap
        + root.count * root.rowHeight + Theme.panelPadding
    // Small enough to see how tall it is.
    readonly property real zoom: Math.max(0.3, Math.min(0.62, (root.height - 12) / root.tall))

    readonly property var rows: {
        if (root.tab === "sigils")
            return LauncherService.modes.map(mode => ({
                name: Tr.t(mode.label), icon: mode.icon, sigil: mode.prefix }))
        if (root.tab === "clipboard")
            return SettingsService.clipboardHistory
                ? ClipboardService.entries.slice(0, 8).map(entry => ({
                    name: String(entry.text ?? entry.preview ?? entry.name ?? "").trim().split("\n")[0]
                        || Tr.t("A picture"), icon: "clipboard" })) : []
        return LauncherService.search("").slice(0, root.count)
            .map(app => ({ name: app.name, app: app.icon }))
    }

    Wallpaper { anchors.fill: parent }

    Item {
        width: root.width / root.zoom
        height: root.height / root.zoom
        scale: root.zoom
        transformOrigin: Item.TopLeft
        enabled: false

        StageIsland {
            id: panel

            notched: true
            restWidth: root.wide
            restHeight: root.tall - pad
            corner: Theme.radiusLarge

            Item {
                y: -parent.y
                width: root.wide

                Rectangle {
                    x: Theme.panelPadding
                    y: Theme.panelTop
                    width: root.wide - 2 * Theme.panelPadding
                    height: LauncherService.fieldHeight
                    radius: height / 2
                    color: Theme.islandSurface

                    Icon {
                        x: 18
                        anchors.verticalCenter: parent.verticalCenter
                        name: root.tab === "clipboard" ? "clipboard" : "search"
                        color: Theme.textMuted
                    }

                    Text {
                        x: 52
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.PlainText
                        text: root.tab === "clipboard" ? Tr.t("Clipboard") : Tr.t("Search applications")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMedium
                        color: Theme.textFaint
                    }
                }

                // Nothing copied, or nothing kept.
                Text {
                    x: 0
                    y: Theme.panelTop + LauncherService.fieldHeight + 40
                    width: root.wide
                    horizontalAlignment: Text.AlignHCenter
                    visible: root.tab === "clipboard" && root.rows.length === 0
                    textFormat: Text.PlainText
                    text: SettingsService.clipboardHistory ? Tr.t("Nothing has been copied yet") : Tr.t("Nothing kept")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLarge
                    color: Theme.textMuted
                }

                Repeater {
                    model: root.rows

                    Rectangle {
                        id: row

                        required property var modelData
                        required property int index

                        x: Theme.panelPadding
                        y: Theme.panelTop + LauncherService.fieldHeight + LauncherService.gap + index * root.rowHeight
                        width: root.wide - 2 * Theme.panelPadding
                        height: root.rowHeight
                        radius: Theme.radiusMedium
                        color: index === 0 ? Theme.accentTint : "transparent"

                        Item {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 34
                            height: 34

                            IconImage {
                                id: picture

                                anchors.fill: parent
                                visible: status === Image.Ready
                                source: row.modelData.app ? Theme.appIcon(row.modelData.app) : ""
                            }

                            Icon {
                                anchors.centerIn: parent
                                visible: !picture.visible
                                name: row.modelData.icon ?? "grid"
                                size: Theme.iconLarge
                                color: Theme.textMuted
                            }
                        }

                        Text {
                            x: 60
                            width: parent.width - 120
                            anchors.verticalCenter: parent.verticalCenter
                            textFormat: Text.PlainText
                            text: row.modelData.name
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: row.index === 0 ? Font.DemiBold : Font.Medium
                            color: Theme.text
                        }

                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            visible: (row.modelData.sigil ?? "") !== ""
                            width: 32
                            height: 32
                            radius: 10
                            color: Theme.islandSurfaceHover

                            Text {
                                anchors.centerIn: parent
                                textFormat: Text.PlainText
                                text: row.modelData.sigil ?? ""
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSizeLarge
                                font.weight: Font.DemiBold
                                color: Theme.accentInk
                            }
                        }
                    }
                }
            }
        }
    }
}
