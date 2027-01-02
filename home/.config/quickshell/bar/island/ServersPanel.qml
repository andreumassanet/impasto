// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E R V E R S   P A N E L                                              │
// │   development servers · a row per port, opened, copied or stopped        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// A row per listening port: the project it was started in, what runs it and
// for how long, the port, and whether more than this machine can reach it.
// The row opens the page; its buttons do too, copy the address or stop the
// server.
ColumnLayout {
    id: root

    signal closed()

    spacing: Theme.panelGap

    Component.onCompleted: ServersService.subscribe()
    Component.onDestruction: ServersService.release()

    readonly property var glyphs: ({
        node: "󰎙", deno: "󰛦", python: "󰌠", rust: "󱘗", go: "󰟓",
        ruby: "󰴭", php: "󰌟", java: "󰬷", other: "server"
    })

    // ── HEAD ────────────────────────────────────────────────────────────────

    Rise {
        order: 0
        implicitWidth: 0
        implicitHeight: 0
        visible: ServersService.error !== ""
        Layout.topMargin: Theme.panelTop - Theme.panelPadding
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.panelHeader

        PanelNote {
            width: parent.width
            alert: ServersService.error
        }
    }

    // ── SERVERS ─────────────────────────────────────────────────────────────

    Rise {
        order: 1
        implicitWidth: 0
        implicitHeight: 0
        Layout.topMargin: ServersService.error === "" ? Theme.panelTop - Theme.panelPadding : 0
        Layout.fillWidth: true
        Layout.fillHeight: true

        PanelEmpty {
            anchors.fill: parent
            visible: ServersService.loaded && ServersService.servers.length === 0
            icon: "server"
            text: Tr.t("Start a server inside a project and its port appears here.")
        }

        ListView {
            id: serverList

            anchors.fill: parent
            clip: contentHeight > height
            spacing: Theme.joinGap
            boundsBehavior: Flickable.StopAtBounds

            // By port, so a row outlives the list being read again.
            model: ScriptModel {
                values: ServersService.servers
                objectProp: "port"
            }

            add: Transition { Fade { property: "opacity"; from: 0; to: 1 } }
            displaced: Transition {
                Move { property: "y" }
                Fade { property: "opacity"; to: 1 }
            }

            delegate: JoinedRow {
                id: server

                required property var modelData
                required property int index

                readonly property int port: server.modelData.port
                readonly property bool stopping: ServersService.stopping === server.port

                width: serverList.width
                height: ServersService.rowHeight
                padding: 12
                first: server.index === 0
                last: server.index === serverList.count - 1
                available: !server.stopping
                title: server.modelData.project
                detail: server.stopping ? Tr.t("Stopping")
                    : [server.modelData.runner, ServersService.uptime(server.modelData.started)]
                        .filter(part => part !== "").join(" · ")
                onClicked: {
                    ServersService.open(server.port)
                    root.closed()
                }

                media: Rectangle {
                    width: Theme.controlHeight
                    height: Theme.controlHeight
                    radius: height / 2
                    color: Theme.surfaceHoverIn(QsWindow.window)

                    Icon {
                        anchors.centerIn: parent
                        name: root.glyphs[server.modelData.kind] ?? root.glyphs.other
                        size: Theme.iconLarge
                        color: Theme.text
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        anchors.right: parent.right
                        textFormat: Text.PlainText
                        text: `:${server.port}`
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLarge
                        font.weight: Font.DemiBold
                        font.features: ({ "tnum": 1 })
                        color: Theme.accentInk
                    }

                    Text {
                        anchors.right: parent.right
                        textFormat: Text.PlainText
                        text: Tr.t(server.modelData.network ? "the network too" : "this machine")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLabel
                        color: server.modelData.network ? Theme.indicatorWarn : Theme.textMuted
                    }
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    RoundButton {
                        size: Theme.controlSmall
                        iconSize: Theme.iconSmall
                        ground: Theme.surfaceHoverIn(QsWindow.window)
                        icon: "globe"
                        available: !server.stopping
                        onClicked: server.clicked()
                    }

                    RoundButton {
                        size: Theme.controlSmall
                        iconSize: Theme.iconSmall
                        ground: Theme.surfaceHoverIn(QsWindow.window)
                        icon: "copy"
                        available: !server.stopping
                        onClicked: {
                            ServersService.copy(server.port)
                            OsdService.requested("copy", ServersService.url(server.port), -1)
                        }
                    }

                    RoundButton {
                        size: Theme.controlSmall
                        iconSize: Theme.iconSmall
                        ground: Theme.surfaceHoverIn(QsWindow.window)
                        icon: "stop"
                        iconColor: Theme.indicatorBad
                        available: !server.stopping && ServersService.stopping === 0
                        onClicked: ServersService.stop(server.modelData.pid, server.port)
                    }
                }
            }
        }
    }
}
