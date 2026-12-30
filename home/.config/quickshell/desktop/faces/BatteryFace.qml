// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B A T T E R Y   F A C E                                                │
// │   the charge · a ring with every device beside it, or a cell             │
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

    readonly property real level: BatteryService.percent / 100
    readonly property var facts: [
        BatteryService.watts > 0 ? { icon: "bolt", text: `${BatteryService.watts.toFixed(1)} W` } : null,
        BatteryService.healthKnown ? { icon: "leaf", text: Tr.t("%1% health").arg(BatteryService.health) } : null
    ].filter(fact => fact !== null)

    Loader {
        anchors.fill: parent
        sourceComponent: !BatteryService.available ? none : root.variant === "cell" ? cell : ring
    }

    Component {
        id: none

        Empty {
            ink: root.ink
            icon: "battery"
            off: true
            title: Tr.t("Battery")
            note: Tr.t("no battery")
        }
    }

    component Beside: Column {
        width: parent?.width ?? 0
        spacing: 0

        Reading {
            size: root.scaled(48)
            text: `${BatteryService.percent}%`
            color: root.ink.text
        }

        Words {
            width: parent.width
            text: BatteryService.estimate !== "" ? BatteryService.estimate : BatteryService.stateWord
            font.pixelSize: Theme.fontSizeRegular
            color: root.ink.muted
        }

        Item { width: 1; height: 10 }

        Repeater {
            model: root.facts

            Item {
                required property var modelData

                width: parent.width
                height: 24

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: parent.modelData.icon
                    size: Theme.iconSmall
                    color: root.ink.faint
                }

                Words {
                    x: 24
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.modelData.text
                    color: root.ink.muted
                }
            }
        }
    }

    Component {
        id: ring

        Item {
            RingIndicator {
                x: 14
                y: 14
                width: parent.height - 28
                height: width
                thickness: root.scaled(13)
                progress: root.level
                trackColor: root.ink.raised
                fillColor: BatteryService.tint

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: BatteryService.charging ? "bolt" : "laptop"
                        size: root.scaled(root.small ? 34 : 52)
                        active: true
                        color: BatteryService.charging ? BatteryService.tint : root.ink.text
                    }

                    Reading {
                        visible: root.small
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: root.scaled(36)
                        text: `${BatteryService.percent}%`
                        color: root.ink.text
                    }
                }
            }

            Beside {
                visible: root.wide
                x: root.half + 6
                width: parent.width - x - root.pad
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    Component {
        id: cell

        Item {
            Item {
                id: can

                x: root.small ? root.pad : 22
                y: root.small ? root.scaled(74) : (parent.height - height) / 2
                width: root.small ? parent.width - 2 * root.pad - 8 : root.scaled(158)
                height: root.scaled(root.small ? 74 : 92)

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusMedium
                    color: root.ink.raised

                    Rectangle {
                        property real share: root.level

                        x: 6
                        y: 6
                        width: Math.max(radius * 2, (parent.width - 12) * share)
                        height: parent.height - 12
                        radius: parent.radius - 6
                        color: BatteryService.tint

                        Behavior on share { Move {} }
                    }

                    Icon {
                        anchors.centerIn: parent
                        visible: BatteryService.charging
                        name: "bolt"
                        size: root.scaled(38)
                        active: true
                        color: root.ink.ground
                    }
                }

                Rectangle {
                    x: parent.width + 3
                    anchors.verticalCenter: parent.verticalCenter
                    width: 5
                    height: parent.height * 0.36
                    radius: 2.5
                    color: root.ink.raised
                }
            }

            Reading {
                visible: root.small
                x: root.pad
                y: root.pad - 10
                size: root.scaled(40)
                text: `${BatteryService.percent}%`
                color: root.ink.text
            }

            Words {
                visible: root.small
                x: root.pad
                y: parent.height - height - root.pad + 1
                width: parent.width - 2 * root.pad
                text: BatteryService.estimate !== "" ? BatteryService.estimate : BatteryService.stateWord
                color: root.ink.muted
            }

            Beside {
                visible: root.wide
                x: root.half + 12
                width: parent.width - x - root.pad
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
