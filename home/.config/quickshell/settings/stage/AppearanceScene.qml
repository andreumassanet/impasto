// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   A P P E A R A N C E   S C E N E                                        │
// │   the wallpaper and its palette, a terminal, the type, the motion        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// One picture a part, over the same wallpaper.
Item {
    id: root

    property string tab: "wallpaper"

    // The settings hold a stack; the first family is the one drawn.
    function first(stack: string): string {
        return stack.split(",")[0].trim()
    }

    Wallpaper {
        anchors.fill: parent
        visible: root.tab !== "wallpaper"
        softened: root.tab === "type"
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.tab === "terminal" ? terminal
            : root.tab === "type" ? type
            : root.tab === "motion" ? motion : wallpaper
    }

    // ── WALLPAPER ───────────────────────────────────────────────────────────
    //
    // The transition, once, whenever another is chosen, and the colours the
    // wallpaper gives. The one place the palette itself is what is shown.
    Component {
        id: wallpaper

        Item {
            WallpaperTransitionPreview {
                id: change

                property bool ready: false
                readonly property string chosen: SettingsService.wallpaperTransition

                anchors.fill: parent
                effect: change.chosen
                corner: 0
                onChosenChanged: if (change.ready) change.play()
                Component.onCompleted: change.ready = true
            }

            Rectangle {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.margins: 14
                width: swatches.width + 24
                height: 40
                radius: height / 2
                color: Theme.island

                Row {
                    id: swatches

                    anchors.centerIn: parent
                    spacing: 8

                    Repeater {
                        model: [Theme.accent, Theme.blue, Theme.green, Theme.yellow, Theme.red, Theme.text]

                        Rectangle {
                            required property color modelData

                            anchors.verticalCenter: parent.verticalCenter
                            width: 18
                            height: 18
                            radius: 9
                            color: modelData

                            Behavior on color { ColorAnimation { duration: Theme.durationMedium } }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        leftPadding: 4
                        textFormat: Text.PlainText
                        text: Tr.t(Theme.activeName)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }
                }
            }
        }
    }

    // ── TERMINAL ────────────────────────────────────────────────────────────

    Component {
        id: terminal

        Item {
            Pane {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 18
                width: Math.min(parent.width - 80, 620)
                height: parent.height
                style: SettingsService.terminalGround || "glass"

                Row {
                    x: 20
                    y: 14
                    spacing: 22

                    GreetingPreview {
                        scene: SettingsService.greeting
                        version: ThemeService.greetingStamp
                    }

                    Column {
                        y: 8
                        spacing: 5

                        Repeater {
                            model: [["user", "impasto"], ["os", "Arch Linux"], ["wm", "Hyprland"],
                                    ["shell", "zsh"], ["font", root.first(SettingsService.fontMono)]]

                            Row {
                                id: fact

                                required property var modelData

                                spacing: 12

                                Text {
                                    width: 50
                                    textFormat: Text.PlainText
                                    text: fact.modelData[0]
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: Theme.accentInk
                                }

                                Text {
                                    textFormat: Text.PlainText
                                    text: fact.modelData[1]
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: Theme.text
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── TYPE ────────────────────────────────────────────────────────────────

    Component {
        id: type

        Row {
            id: samples

            readonly property real half: (width - 3 * 18) / 2

            leftPadding: 18
            topPadding: 18
            spacing: 18

            Pane {
                width: samples.half
                height: parent.height - 36

                Column {
                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 40
                    spacing: 4

                    Text {
                        text: "12:41"
                        font.family: Theme.fontDisplay
                        font.pixelSize: Theme.fontSizeFigure
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }

                    Text {
                        width: parent.width
                        text: Tr.t("The quick brown fox 0123")
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMedium
                        color: Theme.text
                    }

                    Text {
                        width: parent.width
                        textFormat: Text.PlainText
                        text: root.first(SettingsService.fontFamily)
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textMuted
                    }
                }
            }

            Pane {
                width: samples.half
                height: parent.height - 36
                style: SettingsService.terminalGround || "glass"

                Column {
                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 40
                    spacing: 6

                    Repeater {
                        model: ["~ ❯ ./setup sync", "il1 O0 {} => 0123", root.first(SettingsService.fontMono)]

                        Text {
                            required property string modelData
                            required property int index

                            width: parent.width
                            textFormat: Text.PlainText
                            text: modelData
                            elide: Text.ElideRight
                            font.family: Theme.fontMono
                            font.pixelSize: index === 2 ? Theme.fontSizeSmall : Theme.fontSizeMedium
                            color: index === 0 ? Theme.accentInk : index === 2 ? Theme.textMuted : Theme.text
                        }
                    }
                }
            }
        }
    }

    // ── MOTION ──────────────────────────────────────────────────────────────
    //
    // The island opening at the pace chosen, each time it is chosen and while
    // the pointer is here.
    Component {
        id: motion

        Item {
            id: stage

            property bool open: false
            readonly property string pace: `${SettingsService.motionScale} ${SettingsService.motionCurve}`
            onPaceChanged: show.restart()

            SequentialAnimation {
                id: show

                PropertyAction { target: stage; property: "open"; value: true }
                PauseAnimation { duration: 1500 }
                PropertyAction { target: stage; property: "open"; value: false }
            }

            Component.onCompleted: show.start()

            StageIsland {
                restWidth: stage.open || over.hovered ? 420 : 190
                restHeight: stage.open || over.hovered ? 112 : Theme.capsuleHeight
                corner: stage.open || over.hovered ? Theme.radiusLarge : Theme.capsuleHeight / 2

                Text {
                    anchors.centerIn: parent
                    text: "12:41"
                    font.family: Theme.fontDisplay
                    font.pixelSize: stage.open || over.hovered ? Theme.fontSizeFigure : Theme.fontSizeRegular
                    font.weight: Font.DemiBold
                    font.features: ({ "tnum": 1 })
                    color: Theme.text

                    Behavior on font.pixelSize { Move {} }
                }
            }

            HoverHandler { id: over }
        }
    }

    component Pane: Rectangle {
        id: pane

        property string style: "classic"

        radius: Theme.radiusMedium
        color: Theme.groundOf(pane.style)
        border.color: Theme.rimOf(pane.style)
        border.width: Theme.seeThrough(pane.style) ? 1 : 0

        GlassSheen {
            shape: pane
            style: pane.style
            visible: Theme.seeThrough(pane.style)
        }
    }
}
