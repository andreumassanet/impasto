// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D E V I C E S   F A C E                                                │
// │   every device with a battery · rings, or a list                         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// A square gives one device all of itself and four a quarter each; the wide
// one lines up to four.
WidgetFace {
    id: root

    readonly property var devices: DeviceService.devices.slice(0, 4)
    readonly property bool listed: root.variant === "list" && root.devices.length > 0

    function tintOf(level: real): color {
        return level < 0.2 ? Theme.indicatorBad : root.ink.accent
    }

    title: root.listed ? Tr.t("Devices") : ""
    icon: "battery"

    Loader {
        anchors.fill: parent
        sourceComponent: root.devices.length === 0 ? none : root.listed ? list : rings
    }

    Component {
        id: none

        Empty {
            ink: root.ink
            icon: "headphones"
            title: Tr.t("Devices")
            note: Tr.t("No device with a battery")
        }
    }

    component Ringed: RingIndicator {
        id: ringed

        required property var modelData
        property bool figured: true

        height: width
        thickness: Math.max(6, Math.round(width * 0.075))
        progress: ringed.modelData.level
        trackColor: root.ink.raised
        fillColor: root.tintOf(ringed.modelData.level)

        Column {
            anchors.centerIn: parent
            spacing: 0

            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: ringed.modelData.charging ? "bolt" : ringed.modelData.glyph
                size: Math.round(ringed.width * (ringed.figured ? 0.28 : 0.42))
                active: true
                color: root.ink.text
            }

            Reading {
                visible: ringed.figured
                anchors.horizontalCenter: parent.horizontalCenter
                size: Math.max(Theme.fontSizeSmall, Math.round(ringed.width * 0.2))
                text: `${Math.round(ringed.modelData.level * 100)}`
                color: root.ink.text
            }
        }
    }

    Component {
        id: rings

        Item {
            Loader {
                anchors.fill: parent
                sourceComponent: root.wide ? lined : root.devices.length === 1 ? one : quarters
            }

            Component {
                id: one

                Item {
                    Ringed {
                        id: only

                        modelData: root.devices[0]
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 16
                        width: root.scaled(140)
                    }

                    Words {
                        x: root.pad
                        y: only.y + only.height + 9
                        width: parent.width - 2 * root.pad
                        horizontalAlignment: Text.AlignHCenter
                        text: root.devices[0].name
                        color: root.ink.muted
                    }
                }
            }

            Component {
                id: quarters

                Item {
                    Grid {
                        id: four

                        readonly property int side: Math.round((root.width - 32 - 12) / 2)

                        anchors.centerIn: parent
                        columns: 2
                        spacing: 12

                        Repeater {
                            // Four places, filled as they arrive, so two do not
                            // leave half a card.
                            model: root.devices.concat(new Array(4 - root.devices.length).fill(null))

                            Item {
                                id: quarter

                                required property var modelData

                                width: four.side
                                height: four.side

                                Loader {
                                    anchors.fill: parent
                                    sourceComponent: quarter.modelData ? taken : free
                                }

                                Component {
                                    id: taken
                                    Ringed { modelData: quarter.modelData }
                                }

                                Component {
                                    id: free

                                    RingIndicator {
                                        thickness: Math.max(6, Math.round(width * 0.075))
                                        progress: 0
                                        trackColor: root.ink.raised
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Component {
                id: lined

                Row {
                    id: line

                    readonly property int side: Math.min(root.scaled(112),
                        Math.round((root.width - 2 * root.pad) / root.devices.length - 14))

                    x: root.pad
                    y: (root.height - side - 28) / 2
                    width: parent.width - 2 * root.pad

                    Repeater {
                        model: root.devices

                        Item {
                            id: place

                            required property var modelData

                            width: line.width / root.devices.length
                            height: line.side + 28

                            Ringed {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: line.side
                                modelData: place.modelData
                            }

                            Words {
                                y: line.side + 10
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Math.min(implicitWidth, parent.width - 8)
                                text: place.modelData.name
                                color: root.ink.muted
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: list

        Item {
            Grid {
                id: rows

                x: root.pad
                y: root.body + 6
                width: parent.width - 2 * root.pad
                columns: root.wide && root.devices.length > 1 ? 2 : 1
                columnSpacing: 28
                rowSpacing: Math.max(8, root.scaled(14))

                Repeater {
                    model: root.devices.slice(0, root.small ? 3 : 4)

                    Limit {
                        required property var modelData

                        width: (rows.width - (rows.columns - 1) * rows.columnSpacing) / rows.columns
                        ink: root.ink
                        name: modelData.name
                        figure: `${Math.round(modelData.level * 100)}%`
                        value: modelData.level
                        tint: root.tintOf(modelData.level)
                    }
                }
            }
        }
    }
}
