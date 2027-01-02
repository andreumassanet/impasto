// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M E D I A   P A N E L                                                  │
// │   the player in the island · cover, track, controls and lyrics           │
// │                                                                          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// What the media piece opens, in two columns. The cover, in the shape the
// shell uses (`mediaCover`) and turning with the music when round, beside the
// track, over a seek bar, the controls and a switcher when more than one
// player is around; and the lyrics, the line being sung large.
// Space plays or pauses, Left and Right seek by 5 seconds.
FocusScope {
    id: root

    signal closed()

    Component.onCompleted: {
        root.forceActiveFocus()
        MediaService.subscribe()
        LyricsService.subscribe()
    }
    Component.onDestruction: {
        MediaService.release()
        LyricsService.release()
        // A player picked here is picked for as long as the panel is open.
        MediaService.choose(null)
    }

    Keys.onSpacePressed: MediaService.toggle()
    Keys.onLeftPressed: MediaService.seek((MediaService.position - 5) / Math.max(1, MediaService.length))
    Keys.onRightPressed: MediaService.seek((MediaService.position + 5) / Math.max(1, MediaService.length))

    function clock(seconds: real): string {
        const whole = Math.max(0, Math.floor(seconds))
        return `${Math.floor(whole / 60)}:${String(whole % 60).padStart(2, "0")}`
    }

    PanelEmpty {
        anchors.fill: parent
        visible: !MediaService.available
        icon: "music"
        text: Tr.t("Nothing is playing")
    }

    RowLayout {
        anchors.fill: parent
        visible: MediaService.available
        spacing: 2 * Theme.panelPadding

        ColumnLayout {
            Layout.preferredWidth: 372
            Layout.maximumWidth: 372
            Layout.fillWidth: false
            Layout.fillHeight: true
            spacing: 0

            // The cover, in the shape the shell uses, and what it is.
            Rise {
                implicitWidth: 0
                implicitHeight: 0
                order: 0
                Layout.fillWidth: true
                Layout.preferredHeight: 150

                CoverArt {
                    id: cover

                    width: 150
                    height: 150
                    spin: true
                    cornerScale: 0.6
                    // The island animates the panel's size; one decode serves all of it.
                    sourceEdge: 384
                }

                Column {
                    anchors.left: cover.right
                    anchors.leftMargin: 18
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Text {
                        width: parent.width
                        textFormat: Text.PlainText
                        text: MediaService.title
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        font.family: Theme.fontDisplay
                        font.pixelSize: Theme.fontSizeTitle - 4
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }

                    Text {
                        width: parent.width
                        textFormat: Text.PlainText
                        text: [MediaService.artist, MediaService.album].filter(part => part !== "").join(" · ")
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textMuted
                    }
                }
            }

            Item { Layout.fillHeight: true }

            // The seek bar; a stream without a length has nothing to seek.
            Rise {
                implicitWidth: 0
                implicitHeight: 0
                order: 1
                visible: MediaService.seekable
                Layout.fillWidth: true
                Layout.preferredHeight: 34

                Rectangle {
                    y: 4
                    width: parent.width
                    height: 8
                    radius: height / 2
                    color: Theme.surfaceHoverIn(QsWindow.window)

                    Rectangle {
                        width: Math.max(height, parent.width * MediaService.progress)
                        height: parent.height
                        radius: height / 2
                        color: Theme.accentFill
                    }
                }

                Text {
                    anchors.bottom: parent.bottom
                    textFormat: Text.PlainText
                    text: root.clock(MediaService.position)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    font.features: ({ "tnum": 1 })
                    color: Theme.textMuted
                }

                Text {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    textFormat: Text.PlainText
                    text: root.clock(MediaService.length)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    font.features: ({ "tnum": 1 })
                    color: Theme.textMuted
                }

                MouseArea {
                    width: parent.width
                    height: 18
                    enabled: MediaService.canSeek
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: mouse => MediaService.seek(mouse.x / width)
                    onPositionChanged: mouse => {
                        if (pressed)
                            MediaService.seek(Math.max(0, Math.min(1, mouse.x / width)))
                    }
                }
            }

            Rise {
                implicitWidth: 0
                implicitHeight: 0
                order: 2
                Layout.fillWidth: true
                Layout.preferredHeight: 56
                Layout.topMargin: 4

                Row {
                    anchors.centerIn: parent
                    spacing: Theme.panelGap

                    RoundButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 44
                        icon: "prev"
                        available: MediaService.canPrevious
                        onClicked: MediaService.previous()
                    }

                    // Round at rest, squarer while playing.
                    RoundButton {
                        size: 56
                        icon: MediaService.playing ? "pause" : "play"
                        active: MediaService.playing
                        onClicked: MediaService.toggle()
                    }

                    RoundButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 44
                        icon: "next"
                        available: MediaService.canNext
                        onClicked: MediaService.next()
                    }
                }
            }

            // The player switcher, with more than one player around.
            Item {
                visible: MediaService.players.length > 1
                Layout.fillHeight: true
            }

            SegmentedControl {
                Layout.fillWidth: true
                visible: MediaService.players.length > 1
                stretch: true
                onCard: false
                options: MediaService.players.map((player, index) =>
                    ({ id: String(index), label: player.identity || Tr.t("Player") }))
                current: String(MediaService.players.indexOf(MediaService.active))
                onSelected: id => MediaService.choose(MediaService.players[parseInt(id)])
            }

            Item {
                visible: MediaService.players.length < 2
                Layout.fillHeight: true
            }
        }

        // The lyrics: timed, the line being sung large and its neighbours
        // dimmed; untimed, as plain text; otherwise what is the matter.
        Item {
            id: words

            readonly property bool timed: LyricsService.available && LyricsService.synced

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Text {
                anchors.centerIn: parent
                width: parent.width
                visible: !words.timed
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: LyricsService.available && !LyricsService.instrumental
                    ? LyricsService.lines.slice(0, 10).map(line => line.text).join("\n")
                    : Tr.t(LyricsService.status !== "" ? LyricsService.status : "No lyrics")
                font.family: Theme.fontFamily
                font.pixelSize: LyricsService.available && !LyricsService.instrumental
                    ? Theme.fontSizeSmall : Theme.fontSizeRegular
                color: Theme.textMuted
            }

            ListView {
                anchors.fill: parent
                visible: words.timed
                model: words.timed ? LyricsService.lines : []
                currentIndex: Math.max(0, LyricsService.current)
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: height / 2 - 20
                preferredHighlightEnd: height / 2 + 20
                highlightMoveDuration: Theme.durationMorph
                interactive: false
                spacing: 10

                delegate: Text {
                    required property var modelData
                    required property int index
                    readonly property bool current: index === LyricsService.current

                    width: ListView.view.width
                    wrapMode: Text.WordWrap
                    textFormat: Text.PlainText
                    text: modelData.text || "♪"
                    font.family: Theme.fontFamily
                    font.pixelSize: current ? Theme.fontSizeLarge : Theme.fontSizeRegular
                    font.weight: current ? Font.DemiBold : Font.Medium
                    color: current ? Theme.text : Theme.textMuted
                    opacity: current ? 1 : Math.max(0.25, 1 - Math.abs(index - LyricsService.current) * 0.2)

                    Behavior on font.pixelSize { Fade {} }
                    Behavior on opacity { Fade {} }
                }
            }
        }
    }
}
