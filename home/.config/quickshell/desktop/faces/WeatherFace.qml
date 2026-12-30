// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W E A T H E R   F A C E                                                │
// │   the sky now, and the hours ahead · as a row or a curve                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets

import "../../theme"
import "../../services"
import "../../components"

WidgetFace {
    id: root

    readonly property bool ready: WeatherService.available
    readonly property var ahead: {
        const hour = WeatherService.clock.date.getHours()
        return (WeatherService.hourly ?? []).filter(block => block.tomorrow || block.hour > hour)
            .slice(0, root.band ? 8 : root.large ? 6 : 5)
    }
    readonly property string range: `↑ ${WeatherService.high}°  ↓ ${WeatherService.low}°`
    // The sky's own colour, for its mark only.
    function shade(glyph: string): color {
        const name = Icons.find(glyph)?.n ?? ""
        return name === "sun" || name === "partly" || name === "sunset" || name === "storm" ? Theme.skySun
            : name === "moon" || name === "nightpartly" ? Theme.skyMoon
            : name === "rain" || name === "snow" ? Theme.skyRain : root.ink.text
    }

    Loader {
        anchors.fill: parent
        sourceComponent: !root.ready ? none : root.variant === "curve" ? curve : now
    }

    Component {
        id: none

        Empty {
            ink: root.ink
            icon: "cloud"
            off: true
            title: WeatherService.place || Tr.t("Weather")
            note: Tr.t("no forecast")
        }
    }

    component Place: Item {
        id: place

        height: 22

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: "place"
            size: Theme.iconSmall
            active: true
            color: root.ink.accent
        }

        Words {
            x: 22
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x
            text: WeatherService.place
            font.weight: Font.DemiBold
            color: root.ink.muted
        }
    }

    component Hours: Row {
        id: hours

        Repeater {
            model: root.ahead

            Item {
                id: hour

                required property var modelData

                width: hours.width / Math.max(1, root.ahead.length)
                height: hours.height

                Words {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: String(hour.modelData.hour).padStart(2, "0")
                    font.pixelSize: Theme.fontSizeLabel
                    color: root.ink.muted
                }

                Icon {
                    anchors.centerIn: parent
                    name: hour.modelData.glyph
                    size: Math.min(root.scaled(root.band ? 46 : root.large ? 30 : 24), parent.height - 34)
                    active: true
                    color: root.shade(hour.modelData.glyph)
                }

                Words {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height - height
                    text: `${hour.modelData.temperature}°`
                    font.weight: Font.DemiBold
                    color: root.ink.text
                }
            }
        }
    }

    // The next hours' temperatures on a line, each over its hour. Eased
    // between readings, washed underneath.
    component Line: Item {
        id: line

        readonly property var temperatures: [WeatherService.temperature].concat(root.ahead.map(hour => hour.temperature))
        readonly property real least: Math.min(...line.temperatures)
        readonly property real span: Math.max(4, Math.max(...line.temperatures) - line.least)
        readonly property real gap: line.width / Math.max(1, line.temperatures.length)
        readonly property int roof: 24
        readonly property int foot: 26

        function at(index: int): point {
            const share = (line.temperatures[index] - line.least) / line.span
            return Qt.point(line.gap * (index + 0.5),
                line.roof + (1 - share) * (line.height - line.roof - line.foot - 12) + 4)
        }

        // Cosine between neighbours, flat out to both edges.
        readonly property var points: {
            const points = [Qt.point(0, line.at(0).y)]
            for (let index = 0; index < line.temperatures.length; index++) {
                const here = line.at(index)
                points.push(here)
                if (index + 1 === line.temperatures.length)
                    continue
                const next = line.at(index + 1)
                for (let step = 1; step < 12; step++) {
                    const ease = (1 - Math.cos(Math.PI * step / 12)) / 2
                    points.push(Qt.point(here.x + (next.x - here.x) * step / 12, here.y + (next.y - here.y) * ease))
                }
            }
            points.push(Qt.point(line.width, line.at(line.temperatures.length - 1).y))
            return points
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillGradient: LinearGradient {
                    y1: line.roof
                    y2: line.height
                    GradientStop { position: 0; color: Qt.alpha(root.ink.accent, 0.34) }
                    GradientStop { position: 1; color: Qt.alpha(root.ink.accent, 0) }
                }
                PathPolyline {
                    path: line.points.concat([Qt.point(line.width, line.height), Qt.point(0, line.height), line.points[0]])
                }
            }

            ShapePath {
                strokeColor: root.ink.accent
                strokeWidth: 2.5
                fillColor: "transparent"
                joinStyle: ShapePath.RoundJoin
                PathPolyline { path: line.points }
            }
        }

        Repeater {
            model: line.temperatures.length

            Item {
                id: stop

                required property int index

                readonly property point spot: line.at(stop.index)

                Rectangle {
                    visible: stop.index === 0
                    x: stop.spot.x - 5
                    y: stop.spot.y - 5
                    width: 10
                    height: 10
                    radius: 5
                    color: root.ink.text
                }

                Words {
                    x: stop.spot.x - width / 2
                    y: stop.spot.y - height - 7
                    text: `${line.temperatures[stop.index]}°`
                    font.weight: Font.DemiBold
                    color: root.ink.text
                }

                Words {
                    x: stop.spot.x - width / 2
                    y: line.height - height - 12
                    text: stop.index === 0 ? Tr.t("Now") : String(root.ahead[stop.index - 1].hour).padStart(2, "0")
                    font.pixelSize: Theme.fontSizeLabel
                    color: root.ink.muted
                }
            }
        }
    }

    // ── NOW ─────────────────────────────────────────────────────────────────

    component Today: Item {
        id: today

        property bool described: true

        Place {
            x: root.pad
            y: root.pad - 2
            width: parent.width - 2 * root.pad - sky.width
        }

        Icon {
            id: sky

            x: parent.width - width - 14
            y: 14
            name: WeatherService.glyph
            size: root.scaled(root.large ? 104 : 54)
            active: true
            color: root.shade(WeatherService.glyph)
        }

        Reading {
            x: root.pad - 2
            y: root.pad + 20
            size: root.scaled(root.large ? 72 : 58)
            text: `${WeatherService.temperature}°`
            color: root.ink.text
        }

        Column {
            visible: today.described
            x: root.pad
            y: root.side - height - root.pad + 2
            width: parent.width - 2 * root.pad

            Words {
                width: parent.width
                text: WeatherService.description
                font.weight: Font.DemiBold
                color: root.ink.text
            }

            Words {
                width: parent.width
                text: root.range
                color: root.ink.muted
            }
        }
    }

    component Fact: Item {
        id: fact

        property string icon: ""
        property string name: ""
        property string figure: ""

        height: 40

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: fact.icon
            size: Theme.iconMedium
            active: true
            color: root.ink.accent
        }

        Words {
            x: 32
            y: 2
            text: fact.figure
            font.weight: Font.DemiBold
            color: root.ink.text
        }

        Words {
            x: 32
            y: 20
            text: fact.name
            font.pixelSize: Theme.fontSizeLabel
            color: root.ink.muted
        }
    }

    component Facts: Grid {
        id: facts

        Fact {
            width: facts.width / facts.columns
            icon: "thermometer"
            name: Tr.t("Feels like")
            figure: `${WeatherService.feelsLike}°`
        }

        Fact {
            width: facts.width / facts.columns
            icon: "drop"
            name: Tr.t("Humidity")
            figure: `${WeatherService.humidity}%`
        }

        Fact {
            width: facts.width / facts.columns
            icon: "fog"
            name: Tr.t("Wind")
            figure: `${WeatherService.wind} ${SettingsService.weatherUnits === "u" ? "mph" : "km/h"}`
        }
    }

    Component {
        id: now

        Item {
            // The square's own layout, on the left of a band and over the
            // hours of a tall card; the wide one takes a shorter one.
            Today {
                visible: !root.wide
                width: root.band ? root.side * 1.1 : parent.width
                height: root.side
            }

            Loader {
                anchors.fill: parent
                active: root.wide
                sourceComponent: Item {
                    Place {
                        x: root.pad
                        y: root.pad - 2
                        width: parent.width / 2
                    }

                    Reading {
                        id: degrees

                        x: root.pad - 2
                        y: root.pad + 16
                        size: root.scaled(56)
                        text: `${WeatherService.temperature}°`
                        color: root.ink.text
                    }

                    Column {
                        x: degrees.x + degrees.width + 12
                        anchors.verticalCenter: degrees.verticalCenter
                        width: art.x - x - 6

                        Words {
                            width: parent.width
                            text: WeatherService.description
                            font.weight: Font.DemiBold
                            color: root.ink.text
                        }

                        Words {
                            width: parent.width
                            text: root.range
                            color: root.ink.muted
                        }
                    }

                    Icon {
                        id: art

                        x: parent.width - width - 14
                        y: 12
                        name: WeatherService.glyph
                        size: root.scaled(62)
                        active: true
                        color: root.shade(WeatherService.glyph)
                    }

                    Hours {
                        x: root.pad - 6
                        y: parent.height - height - root.pad + 2
                        width: parent.width - 2 * x
                        height: root.scaled(68)
                    }
                }
            }

            Facts {
                visible: root.large
                x: root.pad
                y: root.side + 12
                width: parent.width - 2 * root.pad
                columns: 3
            }

            Rectangle {
                visible: root.large || root.band
                x: root.band ? root.side * 1.1 + 6 : root.pad - 4
                y: root.band ? 14 : root.side + 66
                width: parent.width - x - 14
                height: parent.height - y - 14
                radius: Theme.radiusMedium
                color: root.ink.raised

                Hours {
                    anchors.fill: parent
                    anchors.margins: root.band ? root.pad : 14
                }
            }
        }
    }

    // ── CURVE ───────────────────────────────────────────────────────────────

    Component {
        id: curve

        Item {
            Bleed {
                visible: root.wide || root.large

                Line {
                    y: root.large ? root.side - 10 : parent.height * 0.36
                    width: parent.width
                    height: parent.height - y
                }
            }

            ClippingRectangle {
                visible: root.band
                x: root.side * 1.1 + 6
                y: 14
                width: parent.width - x - 14
                height: parent.height - 28
                radius: Theme.radiusMedium
                color: root.ink.raised

                Line {
                    anchors.fill: parent
                    anchors.topMargin: 8
                }
            }

            Bleed {
                visible: root.small

                Sparkline {
                    readonly property var row: [WeatherService.temperature].concat(root.ahead.map(hour => hour.temperature))
                    readonly property real least: Math.min(...row) - 3

                    y: parent.height - height
                    width: parent.width
                    height: parent.height * 0.4
                    filled: true
                    values: row.map(value => value - least)
                    maximum: Math.max(4, Math.max(...row) - least)
                }
            }

            Today {
                visible: root.small || root.large || root.band
                width: root.band ? root.side * 1.1 : parent.width
                height: root.side
                described: !root.small
            }

            Loader {
                anchors.fill: parent
                active: root.wide
                sourceComponent: Item {
                    Icon {
                        id: mark

                        x: root.pad - 2
                        y: root.pad - 4
                        name: WeatherService.glyph
                        size: root.scaled(38)
                        active: true
                        color: root.shade(WeatherService.glyph)
                    }

                    Column {
                        x: mark.x + mark.width + 12
                        anchors.verticalCenter: mark.verticalCenter

                        Words {
                            text: WeatherService.place
                            font.weight: Font.DemiBold
                            color: root.ink.text
                        }

                        Words {
                            text: WeatherService.description
                            color: root.ink.muted
                        }
                    }

                    Words {
                        x: parent.width - width - root.pad
                        anchors.verticalCenter: mark.verticalCenter
                        text: root.range
                        color: root.ink.muted
                    }
                }
            }
        }
    }
}
