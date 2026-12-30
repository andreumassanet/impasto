// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   M E D I A                                                    │
// │   what is playing, on the lock · the cover, and the lyrics beside it     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

import "../theme"
import "../services"
import "../components"

// The player as the lock draws it: the cover large with the track, the
// progress and the transport under it, and — when the lyrics are asked for
// and known — the lyrics beside it, the line being sung lit and held level
// with the cover's middle. Type on the blur, shadowed like the clock, and no
// capsule: it is the lock's own page, not a panel opened on it.
Item {
    id: root

    // Whether the lyrics are wanted here; they show once they are known.
    property bool lyrics: false

    readonly property bool lined: root.lyrics && LyricsService.available
        && !LyricsService.instrumental
    readonly property int coverSize: 220
    readonly property int sheetWidth: 500
    readonly property int gap: 56
    readonly property int controlSize: 48

    implicitWidth: root.lined ? root.coverSize + root.gap + root.sheetWidth : root.coverSize
    implicitHeight: player.implicitHeight

    Behavior on implicitWidth { Move {} }

    // Whether this holds the lyrics: a bound value also reports its change
    // while the item is being built.
    property bool reading: false

    function follow(wanted: bool): void {
        if (root.reading === wanted)
            return
        root.reading = wanted
        if (wanted)
            LyricsService.subscribe()
        else
            LyricsService.release()
    }

    Component.onCompleted: {
        MediaService.subscribe()
        root.follow(root.lyrics)
    }
    Component.onDestruction: {
        MediaService.release()
        root.follow(false)
    }
    onLyricsChanged: root.follow(root.lyrics)

    function clock(seconds: real): string {
        const total = Math.max(0, Math.floor(seconds))
        const minutes = Math.floor(total / 60)
        const rest = total % 60
        return `${minutes}:${rest < 10 ? "0" : ""}${rest}`
    }

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 1
        shadowOpacity: 0.45
        shadowVerticalOffset: 3
        shadowColor: Theme.island
    }

    // ── PLAYER ──────────────────────────────────────────────────────────────

    Column {
        id: player

        width: root.coverSize
        spacing: 12

        ClippingRectangle {
            width: root.coverSize
            height: width
            radius: width * Theme.pictureCorner * 0.5
            color: art.status === Image.Ready ? "transparent" : Theme.island

            Image {
                id: art

                anchors.fill: parent
                source: MediaService.artUrl
                visible: status === Image.Ready
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 2 * root.coverSize
                sourceSize.height: 2 * root.coverSize
            }

            Icon {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                name: "music"
                size: Math.round(root.coverSize * 0.36)
                color: Theme.textMuted
            }
        }

        Column {
            width: parent.width
            spacing: 2

            Text {
                width: parent.width
                text: MediaService.title || MediaService.identity
                elide: Text.ElideRight
                horizontalAlignment: root.lined ? Text.AlignLeft : Text.AlignHCenter
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
                color: Theme.text
            }

            Text {
                width: parent.width
                visible: text !== ""
                text: MediaService.artist
                elide: Text.ElideRight
                horizontalAlignment: root.lined ? Text.AlignLeft : Text.AlignHCenter
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                color: Theme.text
                opacity: 0.7
            }
        }

        Item {
            width: parent.width
            height: 22
            visible: MediaService.seekable

            UsageBar {
                width: parent.width
                anchors.top: parent.top
                implicitHeight: 4
                progress: MediaService.progress
                fillColor: Theme.text
                trackColor: Qt.rgba(1, 1, 1, 0.25)
            }

            Text {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                text: root.clock(MediaService.position)
                font.family: Theme.fontFamily
                font.features: ({ "tnum": 1 })
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.text
                opacity: 0.7
            }

            Text {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                text: root.clock(MediaService.length)
                font.family: Theme.fontFamily
                font.features: ({ "tnum": 1 })
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.text
                opacity: 0.7
            }
        }

        // Pressed without waking the lock: the music is what is being
        // reached for, not the password.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12

            Control {
                name: "prev"
                available: MediaService.canPrevious
                onPressed: MediaService.previous()
            }

            // White, and squarer while it plays.
            Control {
                name: MediaService.playing ? "pause" : "play"
                available: MediaService.canToggle
                on: true
                squared: MediaService.playing
                onPressed: MediaService.toggle()
            }

            Control {
                name: "next"
                available: MediaService.canNext
                onPressed: MediaService.next()
            }
        }
    }

    // Round, on a veil: over the blur an opaque fill reads as a hole.
    component Control: Item {
        id: control

        property string name: ""
        property bool available: true
        property bool on: false
        property bool squared: false

        signal pressed()

        width: root.controlSize
        height: root.controlSize
        opacity: control.available ? 1 : Theme.disabled

        Rectangle {
            anchors.fill: parent
            // The way from round to square, so that being given a size moves nothing.
            property real squared: control.squared ? 1 : 0

            radius: height / 2 + (Math.round(height * 0.32) - height / 2) * squared
            color: control.on ? Theme.text
                : press.containsMouse ? Theme.veilRaisedOf("glass") : Theme.veilHoverOf("glass")
            scale: press.pressed ? Theme.pressed : 1

            Behavior on squared { Move {} }
            Behavior on scale { Move { duration: Theme.durationMedium } }
            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

            Icon {
                anchors.centerIn: parent
                name: control.name
                size: Theme.iconLarge
                color: control.on ? Theme.island : Theme.text
            }
        }

        MouseArea {
            id: press

            anchors.fill: parent
            enabled: control.available
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: control.pressed()
        }
    }

    // ── LYRICS ──────────────────────────────────────────────────────────────

    Item {
        id: sheet

        x: root.coverSize + root.gap
        width: root.sheetWidth
        height: player.height
        visible: opacity > 0
        opacity: root.lined ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.durationMorph; easing.type: Theme.easing }
        }

        ListView {
            id: lines

            anchors.fill: parent
            model: root.lined ? LyricsService.lines : []
            spacing: 12
            interactive: !LyricsService.synced
            currentIndex: LyricsService.synced ? LyricsService.current : -1
            highlightRangeMode: LyricsService.synced ? ListView.StrictlyEnforceRange : ListView.NoHighlightRange
            // Level with the middle of the cover.
            preferredHighlightBegin: root.coverSize / 2 - 17
            preferredHighlightEnd: root.coverSize / 2 + 17
            highlightMoveDuration: Theme.durationMorph
            header: Item { width: 1; height: LyricsService.synced ? 0 : root.coverSize / 3 }
            footer: Item { width: 1; height: lines.height }

            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: fade
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }

            delegate: Text {
                id: verse

                required property var modelData
                required property int index

                readonly property int away: LyricsService.current < 0
                    ? (LyricsService.synced ? verse.index + 1 : 1)
                    : Math.abs(verse.index - LyricsService.current)

                width: lines.width
                text: verse.modelData.text !== "" ? verse.modelData.text : "♪"
                wrapMode: Text.Wrap
                font.family: Theme.fontDisplay
                font.pixelSize: 26
                font.weight: Font.Bold
                color: Theme.text
                opacity: verse.away === 0 ? 1 : Math.max(0.18, 0.45 - 0.09 * (verse.away - 1))

                Behavior on opacity {
                    NumberAnimation { duration: Theme.durationMorph; easing.type: Theme.easing }
                }
            }
        }

        Rectangle {
            id: fade

            anchors.fill: lines
            visible: false
            layer.enabled: true
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.2; color: "white" }
                GradientStop { position: 0.8; color: "white" }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }
}
