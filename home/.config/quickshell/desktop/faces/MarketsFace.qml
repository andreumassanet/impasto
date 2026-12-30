// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M A R K E T S   F A C E                                                │
// │   the prices you follow · the first one's chart, or all of them          │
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

    readonly property var lead: MarketsService.lead
    // A list of one is that one's chart.
    readonly property bool listed: root.variant === "list" && MarketsService.items.length > 1

    title: !root.lead ? "" : root.listed ? Tr.t("Markets") : root.small ? root.lead.base
        : `${root.lead.base}/${root.lead.quote}`
    icon: root.listed ? "chart" : MarketsService.glyph(root.lead)
    aside: !root.lead ? "" : root.listed || !root.small ? root.lead.period : ""

    Loader {
        anchors.fill: parent
        sourceComponent: !root.lead ? none : root.listed ? list : chart
    }

    Component {
        id: none

        Empty {
            ink: root.ink
            icon: "chart"
            title: Tr.t("Markets")
            note: MarketsService.pairs.length === 0 ? Tr.t("nothing on the list") : Tr.t("no prices")
        }
    }

    component Change: Rectangle {
        id: change

        property var item: null

        readonly property color tint: MarketsService.tint(change.item)

        width: amount.width + 34
        height: 24
        radius: 12
        color: Qt.alpha(change.tint, 0.18)

        Icon {
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            name: MarketsService.rising(change.item) ? "trendup" : "trenddown"
            size: Theme.iconSmall
            color: change.tint
        }

        Words {
            id: amount

            x: 27
            anchors.verticalCenter: parent.verticalCenter
            // The arrow beside it is drawn.
            text: MarketsService.change(change.item).slice(1)
            font.pixelSize: Theme.fontSizeLabel
            font.weight: Font.DemiBold
            color: change.tint
        }
    }

    component Quote: Item {
        id: quote

        required property var modelData
        // The slope, where there is room between the name and the price.
        property bool drawn: false

        Rectangle {
            id: disc

            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(36, parent.height - 2)
            height: width
            radius: width / 2
            color: root.ink.raised

            Icon {
                anchors.centerIn: parent
                name: MarketsService.glyph(quote.modelData)
                size: Math.round(parent.width * 0.56)
                active: true
                color: root.ink.text
            }
        }

        Words {
            x: disc.width + 10
            anchors.verticalCenter: parent.verticalCenter
            text: quote.modelData.base
            font.weight: Font.DemiBold
            color: root.ink.text
        }

        Sparkline {
            visible: quote.drawn
            x: disc.width + 74
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - x - 104)
            height: Math.min(28, parent.height - 8)
            values: MarketsService.shape(quote.modelData)
            stroke: MarketsService.tint(quote.modelData)
        }

        Column {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            Words {
                anchors.right: parent.right
                text: root.small ? MarketsService.short(quote.modelData) : MarketsService.price(quote.modelData)
                font.weight: Font.DemiBold
                color: root.ink.text
            }

            Words {
                anchors.right: parent.right
                text: MarketsService.change(quote.modelData)
                font.pixelSize: Theme.fontSizeLabel
                color: MarketsService.tint(quote.modelData)
            }
        }
    }

    Component {
        id: chart

        Item {
            id: board

            readonly property real tall: root.large && MarketsService.others.length > 0
                ? parent.height - MarketsService.others.length * 46 - 20 : parent.height
            readonly property bool sided: root.band && MarketsService.others.length > 0

            Bleed {
                Sparkline {
                    y: board.tall - height
                    width: board.sided ? parent.width * 0.62 : parent.width
                    height: board.tall * (!root.large ? 0.46 : board.tall === parent.height ? 0.66 : 0.42)
                    filled: true
                    showDot: false
                    values: MarketsService.shape(root.lead)
                    maximum: 1.08
                    stroke: MarketsService.tint(root.lead)
                }
            }

            Reading {
                id: price

                x: root.pad - 1
                y: root.body - 6
                width: Math.min(implicitWidth, root.width - 2 * root.pad)
                size: root.scaled(root.small ? 34 : 46)
                text: root.small ? MarketsService.short(root.lead) : MarketsService.price(root.lead)
                color: root.ink.text
            }

            Change {
                item: root.lead
                x: root.small ? root.pad : price.x + price.width + 12
                y: root.small ? price.y + price.height + 2 : price.y + (price.height - height) / 2
            }

            Rectangle {
                visible: board.sided
                x: parent.width * 0.62 + 10
                y: 14
                width: parent.width - x - 14
                height: parent.height - 28
                radius: Theme.radiusMedium
                color: root.ink.raised
            }

            Column {
                visible: root.large || board.sided
                x: root.large ? root.pad : parent.width * 0.62 + 24
                y: root.large ? board.tall + 6 : 20
                width: parent.width - x - (root.large ? root.pad : 28)

                Repeater {
                    model: root.large ? MarketsService.others : board.sided ? MarketsService.others.slice(0, 4) : []

                    Quote {
                        width: parent.width
                        height: root.large ? 46 : (root.height - 40) / Math.min(4, MarketsService.others.length)
                        drawn: root.large
                    }
                }
            }
        }
    }

    Component {
        id: list

        Item {
            Grid {
                id: quotes

                readonly property var shown: MarketsService.items.slice(0, root.small ? 3 : root.band ? 6 : root.large ? 7 : 3)
                readonly property int lines: Math.ceil(quotes.shown.length / quotes.columns)

                x: root.pad
                y: root.body + 2
                width: parent.width - 2 * root.pad
                columns: root.band && quotes.shown.length > 3 ? 2 : 1
                columnSpacing: 36

                Repeater {
                    model: quotes.shown

                    Quote {
                        width: (quotes.width - (quotes.columns - 1) * quotes.columnSpacing) / quotes.columns
                        height: Math.min(84, (root.height - quotes.y - root.pad + 6) / Math.max(root.small ? 3 : 2, quotes.lines))
                        drawn: !root.small
                    }
                }
            }
        }
    }
}
