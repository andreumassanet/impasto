// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S T A T S   F A C E                                                    │
// │   the machine · its last minutes, or its levels as rings                 │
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

    readonly property int cpu: Math.round(StatsService.cpu)
    readonly property int memory: Math.round(StatsService.memoryFraction * 100)
    readonly property bool warm: StatsService.temperature?.celsius !== undefined
    readonly property var disk: StatsService.disks[0] ?? null
    readonly property real most: Math.max(1024, ...StatsService.downHistory, ...StatsService.upHistory)

    Loader {
        anchors.fill: parent
        sourceComponent: root.variant === "rings" ? rings : graphs
    }

    // ── GRAPHS ──────────────────────────────────────────────────────────────

    component Half: Item {
        id: half

        property string icon: "cpu"
        property string name: ""
        property string figure: ""
        property string note: ""
        property var values: []
        property real ceiling: 1
        property color tint: root.ink.accent
        property int big: root.scaled(40)

        Sparkline {
            y: parent.height - height
            width: parent.width
            height: parent.height * 0.42
            filled: true
            values: half.values
            maximum: half.ceiling
            stroke: half.tint
        }

        Item {
            x: root.pad
            y: root.pad - 2
            width: parent.width - 2 * root.pad
            height: 22

            Icon {
                id: symbol

                anchors.verticalCenter: parent.verticalCenter
                name: half.icon
                size: Theme.iconMedium
                active: true
                color: half.tint
            }

            Words {
                x: 28
                width: parent.width - x
                anchors.verticalCenter: parent.verticalCenter
                text: half.name
                font.weight: Font.DemiBold
                color: root.ink.muted
            }
        }

        Reading {
            id: reading

            x: root.pad - 1
            y: root.pad + 22
            width: Math.min(implicitWidth, parent.width - 2 * root.pad)
            size: half.big
            text: half.figure
            color: root.ink.text
        }

        Words {
            x: root.pad
            y: reading.y + reading.height - 2
            width: parent.width - 2 * root.pad
            text: half.note
            font.pixelSize: Theme.fontSizeLabel
            color: root.ink.faint
        }
    }

    component Cpu: Half {
        name: Tr.t("Processor")
        figure: `${root.cpu}%`
        note: `${Tr.t("load")} ${StatsService.load[0].toFixed(2)}`
        values: StatsService.cpuHistory
    }

    component Memory: Half {
        icon: "memory"
        name: Tr.t("Memory")
        figure: `${root.memory}%`
        note: StatsService.bytes(StatsService.memoryUsed)
        values: StatsService.memoryHistory
        tint: root.ink.text
    }

    Component {
        id: graphs

        Bleed {
            Loader {
                anchors.fill: parent
                sourceComponent: root.small ? one : root.wide ? two : four
            }

            Component {
                id: one

                Cpu { note: `RAM ${root.memory}%` }
            }

            Component {
                id: two

                Row {
                    Cpu { width: root.width / 2; height: root.height }
                    Memory { width: root.width / 2; height: root.height }
                }
            }

            Component {
                id: four

                Grid {
                    columns: 2

                    Cpu { width: root.width / 2; height: root.height / 2 }
                    Memory { width: root.width / 2; height: root.height / 2 }

                    Half {
                        width: root.width / 2
                        height: root.height / 2
                        icon: "thermometer"
                        name: Tr.t("Temperature")
                        figure: root.warm ? `${Math.round(StatsService.temperature.celsius)}°` : "—"
                        note: root.warm ? StatsService.thermalWord : ""
                        values: StatsService.temperatureHistory
                        ceiling: 100
                        tint: Theme.indicatorWarn
                    }

                    Half {
                        width: root.width / 2
                        height: root.height / 2
                        icon: "traffic"
                        name: Tr.t("Network")
                        big: root.scaled(28)
                        figure: StatsService.rate(StatsService.networkDown)
                        note: `↑ ${StatsService.rate(StatsService.networkUp)}`
                        values: StatsService.downHistory
                        ceiling: root.most * 1.1
                        tint: root.ink.good
                    }
                }
            }
        }
    }

    // ── RINGS ───────────────────────────────────────────────────────────────

    readonly property var levels: [
        { icon: "cpu", name: Tr.t("Processor"), value: root.cpu / 100, figure: `${root.cpu}%`, tint: root.ink.accent },
        { icon: "memory", name: Tr.t("Memory"), value: StatsService.memoryFraction, figure: `${root.memory}%`, tint: root.ink.text },
        root.disk ? { icon: "disk", name: Tr.t("Disk"), value: root.disk.used / Math.max(1, root.disk.total),
            figure: `${Math.round(100 * root.disk.used / Math.max(1, root.disk.total))}%`, tint: root.ink.good } : null,
        root.warm ? { icon: "thermometer", name: Tr.t("Temperature"), value: StatsService.temperature.celsius / 100,
            figure: `${Math.round(StatsService.temperature.celsius)}°`, tint: Theme.indicatorWarn } : null
    ].filter(level => level !== null)

    // What a row reads for the moment a sensor goes.
    readonly property var nothing: ({ icon: "", name: "", value: 0, figure: "", tint: "transparent" })

    component Key: Item {
        id: key

        property var level: root.nothing

        height: 26

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: key.level.icon
            size: Theme.iconBar
            active: true
            color: key.level.tint
        }

        Words {
            x: 28
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - value.width - 8
            text: key.level.name
            color: root.ink.muted
        }

        Words {
            id: value

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: key.level.figure
            font.pixelSize: Theme.fontSizeRegular
            font.weight: Font.DemiBold
            color: root.ink.text
        }
    }

    Component {
        id: rings

        Item {
            Rings {
                id: circles

                x: root.large ? (parent.width - width) / 2 : 14
                y: root.large ? 20 : 14
                width: root.large ? parent.height - 20 - 26 - 64 - 22 : parent.height - 28
                ink: root.ink
                levels: root.levels.slice(0, root.small ? 2 : 4).map(level => ({ value: level.value, color: level.tint }))

                Column {
                    visible: root.small || root.levels.length < 4
                    anchors.centerIn: parent
                    spacing: 0

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: "cpu"
                        size: Math.round(circles.width * (root.large ? 0.1 : 0.19))
                        active: true
                        color: root.ink.accent
                    }

                    Reading {
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: Math.round(circles.width * (root.large ? 0.12 : 0.21))
                        text: `${root.cpu}%`
                        color: root.ink.text
                    }
                }
            }

            Grid {
                id: legend

                visible: !root.small
                x: root.wide ? circles.width + 34 : root.pad + 4
                y: root.wide ? (parent.height - height) / 2 : circles.y + circles.height + 26
                width: parent.width - x - root.pad
                columns: root.large ? 2 : 1
                columnSpacing: 28
                rowSpacing: root.wide ? root.scaled(12) : 12

                Repeater {
                    model: root.small ? 0 : root.levels.length

                    Key {
                        required property int index

                        width: (legend.width - (legend.columns - 1) * legend.columnSpacing) / legend.columns
                        level: root.levels[index] ?? root.nothing
                    }
                }
            }
        }
    }
}
