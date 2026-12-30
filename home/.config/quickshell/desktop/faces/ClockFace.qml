// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C L O C K   F A C E                                                    │
// │   the time as figures, hands, a date, or other cities                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// The row may name its own `hours24` and `seconds`; without them the shell's
// clock setting decides. `cities` is a world clock's list of zones, the local
// one always first.
WidgetFace {
    id: root

    readonly property bool hours24: root.row?.hours24 ?? !SettingsService.clockFormat.includes("AP")
    readonly property bool seconds: root.row?.seconds ?? SettingsService.clockShowsSeconds
    readonly property date now: clock.date

    function hour(date: date): string {
        const hours = date.getHours()
        return root.hours24 ? String(hours).padStart(2, "0") : `${hours % 12 === 0 ? 12 : hours % 12}`
    }

    function minute(date: date): string {
        return String(date.getMinutes()).padStart(2, "0")
    }

    readonly property string meridiem: root.hours24 ? "" : root.now.getHours() < 12 ? "AM" : "PM"

    SystemClock {
        id: clock
        precision: root.seconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.variant === "hands" ? hands
            : root.variant === "date" ? date
            : root.variant === "world" ? world
            : root.small || root.large ? stacked : level
    }

    // ── DIGITS ──────────────────────────────────────────────────────────────

    Component {
        id: stacked

        Item {
            readonly property int size: Math.round(root.width * (root.large ? 0.36 : 0.42))

            Reading {
                anchors.horizontalCenter: parent.horizontalCenter
                y: (parent.height - (root.large ? 40 : 0)) * 0.48 - height + size * 0.12
                size: parent.size
                text: root.hour(root.now)
                color: root.ink.text
            }

            Reading {
                anchors.horizontalCenter: parent.horizontalCenter
                y: (parent.height - (root.large ? 40 : 0)) * 0.52 - size * 0.14
                size: parent.size
                text: root.minute(root.now)
                color: root.ink.accent
            }

            Words {
                visible: root.seconds || root.meridiem !== ""
                x: parent.width - width - 14
                anchors.verticalCenter: parent.verticalCenter
                text: root.seconds ? String(root.now.getSeconds()).padStart(2, "0") : root.meridiem
                font.weight: Font.DemiBold
                color: root.ink.muted
            }

            Words {
                visible: root.large
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - height - root.pad - 6
                text: Tr.date(root.now, "dddd d MMMM")
                font.pixelSize: Theme.fontSizeLarge
                color: root.ink.muted
            }
        }
    }

    component Time: Row {
        id: time

        property int size: 100

        Reading {
            size: time.size
            text: root.hour(root.now)
            color: root.ink.text
        }

        Reading {
            size: time.size
            text: ":"
            color: root.ink.lifted
        }

        Reading {
            size: time.size
            text: root.minute(root.now)
            color: root.ink.accent
        }

        Reading {
            visible: root.seconds || root.meridiem !== ""
            anchors.baseline: parent.children[0].baseline
            leftPadding: time.size * 0.1
            size: Math.round(time.size * 0.34)
            text: root.seconds ? String(root.now.getSeconds()).padStart(2, "0") : root.meridiem
            color: root.ink.muted
        }
    }

    Component {
        id: level

        Item {
            Time {
                id: big

                x: root.band ? root.pad + root.scaled(14) : (parent.width - width) / 2
                y: root.band ? (parent.height - height) / 2 : (parent.height - 26) / 2 - height / 2
                size: root.scaled(root.band ? 150 : root.seconds || root.meridiem !== "" ? 104 : 124)
            }

            Words {
                visible: root.wide
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - height - root.pad
                text: Tr.date(root.now, "dddd d MMMM")
                font.pixelSize: Theme.fontSizeMedium
                color: root.ink.muted
            }

            // The band's other half: the day, and the week it is in.
            Loader {
                active: root.band
                x: big.x + big.width + root.scaled(44)
                width: parent.width - x - root.pad
                height: parent.height
                sourceComponent: Item {
                    Words {
                        y: root.pad + 2
                        width: parent.width
                        text: Tr.date(root.now, "dddd d MMMM")
                        font.pixelSize: Theme.fontSizeTitle
                        font.weight: Font.DemiBold
                        color: root.ink.text
                    }

                    WeekStrip {
                        y: root.pad + 50
                        width: parent.width
                        height: parent.height - y - root.pad
                        ink: root.ink
                        today: root.now
                        pickable: false
                    }
                }
            }
        }
    }

    // ── HANDS ───────────────────────────────────────────────────────────────

    Component {
        id: hands

        Item {
            Dial {
                id: dial

                x: root.wide || root.band ? 14 : (parent.width - width) / 2
                y: root.large ? 18 : 14
                width: root.large ? parent.height - 76 : parent.height - 28
                ink: root.ink
                now: root.now
                seconds: root.seconds
                numerals: root.large
            }

            Words {
                visible: root.large
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - height - 18
                text: Tr.date(root.now, "dddd d MMMM")
                font.pixelSize: Theme.fontSizeLarge
                color: root.ink.muted
            }

            Loader {
                active: root.wide || root.band
                x: dial.x + dial.width + root.scaled(22)
                width: root.band ? root.side * 0.95 : parent.width - x - root.pad
                height: parent.height
                sourceComponent: Beside {}
            }

            Loader {
                active: root.band
                x: parent.width / 2 + 8
                width: parent.width - x - root.pad
                height: parent.height
                sourceComponent: Item {
                    Words {
                        y: root.pad + 2
                        text: Tr.date(root.now, "MMMM yyyy")
                        font.weight: Font.DemiBold
                        color: root.ink.muted
                    }

                    WeekStrip {
                        y: root.pad + 32
                        width: parent.width
                        height: parent.height - y - root.pad
                        ink: root.ink
                        today: root.now
                        pickable: false
                    }
                }
            }
        }
    }

    component Beside: Column {
        topPadding: (height - childrenRect.height) / 2
        height: parent?.height ?? 0
        spacing: 0

        Words {
            text: Tr.date(root.now, "dddd")
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.DemiBold
            color: root.ink.accent
        }

        Reading {
            size: root.scaled(64)
            text: `${root.now.getDate()}`
            color: root.ink.text
        }

        Words {
            text: Tr.date(root.now, "MMMM")
            font.pixelSize: Theme.fontSizeMedium
            color: root.ink.muted
        }
    }

    // ── DATE ────────────────────────────────────────────────────────────────

    Component {
        id: date

        Item {
            Words {
                x: root.pad
                y: root.pad - 2
                text: Tr.date(root.now, "dddd")
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
                color: root.ink.accent
            }

            Words {
                x: parent.width - width - root.pad
                y: root.pad - 2
                visible: !root.small
                text: `${root.hour(root.now)}:${root.minute(root.now)}`
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
                color: root.ink.text
            }

            Reading {
                id: number

                x: root.pad - 4
                y: root.pad + 14
                size: root.scaled(96)
                text: `${root.now.getDate()}`
                color: root.ink.text
            }

            Words {
                id: under

                x: root.pad
                y: root.side - height - root.pad + 2
                text: root.small ? `${Tr.date(root.now, "MMM")} · ${root.hour(root.now)}:${root.minute(root.now)}`
                    : Tr.date(root.now, "MMMM yyyy")
                font.pixelSize: Theme.fontSizeMedium
                color: root.ink.muted
            }

            Loader {
                active: !root.small && !root.large
                x: root.half
                y: root.pad + 32
                width: (root.band ? root.width / 2 - x : root.width - x) - root.pad
                sourceComponent: Agenda {
                    ink: root.ink
                    now: root.now
                    most: 3
                }
            }

            Loader {
                active: root.band
                x: parent.width / 2 + 8
                y: root.pad + 32
                width: parent.width - x - root.pad
                height: parent.height - y - root.pad
                sourceComponent: WeekStrip {
                    ink: root.ink
                    today: root.now
                    pickable: false
                }
            }

            Loader {
                active: root.large
                x: root.pad
                y: root.side + 4
                width: parent.width - 2 * root.pad
                height: parent.height - y - root.pad
                sourceComponent: Column {
                    spacing: 16

                    WeekStrip {
                        width: parent.width
                        height: root.scaled(74)
                        ink: root.ink
                        today: root.now
                        pickable: false
                    }

                    Agenda {
                        width: parent.width
                        ink: root.ink
                        now: root.now
                        most: 3
                    }
                }
            }
        }
    }

    // ── WORLD ───────────────────────────────────────────────────────────────

    // `length` and not `Array.isArray`, which is false for a list read back
    // from the settings.
    readonly property var places: {
        const own = root.row?.cities
        const zones = typeof own?.length === "number" ? own : ZonesService.fallback
        return [""].concat(zones.filter(zone => zone !== ZonesService.local))
    }

    component City: Item {
        id: city

        required property string modelData
        property int size: 40

        readonly property bool here: city.modelData === ""
        readonly property date there: city.here ? root.now : ZonesService.at(root.now, city.modelData)
        readonly property string name: city.here
            ? (ZonesService.local !== "" ? Tr.t(ZonesService.nameOf(ZonesService.local)) : Tr.t("Here"))
            : Tr.t(ZonesService.nameOf(city.modelData))
        readonly property string gap: city.here ? Tr.t("Here") : ZonesService.aheadOf(root.now, city.modelData)
        readonly property string time: `${root.hour(city.there)}:${root.minute(city.there)}`
    }

    component Beam: City {
        id: beam

        Dial {
            id: face

            visible: beam.size > 0
            anchors.verticalCenter: parent.verticalCenter
            width: beam.size
            ink: root.ink
            now: beam.there
            plain: true
        }

        Words {
            id: label

            x: beam.size > 0 ? face.width + 12 : 0
            y: parent.height / 2 - height
            width: parent.width - x - hourText.width - 8
            text: beam.name
            font.weight: Font.DemiBold
            color: root.ink.text
        }

        Words {
            x: label.x
            y: parent.height / 2 + 1
            text: beam.gap
            font.pixelSize: Theme.fontSizeLabel
            color: root.ink.muted
        }

        Reading {
            id: hourText

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            size: beam.size > 60 ? Theme.fontSizeFigure : Theme.fontSizeTitle
            text: beam.time
            color: beam.here ? root.ink.accent : root.ink.text
        }
    }

    Component {
        id: world

        Item {
            Component.onCompleted: ZonesService.subscribe()
            Component.onDestruction: ZonesService.release()

            // A square and a tall card list them, sharing the height; the wide
            // ones line them up, each under its own dial.
            Column {
                id: listed

                visible: root.small || root.large
                anchors.fill: parent
                anchors.margins: root.pad

                readonly property var shown: root.small ? root.places.slice(0, 3)
                    : root.large ? root.places.slice(0, 6) : []

                Repeater {
                    model: listed.shown

                    Beam {
                        width: listed.width
                        height: listed.height / listed.shown.length
                        size: root.small ? 0 : Math.round(Math.min(height - 14, root.scaled(84)))
                    }
                }
            }

            Row {
                id: lined

                visible: root.wide || root.band
                anchors.fill: parent
                anchors.margins: root.pad

                readonly property var shown: root.wide || root.band
                    ? root.places.slice(0, root.wide ? 3 : 6) : []

                Repeater {
                    model: lined.shown

                    City {
                        id: column

                        width: lined.width / lined.shown.length
                        height: lined.height

                        Dial {
                            id: small

                            anchors.horizontalCenter: parent.horizontalCenter
                            y: (parent.height - height - 10 - hourly.height - label.height) / 2
                            width: root.scaled(94)
                            ink: root.ink
                            now: column.there
                            plain: true
                        }

                        Reading {
                            id: hourly

                            anchors.horizontalCenter: parent.horizontalCenter
                            y: small.y + small.height + 10
                            size: Theme.fontSizeTitle
                            text: column.time
                            color: column.here ? root.ink.accent : root.ink.text
                        }

                        Words {
                            id: label

                            anchors.horizontalCenter: parent.horizontalCenter
                            y: hourly.y + hourly.height
                            width: Math.min(implicitWidth, parent.width - 6)
                            text: column.gap === "" || root.wide ? column.name : `${column.name} · ${column.gap}`
                            color: root.ink.muted
                        }
                    }
                }
            }
        }
    }
}
