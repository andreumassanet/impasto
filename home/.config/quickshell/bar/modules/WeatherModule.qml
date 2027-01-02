// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W E A T H E R   M O D U L E                                            │
// │   weather · condition icon, hourly forecast when open                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// Condition and temperature on the chip; the detail adds the location,
// feels-like and the next hours, and the reading's age once it is an old one.
Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    Component.onCompleted: WeatherService.subscribe()
    Component.onDestruction: WeatherService.release()

    readonly property var hoursAhead: {
        const hour = WeatherService.clock.date.getHours()
        return (WeatherService.hourly ?? [])
            .filter(block => block.tomorrow || block.hour > hour)
            .slice(0, 6)
    }

    ModuleCard {
        id: card

        figure: `${WeatherService.temperature}°`
        title: WeatherService.description !== "" ? WeatherService.description : WeatherService.place
        subtitle: [card.sentence(Tr.t("feels %1°").arg(WeatherService.feelsLike)),
                   WeatherService.description !== "" ? WeatherService.place : "",
                   WeatherService.age].filter(part => part !== "").join(" · ")

        mark: WeatherArt {
            size: 84
            name: WeatherService.icon !== "" ? WeatherService.icon : "overcast"
        }

        Rise {
            order: 1
            visible: root.hoursAhead.length > 0
            width: parent.width
            height: Theme.cardStrip

            Card {
                width: parent.width
                height: parent.height
                padding: 0

                Row {
                    anchors.fill: parent
                    anchors.margins: 8

                    Repeater {
                        model: ScriptModel {
                            values: root.hoursAhead
                        }

                        Column {
                            id: block

                            required property var modelData

                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width / Math.max(1, root.hoursAhead.length)
                            spacing: 8

                            // Tomorrow's hours are fainter.
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                textFormat: Text.PlainText
                                text: `${`${block.modelData.hour}`.padStart(2, "0")}:00`
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                font.features: ({ "tnum": 1 })
                                color: block.modelData.tomorrow ? Theme.textFaint : Theme.textMuted
                            }

                            Item {
                                width: parent.width
                                height: Theme.iconHuge

                                WeatherArt {
                                    size: Theme.iconHuge
                                    name: block.modelData.icon ?? "overcast"
                                }
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                textFormat: Text.PlainText
                                text: `${block.modelData.temperature}°`
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeRegular
                                font.weight: Font.DemiBold
                                font.features: ({ "tnum": 1 })
                                color: Theme.text
                            }
                        }
                    }
                }
            }
        }
    }
}
