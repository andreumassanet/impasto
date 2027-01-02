// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   P L A Y E R                                                  │
// │   what is playing · cover, track and transport                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"
import "../services"
import "../components"

// What is playing, on the island at the foot of the lock. Its buttons are
// pressed without waking it: the music is what is being reached for, not the
// password.
Item {
    id: root

    readonly property int inset: 10

    Presence { service: MediaService }

    CoverArt {
        id: cover

        x: root.inset
        anchors.verticalCenter: parent.verticalCenter
        width: root.height - 2 * root.inset
        height: width
        sourceEdge: 128
    }

    Column {
        anchors.left: cover.right
        anchors.leftMargin: 14
        anchors.right: controls.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            textFormat: Text.PlainText
            text: MediaService.title || MediaService.identity
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Text {
            width: parent.width
            visible: text !== ""
            textFormat: Text.PlainText
            text: MediaService.artist
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }
    }

    Row {
        id: controls

        anchors.right: parent.right
        anchors.rightMargin: root.inset + 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        RoundButton {
            icon: "prev"
            quiet: true
            available: MediaService.canPrevious
            onClicked: MediaService.previous()
        }

        RoundButton {
            icon: MediaService.playing ? "pause" : "play"
            ground: Theme.islandSurface
            available: MediaService.canToggle
            onClicked: MediaService.toggle()
        }

        RoundButton {
            icon: "next"
            quiet: true
            available: MediaService.canNext
            onClicked: MediaService.next()
        }
    }
}
