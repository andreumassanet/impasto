// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B L U E T O O T H   F A C E                                            │
// │   what is connected · a list, or the radio's own mark                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// The mark is a switch for the radio.
WidgetFace {
    id: root

    readonly property var devices: BluetoothService.connectedDevices
    readonly property bool listed: root.variant === "list" && root.devices.length > 0

    title: root.listed ? "Bluetooth" : ""
    icon: "bluetooth"
    aside: root.listed && !root.small ? `${root.devices.length}` : ""

    Loader {
        anchors.fill: parent
        sourceComponent: root.listed ? list : symbol
    }

    Component {
        id: list

        Item {
            Grid {
                id: rows

                readonly property int most: root.small ? 3 : 6

                x: root.pad
                y: root.body + 6
                width: parent.width - 2 * root.pad
                columns: root.wide && root.devices.length > 1 ? 2 : 1
                columnSpacing: 12
                rowSpacing: 6

                Repeater {
                    model: ScriptModel {
                        values: root.devices.slice(0, rows.most)
                    }

                    Item {
                        id: line

                        required property var modelData

                        width: (rows.width - (rows.columns - 1) * rows.columnSpacing) / rows.columns
                        height: root.scaled(38)

                        Rectangle {
                            id: disc

                            width: parent.height
                            height: width
                            radius: width / 2
                            color: root.ink.raised

                            Icon {
                                anchors.centerIn: parent
                                name: BluetoothService.deviceIcon(line.modelData)
                                size: Math.round(parent.width * 0.52)
                                active: true
                                color: root.ink.text
                            }
                        }

                        Words {
                            x: disc.width + 10
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: level.visible ? -8 : 0
                            width: parent.width - x
                            text: line.modelData.name
                            font.weight: Font.DemiBold
                            color: root.ink.text
                        }

                        Words {
                            id: level

                            x: disc.width + 10
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: 9
                            visible: line.modelData.batteryAvailable
                            text: `${Math.round(line.modelData.battery * 100)}%`
                            font.pixelSize: Theme.fontSizeLabel
                            color: root.ink.muted
                        }
                    }
                }
            }
        }
    }

    Component {
        id: symbol

        Item {
            Rectangle {
                id: disc

                x: root.small ? (parent.width - width) / 2 : 22
                y: root.small ? root.scaled(24) : 22
                width: root.small ? root.scaled(100) : parent.height - 44
                height: width
                radius: width / 2
                color: BluetoothService.enabled ? root.ink.fill : root.ink.raised
                scale: press.pressed ? Theme.pressed : 1

                Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                Behavior on scale { Move { duration: Theme.durationMedium } }

                Icon {
                    anchors.centerIn: parent
                    name: "bluetooth"
                    size: Math.round(parent.width * 0.5)
                    active: BluetoothService.enabled
                    color: BluetoothService.enabled ? root.ink.on : root.ink.muted

                    Binding on off { value: !BluetoothService.enabled }
                }

                MouseArea {
                    id: press

                    anchors.fill: parent
                    enabled: BluetoothService.available
                    cursorShape: Qt.PointingHandCursor
                    onClicked: BluetoothService.toggle()
                }
            }

            Column {
                x: root.small ? root.pad : disc.x + disc.width + 24
                y: root.small ? disc.y + disc.height + 12 : (parent.height - height) / 2
                width: parent.width - x - root.pad

                Words {
                    width: parent.width
                    horizontalAlignment: root.small ? Text.AlignHCenter : Text.AlignLeft
                    text: root.small && root.devices.length > 0 ? BluetoothService.summary : "Bluetooth"
                    font.pixelSize: root.small ? Theme.fontSizeRegular : Theme.fontSizeLarge
                    font.weight: Font.DemiBold
                    color: root.ink.text
                }

                Words {
                    width: parent.width
                    horizontalAlignment: root.small ? Text.AlignHCenter : Text.AlignLeft
                    text: root.small && root.devices.length > 0 ? Tr.t("Connected") : BluetoothService.summary
                    font.pixelSize: root.small ? Theme.fontSizeLabel : Theme.fontSizeSmall
                    color: root.ink.muted
                }

                Repeater {
                    model: root.wide && root.devices.length > 1 ? root.devices.slice(0, 3) : []

                    Words {
                        required property var modelData

                        width: parent.width
                        topPadding: 6
                        text: modelData.name
                        color: root.ink.text
                    }
                }
            }
        }
    }
}
