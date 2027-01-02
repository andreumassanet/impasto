// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I S L A N D   S C E N E                                                │
// │   the island up close, with what may run beside the time                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"
import "../../bar/modules"

// The island at rest with two of the things the page lets beside the time, so
// a switch shows at once; under the pointer it opens the glance, when it is
// set to. On the notifications part, one arriving.
Item {
    id: root

    property string tab: "island"

    readonly property bool notifying: root.tab === "notifications"
    readonly property bool silent: NotificationService.doNotDisturb
    readonly property bool arrived: root.notifying && !root.silent
    readonly property bool glancing: !root.notifying && SettingsService.islandSummary && hover.hovered

    // Music first, since it is what most often runs; two at most.
    readonly property var beside: ["media", "timer", "privacy", "machine", "workspace"]
        .filter(id => SettingsService.beside(id)).slice(0, 2)
    readonly property int side: root.beside.length > 0 && !root.notifying ? 52 : 0

    readonly property real zoom: 1.3

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Item {
        id: desk

        width: root.width / root.zoom
        height: root.height / root.zoom
        scale: root.zoom
        transformOrigin: Item.TopLeft

        // Taller than the stage, so the windows run off its foot.
        WindowsPreview {
            width: parent.width
            height: parent.height + 60
            reserve: Theme.barReserve
        }

        StageIsland {
            id: island

            restWidth: root.arrived ? 400 : root.glancing ? 340
                : ModuleService.clockCore + 2 * (root.notifying && root.silent ? 40 : root.side)
            restHeight: root.arrived ? 68 : root.glancing ? 84 : Theme.capsuleHeight
            corner: root.arrived || root.glancing ? 26 : Theme.capsuleHeight / 2

            HoverHandler { id: hover }

            // At rest.
            Item {
                anchors.fill: parent
                opacity: root.arrived || root.glancing ? 0 : 1
                visible: opacity > 0

                Behavior on opacity { Fade { duration: Theme.durationFast } }

                ClockModule {
                    anchors.centerIn: parent
                    width: ModuleService.clockCore
                    enabled: false
                }

                Side { at: 0; x: 0 }
                Side { at: 1; x: parent.width - width }

                Icon {
                    visible: root.notifying && root.silent
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    name: "bell"
                    off: true
                    size: Theme.iconSmall
                    color: Theme.textMuted
                }
            }

            // The glance.
            Column {
                anchors.centerIn: parent
                opacity: root.glancing ? 1 : 0
                visible: opacity > 0
                spacing: 0

                Behavior on opacity { Fade {} }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    textFormat: Text.PlainText
                    text: Tr.date(clock.date, SettingsService.clockFormat)
                    font.family: Theme.fontDisplay
                    font.pixelSize: Theme.fontSizeFigure
                    font.weight: Font.DemiBold
                    font.features: ({ "tnum": 1 })
                    color: Theme.text
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    textFormat: Text.PlainText
                    text: Tr.date(clock.date, "dddd d MMMM")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textMuted
                }
            }

            // One arriving, saying how long it stays.
            Row {
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                opacity: root.arrived ? 1 : 0
                visible: opacity > 0
                spacing: 12

                Behavior on opacity { Fade {} }

                Rectangle {
                    width: 40
                    height: 40
                    radius: width * Theme.pictureCorner
                    color: Theme.accentFill

                    Icon {
                        anchors.centerIn: parent
                        name: "bell"
                        size: Theme.iconLarge
                        active: true
                        color: Theme.accentOn
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: Tr.t("A notification")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeRegular
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }

                    Text {
                        textFormat: Text.PlainText
                        text: Tr.t("It stays for %1 seconds")
                            .arg(Math.round(SettingsService.notificationTimeout / 1000))
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.features: ({ "tnum": 1 })
                        color: Theme.textMuted
                    }
                }
            }
        }
    }

    component Side: Item {
        id: part

        property int at: 0
        readonly property string kind: root.notifying ? "" : root.beside[part.at] ?? ""

        width: root.side
        height: parent.height

        Rectangle {
            anchors.centerIn: parent
            visible: part.kind === "media" && !SettingsService.islandSpectrum
            width: 20
            height: 20
            radius: width * Theme.pictureCorner
            color: Theme.accentFill

            Icon { anchors.centerIn: parent; name: "music"; size: 13; color: Theme.accentOn }
        }

        Row {
            anchors.centerIn: parent
            visible: part.kind === "media" && SettingsService.islandSpectrum
            spacing: 2

            Repeater {
                model: [6, 12, 9, 14, 7]

                Rectangle {
                    required property int modelData

                    anchors.verticalCenter: parent.verticalCenter
                    width: 2
                    height: modelData
                    radius: 1
                    color: Theme.indicator
                }
            }
        }

        RingIndicator {
            anchors.centerIn: parent
            visible: part.kind === "timer"
            width: 16
            height: 16
            thickness: 2
            progress: 0.6
            trackColor: Theme.indicatorDim
            fillColor: Theme.indicatorTimer
        }

        Icon {
            anchors.centerIn: parent
            visible: ["privacy", "machine", "workspace"].indexOf(part.kind) >= 0
            name: part.kind === "privacy" ? "mic" : part.kind === "machine" ? "cube" : "grid"
            size: Theme.iconSmall
            color: part.kind === "privacy" ? Theme.privacyMicrophone : Theme.textMuted
        }
    }
}
