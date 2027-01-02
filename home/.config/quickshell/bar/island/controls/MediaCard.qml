// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M E D I A   C A R D                                                    │
// │   the player, with room for artwork and transport                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../../../theme"
import "../../../services"
import "../../../components"

Card {
    id: root

    // The cover opens the player's panel; the buttons stay the player's.
    signal panelRequested(string panel)

    Presence { service: MediaService }

    Text {
        anchors.centerIn: parent
        visible: !MediaService.available
        text: Tr.t("Nothing playing")
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.textMuted
    }

    // The cover takes the card's height, up to a square that leaves the words
    // and the transport their room.
    CoverArt {
        id: cover

        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(parent.height, parent.width * 0.4)
        height: width
        visible: MediaService.available

        HoverHandler { cursorShape: Qt.PointingHandCursor }

        TapHandler {
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: root.panelRequested("media")
        }
    }

    ColumnLayout {
        anchors.left: cover.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: cover.height
        visible: MediaService.available
        spacing: 2

        Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: MediaService.title
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: MediaService.artist
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            // The icon, not its hover ground, lines up with the words.
            Layout.leftMargin: -(Theme.controlSmall - Theme.iconSmall) / 2
            Layout.fillWidth: true
            spacing: 4

            IconButton {
                icon: "prev"
                available: MediaService.canPrevious
                onClicked: MediaService.previous()
            }

            IconButton {
                icon: MediaService.playing ? "pause" : "play"
                iconSize: Theme.iconMedium
                onClicked: MediaService.toggle()
            }

            IconButton {
                icon: "next"
                available: MediaService.canNext
                onClicked: MediaService.next()
            }

            Item { Layout.fillWidth: true }

            // On to the next player, with more than one around.
            IconButton {
                visible: MediaService.several
                icon: "swap"
                onClicked: MediaService.cycle()
            }
        }

        // Only when the track has a length.
        RowLayout {
            Layout.fillWidth: true
            visible: MediaService.seekable
            spacing: 8

            Text {
                textFormat: Text.PlainText
                text: root.clock(MediaService.position)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabel
                font.features: ({ "tnum": 1 })
                color: Theme.textMuted
            }

            UsageBar {
                Layout.fillWidth: true
                progress: MediaService.progress
                fillColor: Theme.indicator
            }

            Text {
                textFormat: Text.PlainText
                text: root.clock(MediaService.length)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabel
                font.features: ({ "tnum": 1 })
                color: Theme.textMuted
            }
        }
    }

    function clock(seconds: real): string {
        const total = Math.max(0, Math.floor(seconds))
        const minutes = Math.floor(total / 60)
        const remainder = total % 60
        return `${minutes}:${remainder < 10 ? "0" : ""}${remainder}`
    }
}
