// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M E D I A   T I L E                                                    │
// │   now playing, on its own cover                                          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Widgets

import "../../../theme"
import "../../../services"
import "../../../components"

// The media block one cell wide: the cover fills it, the track and the
// transport lie over a scrim. The wider sizes are `MediaCard`.
ClippingRectangle {
    id: root

    // The cover opens the player; the buttons stay the player's.
    signal panelRequested(string panel)

    // Type over a cover is white whatever the palette is.
    readonly property bool covered: MediaService.available && art.status === Image.Ready
    readonly property color ink: root.covered ? Theme.scrimText : Theme.text

    radius: Theme.radiusMedium
    color: Theme.surfaceIn(QsWindow.window)

    Presence { service: MediaService }

    Image {
        id: art

        anchors.fill: parent
        visible: root.covered
        source: MediaService.artUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 384
        sourceSize.height: 384
    }

    // Two scrims, so a pale cover still leaves the type readable.
    Rectangle {
        anchors.fill: parent
        visible: root.covered
        gradient: Gradient {
            GradientStop { position: 0.1; color: "transparent" }
            GradientStop { position: 0.55; color: Theme.scrim }
            GradientStop { position: 1; color: Theme.scrim }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.covered
        gradient: Gradient {
            GradientStop { position: 0.3; color: "transparent" }
            GradientStop { position: 1; color: Theme.scrim }
        }
    }

    TapHandler {
        enabled: MediaService.available
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: root.panelRequested("media")
    }

    HoverHandler {
        enabled: MediaService.available
        cursorShape: Qt.PointingHandCursor
    }

    // On to the next player, with more than one around.
    IconButton {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 6
        visible: MediaService.several
        quiet: !root.covered
        icon: "swap"
        onClicked: MediaService.cycle()
    }

    Column {
        anchors.centerIn: parent
        visible: !MediaService.available
        spacing: 8

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: "music"
            size: Theme.iconLarge
            color: Theme.textFaint
        }

        Text {
            text: Tr.t("Nothing playing")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.bottomMargin: 8
        visible: MediaService.available
        spacing: 1

        Text {
            width: parent.width
            textFormat: Text.PlainText
            text: MediaService.title
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            font.weight: Font.DemiBold
            color: root.ink
        }

        Text {
            width: parent.width
            textFormat: Text.PlainText
            text: MediaService.artist
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: root.ink
            opacity: 0.8
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            IconButton {
                icon: "prev"
                iconColor: root.ink
                available: MediaService.canPrevious
                onClicked: MediaService.previous()
            }

            IconButton {
                icon: MediaService.playing ? "pause" : "play"
                iconSize: Theme.iconLarge
                iconColor: root.ink
                onClicked: MediaService.toggle()
            }

            IconButton {
                icon: "next"
                iconColor: root.ink
                available: MediaService.canNext
                onClicked: MediaService.next()
            }
        }
    }
}
