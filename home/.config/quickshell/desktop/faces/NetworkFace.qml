// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N E T W O R K   F A C E                                                │
// │   the connection · its signal, or what is crossing it                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

WidgetFace {
    id: root

    readonly property bool wired: NetworkService.wiredConnected
    readonly property bool joined: root.wired || NetworkService.wifiConnected
    readonly property real most: Math.max(1024, ...StatsService.downHistory, ...StatsService.upHistory)

    title: root.variant === "traffic" ? (root.small ? Tr.t("Traffic") : NetworkService.connectionName) : ""
    icon: NetworkService.icon

    Loader {
        anchors.fill: parent
        sourceComponent: root.variant === "traffic" ? traffic : signal
    }

    component Rate: Item {
        id: rate

        property string icon: "arrowdown"
        property string name: ""
        property string figure: ""
        property color tint: root.ink.accent

        height: 40

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 32
            height: 32
            radius: 16
            color: root.ink.raised

            Icon {
                anchors.centerIn: parent
                name: rate.icon
                size: Theme.iconSmall
                color: rate.tint
            }
        }

        Words {
            x: 42
            y: 2
            width: parent.width - x
            text: rate.figure
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.DemiBold
            color: root.ink.text
        }

        Words {
            x: 42
            y: 22
            text: rate.name
            font.pixelSize: Theme.fontSizeLabel
            color: root.ink.muted
        }
    }

    component Rates: Column {
        spacing: 8

        Rate {
            width: parent.width
            name: Tr.t("Down")
            figure: StatsService.rate(StatsService.networkDown)
        }

        Rate {
            width: parent.width
            icon: "arrowup"
            name: Tr.t("Up")
            figure: StatsService.rate(StatsService.networkUp)
            tint: root.ink.text
        }
    }

    // ── SIGNAL ──────────────────────────────────────────────────────────────

    Component {
        id: signal

        Item {
            Item {
                id: disc

                x: root.small ? (parent.width - width) / 2 : 14
                y: root.small ? root.scaled(24) : 14
                width: root.small ? root.scaled(100) : parent.height - 28
                height: width

                RingIndicator {
                    anchors.fill: parent
                    thickness: Math.round(parent.width * 0.075)
                    progress: root.wired ? 1 : root.joined ? NetworkService.strength : 0
                    trackColor: root.ink.raised
                    fillColor: root.joined ? root.ink.accent : root.ink.lifted
                }

                Icon {
                    anchors.centerIn: parent
                    name: root.wired ? "ethernet" : "wifi"
                    size: Math.round(parent.width * 0.44)
                    active: true
                    color: root.joined ? root.ink.text : root.ink.muted

                    Binding on off { when: !root.joined; value: true }
                    Binding on level { when: root.joined && !root.wired; value: NetworkService.strength }
                }
            }

            Column {
                visible: root.small
                x: root.pad
                y: disc.y + disc.height + 12
                width: parent.width - 2 * root.pad

                Words {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: NetworkService.connectionName
                    font.pixelSize: Theme.fontSizeRegular
                    font.weight: Font.DemiBold
                    color: root.ink.text
                }

                Words {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: NetworkService.stateLine
                    font.pixelSize: Theme.fontSizeLabel
                    color: root.ink.muted
                }
            }

            Item {
                visible: root.wide
                x: root.half + 6
                width: parent.width - x - root.pad
                height: parent.height

                Words {
                    y: root.pad
                    width: parent.width
                    text: NetworkService.connectionName
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.DemiBold
                    color: root.ink.text
                }

                Words {
                    y: root.pad + 23
                    width: parent.width
                    text: NetworkService.stateLine
                    color: root.ink.muted
                }

                Rates {
                    y: parent.height - height - root.pad
                    width: parent.width
                    visible: root.joined
                }
            }
        }
    }

    // ── TRAFFIC ─────────────────────────────────────────────────────────────

    // Off the edge, so a quiet line is still a line.
    function lifted(history: var): var {
        return history.map(rate => rate + root.most * 0.08)
    }

    Component {
        id: traffic

        Item {
            Bleed {
                Sparkline {
                    y: parent.height - height
                    width: parent.width
                    height: parent.height * (root.small ? 0.36 : 0.44)
                    filled: true
                    values: root.lifted(StatsService.downHistory)
                    maximum: root.most * 1.18
                    stroke: root.ink.accent
                }

                Sparkline {
                    y: parent.height - height
                    width: parent.width
                    height: parent.height * (root.small ? 0.36 : 0.44)
                    filled: true
                    wash: 0
                    values: root.lifted(StatsService.upHistory)
                    maximum: root.most * 1.18
                    stroke: root.ink.faint
                }
            }

            Grid {
                x: root.pad
                y: root.body + (root.small ? -2 : 4)
                width: parent.width - 2 * root.pad
                columns: root.small ? 1 : 2
                rowSpacing: 2

                Rate {
                    width: parent.width / parent.columns
                    name: Tr.t("Down")
                    figure: StatsService.rate(StatsService.networkDown)
                }

                Rate {
                    width: parent.width / parent.columns
                    icon: "arrowup"
                    name: Tr.t("Up")
                    figure: StatsService.rate(StatsService.networkUp)
                    tint: root.ink.text
                }
            }
        }
    }
}
