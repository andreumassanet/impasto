// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M E D I A   F A C E                                                    │
// │   what is playing · its cover, or a record of it                         │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Cover: the picture to the edge, with the words and the buttons over its
// foot. Vinyl: the record, and the words beside or under it.
WidgetFace {
    id: root

    readonly property string track: MediaService.title !== "" ? MediaService.title : MediaService.identity
    readonly property string by: MediaService.artist !== "" ? MediaService.artist
        : MediaService.playing ? Tr.t("Playing") : Tr.t("Paused")

    Loader {
        anchors.fill: parent
        sourceComponent: !MediaService.available ? idle : root.variant === "vinyl" ? vinyl : cover
    }

    Component {
        id: idle

        Empty {
            ink: root.ink
            icon: "music"
            title: Tr.t("Nothing playing")
            note: Tr.t("What you play shows here")
        }
    }

    component Names: Column {
        id: names

        property bool onPicture: false

        spacing: 1

        Words {
            width: parent.width
            text: root.track
            font.pixelSize: root.small ? Theme.fontSizeMedium : Theme.fontSizeLarge
            font.weight: Font.DemiBold
            color: names.onPicture ? Theme.scrimText : root.ink.text
        }

        Words {
            width: parent.width
            text: root.by
            color: names.onPicture ? Qt.alpha(Theme.scrimText, 0.78) : root.ink.muted
        }
    }

    Component {
        id: cover

        Item {
            Bleed {
                Image {
                    id: art

                    readonly property bool shown: String(source) !== "" && status === Image.Ready

                    anchors.fill: parent
                    source: MediaService.artUrl
                    visible: shown
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(900, 900)
                }

                Icon {
                    visible: !art.shown
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: (parent.height - foot.height - root.pad - height) / 2
                    name: "music"
                    size: root.scaled(root.large ? 120 : 64)
                    active: true
                    color: root.ink.accent
                }

                Rectangle {
                    anchors.fill: parent
                    visible: art.shown
                    gradient: Gradient {
                        GradientStop { position: root.large ? 0.45 : 0.2; color: Qt.alpha(Theme.scrim, 0) }
                        GradientStop { position: 1; color: Qt.alpha(Theme.island, 0.9) }
                    }
                }
            }

            Item {
                id: foot

                x: root.pad
                y: parent.height - height - root.pad + 2
                width: parent.width - 2 * root.pad
                height: buttons.height + (line.visible ? line.height + 14 : 0)

                Names {
                    onPicture: art.shown
                    anchors.verticalCenter: buttons.verticalCenter
                    width: parent.width - buttons.width - 10
                }

                Loader {
                    id: buttons

                    anchors.right: parent.right
                    sourceComponent: root.small ? one : all
                }

                Component {
                    id: one
                    PlayButton { ink: root.ink; width: 40 }
                }

                Component {
                    id: all
                    Transport { ink: root.ink; color: art.shown ? Theme.scrimText : root.ink.text }
                }

                Loader {
                    id: line

                    anchors.bottom: parent.bottom
                    width: parent.width
                    active: root.large
                    visible: active
                    sourceComponent: TrackLine {
                        ink: root.ink
                        color: Theme.scrimText
                        track: Qt.alpha(Theme.scrimText, 0.3)
                        faint: Qt.alpha(Theme.scrimText, 0.7)
                    }
                }
            }
        }
    }

    Component {
        id: vinyl

        Item {
            id: player

            Vinyl {
                id: record

                ink: root.ink
                x: root.large ? (parent.width - width) / 2 : 16
                y: root.large ? root.pad : 16
                width: root.large ? parent.height - 2 * root.pad - 102 : root.side - 32
            }

            // Set into the record's edge.
            Rectangle {
                visible: root.small
                x: parent.width - width - 10
                y: parent.height - height - 10
                width: 52
                height: width
                radius: width / 2
                color: root.ink.ground

                PlayButton {
                    anchors.centerIn: parent
                    ink: root.ink
                }
            }

            Loader {
                active: root.wide
                x: root.side + 6
                width: parent.width - x - root.pad
                height: parent.height
                sourceComponent: Item {
                    Names {
                        y: root.scaled(28)
                        width: parent.width
                    }

                    TrackLine {
                        y: root.scaled(90)
                        width: parent.width
                        ink: root.ink
                    }

                    Transport {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: root.scaled(132)
                        spacing: 14
                        ink: root.ink
                    }
                }
            }

            Loader {
                active: root.large
                x: root.pad
                y: record.y + record.height + 14
                width: parent.width - 2 * root.pad
                sourceComponent: Item {
                    Names {
                        width: parent.width - turn.width - 12
                        anchors.verticalCenter: turn.verticalCenter
                    }

                    Transport {
                        id: turn

                        anchors.right: parent.right
                        ink: root.ink
                    }

                    TrackLine {
                        y: 66
                        width: parent.width
                        ink: root.ink
                    }
                }
            }
        }
    }
}
