// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M A R K E T S   M O D U L E                                            │
// │   a watchlist · the first pair charted, the rest under it                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// The first pair's price and change on the chip; the detail charts it and
// lists the others with a line each, and says the reading's age once it is an
// old one.
Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    Component.onCompleted: MarketsService.subscribe()
    Component.onDestruction: MarketsService.release()

    readonly property var lead: MarketsService.lead

    ModuleCard {
        id: card

        reading: false

        Rise {
            order: 1
            width: parent.width
            height: Theme.cardReading

            Card {
                width: parent.width
                height: parent.height
                padding: 0

                Sparkline {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 14
                    height: 52
                    values: MarketsService.shape(root.lead)
                    stroke: MarketsService.tint(root.lead)
                    thickness: 2
                }

                Icon {
                    id: symbol

                    x: Theme.rowPadding
                    y: 14
                    name: MarketsService.glyph(root.lead)
                    size: Theme.iconLarge
                    active: true
                    color: MarketsService.tint(root.lead)
                }

                Text {
                    anchors.left: symbol.right
                    anchors.leftMargin: 8
                    anchors.verticalCenter: symbol.verticalCenter
                    textFormat: Text.PlainText
                    text: root.lead ? `${root.lead.name} · ${root.lead.base}/${root.lead.quote}`
                        : MarketsService.pairs.length === 0 ? Tr.t("Nothing on the list") : Tr.t("No prices")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.rowPadding
                    anchors.verticalCenter: symbol.verticalCenter
                    // Old prices say so in place of the span.
                    textFormat: Text.PlainText
                    text: MarketsService.age !== "" ? MarketsService.age : root.lead?.span ?? ""
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textFaint
                }

                Text {
                    id: price

                    x: Theme.rowPadding
                    y: 38
                    textFormat: Text.PlainText
                    text: root.lead ? MarketsService.price(root.lead) : "—"
                    font.family: Theme.fontDisplay
                    font.pixelSize: Theme.fontSizeFigure
                    font.weight: Font.DemiBold
                    font.features: ({ "tnum": 1 })
                    color: Theme.text
                }

                Text {
                    anchors.left: price.right
                    anchors.leftMargin: 12
                    anchors.baseline: price.baseline
                    textFormat: Text.PlainText
                    text: root.lead ? MarketsService.change(root.lead) : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeRegular
                    font.weight: Font.DemiBold
                    font.features: ({ "tnum": 1 })
                    color: MarketsService.tint(root.lead)
                }
            }
        }

        CardRows {
            order: 2
            visible: MarketsService.others.length > 0

            Repeater {
                model: ScriptModel {
                    values: MarketsService.others
                }

                JoinedRow {
                    id: line

                    required property var modelData

                    width: parent.width
                    interactive: false
                    icon: MarketsService.glyph(line.modelData)
                    title: line.modelData.kind === "currency"
                        ? `${line.modelData.base}/${line.modelData.quote}` : line.modelData.name

                    Sparkline {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 96
                        height: 22
                        values: MarketsService.shape(line.modelData)
                        stroke: MarketsService.tint(line.modelData)
                        showDot: false
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 84
                        horizontalAlignment: Text.AlignRight
                        textFormat: Text.PlainText
                        text: MarketsService.price(line.modelData)
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeRegular
                        font.weight: Font.DemiBold
                        font.features: ({ "tnum": 1 })
                        color: Theme.text
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 62
                        horizontalAlignment: Text.AlignRight
                        textFormat: Text.PlainText
                        text: MarketsService.change(line.modelData)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.features: ({ "tnum": 1 })
                        color: MarketsService.tint(line.modelData)
                    }
                }
            }
        }
    }
}
