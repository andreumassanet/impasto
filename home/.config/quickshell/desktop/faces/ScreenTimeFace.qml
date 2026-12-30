// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S C R E E N   T I M E   F A C E                                        │
// │   the hours at the screen · by app, or round the clock                   │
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

    readonly property var digest: ScreenTimeService.todayDigest
    readonly property var recent: ScreenTimeService.summary?.recent ?? []
    readonly property string total: ScreenTimeService.short(ScreenTimeService.todayTotal)
    readonly property var shades: [1, 0.72, 0.5, 0.34, 0.2]

    readonly property bool blank: !ScreenTimeService.summary || root.digest.apps.length === 0

    title: root.blank ? "" : Tr.t("Screen time")
    icon: "hourglass"

    Loader {
        anchors.fill: parent
        sourceComponent: root.blank ? none
            : root.variant === "day" ? day : apps
    }

    Component {
        id: none

        Empty {
            ink: root.ink
            icon: "hourglass"
            title: Tr.t("Screen time")
            note: ScreenTimeService.todayNote
        }
    }

    component Used: Item {
        id: used

        required property var modelData

        height: 32

        Image {
            id: tile

            readonly property string art: used.modelData.icon ?? ""

            anchors.verticalCenter: parent.verticalCenter
            width: 24
            height: 24
            sourceSize: Qt.size(48, 48)
            asynchronous: true
            source: tile.art !== "" ? Theme.appIcon(tile.art) : ""
        }

        Icon {
            anchors.centerIn: tile
            visible: tile.art === "" || tile.status === Image.Error
            name: "window"
            size: Theme.iconMedium
            color: root.ink.muted
        }

        Words {
            x: 34
            y: 0
            width: parent.width - x - time.width - 8
            text: used.modelData.name
            color: root.ink.text
        }

        Words {
            id: time

            anchors.right: parent.right
            text: ScreenTimeService.short(used.modelData.seconds)
            color: root.ink.muted
        }

        Bar {
            x: 34
            y: 22
            width: parent.width - x
            height: 4
            ink: root.ink
            progress: used.modelData.seconds / Math.max(1, root.digest.apps[0].seconds)
        }
    }

    // The last seven days, today's in the accent.
    component Week: Item {
        id: week

        readonly property var totals: root.recent.map(entry =>
            Object.values(entry.classes ?? {}).reduce((sum, seconds) => sum + seconds, 0))
        readonly property real most: Math.max(1, ...week.totals)
        readonly property bool lettered: week.height > 60

        Repeater {
            model: root.recent

            Item {
                id: bar

                required property var modelData
                required property int index

                readonly property bool today: bar.index === root.recent.length - 1

                x: bar.index * week.width / root.recent.length
                width: week.width / root.recent.length
                height: week.height

                Rectangle {
                    readonly property real room: parent.height - (week.lettered ? 20 : 0)

                    anchors.horizontalCenter: parent.horizontalCenter
                    y: room - height
                    width: Math.min(parent.width - 6, 26)
                    height: Math.max(width / 2, room * week.totals[bar.index] / week.most)
                    radius: Math.min(width / 2, 8)
                    color: bar.today ? root.ink.accent : root.ink.lifted
                }

                Words {
                    visible: week.lettered
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height - height
                    text: Tr.initial(ScreenTimeService.dateOf(bar.modelData.date))
                    font.pixelSize: Theme.fontSizeLabel
                    color: bar.today ? root.ink.text : root.ink.muted
                }
            }
        }
    }

    Component {
        id: apps

        Item {
            Reading {
                id: figure

                x: root.pad - 1
                y: root.body - 5
                width: Math.min(implicitWidth, root.side - 2 * root.pad)
                size: root.scaled(44)
                text: root.total
                color: root.ink.text
            }

            Week {
                visible: root.small || root.wide
                x: root.pad - 3
                y: figure.y + figure.height + 6
                width: (root.small ? parent.width : root.side) - 2 * x
                height: parent.height - y - root.pad + 2
            }

            Column {
                visible: root.wide
                x: root.half + 6
                y: root.body + 4
                width: parent.width - x - root.pad
                spacing: root.scaled(12)

                Repeater {
                    model: root.wide ? root.digest.apps.slice(0, 3) : []
                    Used { width: parent.width }
                }
            }

            // Tall: the week beside the figure, and the longest used under.
            Week {
                visible: root.large
                x: root.half
                y: root.body
                width: parent.width - x - root.pad
                height: root.side - y - 10
            }

            Words {
                visible: root.large
                x: root.pad
                y: figure.y + figure.height
                width: root.side - 2 * root.pad
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                text: ScreenTimeService.todayAgainst || Tr.t("today")
                color: root.ink.muted
            }

            Column {
                visible: root.large
                x: root.pad
                y: root.side + 14
                width: parent.width - 2 * root.pad
                spacing: Math.max(6, (parent.height - y - root.pad - 4 * 32) / 3)

                Repeater {
                    model: root.large ? root.digest.apps.slice(0, 4) : []
                    Used { width: parent.width }
                }
            }

            // Wide open: the week, and the apps in two columns.
            Week {
                visible: root.band
                x: root.pad - 3
                y: figure.y + figure.height + 6
                width: root.side - 2 * x
                height: parent.height - y - root.pad + 2
            }

            Grid {
                id: spread

                visible: root.band
                x: root.half + 6
                y: root.body + 4
                width: parent.width - x - root.pad
                flow: Grid.TopToBottom
                rows: 3
                rowSpacing: root.scaled(12)
                columnSpacing: 36

                Repeater {
                    model: root.band ? root.digest.apps.slice(0, 6) : []
                    Used { width: (spread.width - spread.columnSpacing) / 2 }
                }
            }
        }
    }

    // ── DAY ─────────────────────────────────────────────────────────────────

    component Kinds: Grid {
        id: kinds

        columns: 1
        columnSpacing: 28

        Repeater {
            model: root.digest.categories.slice(0, 4)

            Item {
                id: kind

                required property var modelData

                readonly property int rank: root.digest.ranked.indexOf(kind.modelData.id)

                width: (kinds.width - (kinds.columns - 1) * kinds.columnSpacing) / kinds.columns
                height: 28

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 10
                    height: 10
                    radius: 3
                    color: Qt.alpha(root.ink.accent, root.shades[kind.rank < 0 ? 4 : kind.rank] ?? 0.2)
                }

                Words {
                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - spent.width - 6
                    text: kind.modelData.name
                    color: root.ink.text
                }

                Words {
                    id: spent

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: ScreenTimeService.short(kind.modelData.seconds)
                    color: root.ink.muted
                }
            }
        }
    }

    Component {
        id: day

        Item {
            DayDial {
                id: dial

                x: root.large ? (parent.width - width) / 2 : root.small ? (parent.width - width) / 2 : root.pad
                y: root.body - (root.large ? 4 : 2)
                width: root.large ? parent.height - y - 100 : parent.height - y - 14
                height: width
                sessions: root.digest.sessions
                accent: root.ink.accent
                ink: root.ink.text
                numerals: root.large

                Reading {
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width * 0.52)
                    size: Math.round(parent.width * (root.large ? 0.14 : 0.17))
                    text: root.total
                    color: root.ink.text
                }
            }

            Kinds {
                visible: root.wide || root.band
                x: dial.x + dial.width + 24
                y: dial.y + (dial.height - height) / 2
                width: (root.band ? root.width * 0.5 : root.width - root.pad) - x
            }

            Kinds {
                visible: root.large
                x: root.pad
                y: dial.y + dial.height + 18
                width: parent.width - 2 * root.pad
                columns: 2
            }

            Column {
                visible: root.band
                x: parent.width * 0.5 + 40
                y: root.body + 4
                width: parent.width - x - root.pad
                spacing: root.scaled(12)

                Repeater {
                    model: root.band ? root.digest.apps.slice(0, 3) : []
                    Used { width: parent.width }
                }
            }
        }
    }
}
