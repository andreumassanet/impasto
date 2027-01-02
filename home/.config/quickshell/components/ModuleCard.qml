// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M O D U L E   C A R D                                                  │
// │   a module's detail · its heading on a mark, then its rows               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// Every module's detail: the reading on a card of its own, then its rows
// (`CardRows`, `CardHeading`) as children. With a `mark`, a gauge or a
// picture, the card holds it beside the figure; without one (`reading` off)
// the detail is a list. It never says its module's name: a `title` over it is
// a count or a state, with buttons (`actions`) at the end, and a list with
// neither starts at the top.
// The height is declared in `ModuleService.openSize`.
Column {
    id: root

    property bool reading: true
    property alias mark: markSlot.data
    property string title: ""
    property string subtitle: ""
    property color subtitleColor: Theme.textMuted
    // The one number the card is about.
    property string figure: ""
    property color figureColor: Theme.text
    property alias actions: actionRow.data
    // Sentences are put together from lower-case parts.
    function sentence(text: string): string {
        return text.charAt(0).toUpperCase() + text.slice(1)
    }

    readonly property int inset: (Theme.cardReading - Theme.cardGauge) / 2

    default property alias rows: body.data

    anchors.fill: parent
    spacing: Theme.panelGap

    // ── READING ─────────────────────────────────────────────────────────────

    Rise {
        visible: root.reading
        width: root.width
        height: Theme.cardReading

        Card {
            width: root.width
            height: parent.height
            padding: 0

            Item {
                id: markSlot

                x: root.inset
                y: root.inset
                width: Theme.cardGauge
                height: Theme.cardGauge
            }

            Column {
                anchors.left: markSlot.right
                anchors.leftMargin: root.inset + 4
                anchors.right: parent.right
                anchors.rightMargin: root.inset
                y: (Theme.cardReading - height) / 2
                spacing: 2

                Text {
                    width: parent.width
                    visible: root.figure !== ""
                    textFormat: Text.PlainText
                    text: root.figure
                    elide: Text.ElideRight
                    font.family: Theme.fontDisplay
                    font.pixelSize: Theme.fontSizeFigure
                    font.weight: Font.DemiBold
                    // Tabular only for a countdown: large, it opens gaps round
                    // every 1.
                    font.features: root.figure.includes(":") ? ({ "tnum": 1 }) : ({})
                    color: root.figureColor
                }

                Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    text: root.title
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: root.figure !== "" ? Theme.fontSizeRegular : Theme.fontSizeLarge
                    font.weight: root.figure !== "" ? Font.Medium : Font.DemiBold
                    color: Theme.text
                }

                Text {
                    width: parent.width
                    visible: text !== ""
                    textFormat: Text.PlainText
                    text: root.subtitle
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.features: ({ "tnum": 1 })
                    color: root.subtitleColor
                }
            }
        }
    }

    // ── TITLE ───────────────────────────────────────────────────────────────

    Rise {
        visible: !root.reading && (root.title !== "" || actionRow.children.length > 0)
        width: root.width
        height: Theme.panelHeader

        Item {
            width: root.width
            height: Theme.panelHeader

            Text {
                id: heading

                x: 6
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width - x - actionRow.width - Theme.panelGap)
                textFormat: Text.PlainText
                text: root.title
                elide: Text.ElideRight
                font.family: Theme.fontDisplay
                font.pixelSize: Theme.fontSizeTitle
                font.weight: Font.DemiBold
                color: Theme.text
            }

            Text {
                anchors.left: heading.right
                anchors.leftMargin: 10
                anchors.right: actionRow.left
                anchors.rightMargin: actionRow.width > 0 ? 10 : 6
                anchors.baseline: heading.baseline
                textFormat: Text.PlainText
                text: root.subtitle
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.features: ({ "tnum": 1 })
                color: root.subtitleColor
            }

            Row {
                id: actionRow

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
            }
        }
    }

    Column {
        id: body

        width: root.width
        spacing: Theme.panelGap
    }
}
