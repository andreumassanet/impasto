// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T I M E R   F A C E                                                    │
// │   the countdown · a ring of what is left, or its sand                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// At rest it offers the usual lengths; running, it holds or cancels. The rest
// of the timer's keys are in its panel.
WidgetFace {
    id: root

    readonly property bool on: TimerService.running
    readonly property real rest: root.on ? TimerService.progress : 0
    readonly property string note: !root.on ? Tr.t("no timer set")
        : TimerService.paused ? Tr.t("Paused")
        : TimerService.label !== "" ? TimerService.label : Tr.t("counting down")

    // Drawn beside the words on a wide one, and alone on a square.
    Item {
        id: figure

        x: 14
        y: 14
        width: root.height - 28
        height: width

        RingIndicator {
            anchors.fill: parent
            visible: root.variant !== "hourglass"
            thickness: root.scaled(12)
            progress: root.rest
            trackColor: root.ink.raised
            fillColor: TimerService.tint
            sweepDuration: Theme.durationMedium

            Column {
                anchors.centerIn: parent
                spacing: 2

                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !root.on || root.wide
                    name: root.wide && !TimerService.paused ? "timer" : root.on ? "pause" : "timer"
                    size: root.scaled(root.wide ? 48 : 34)
                    active: true
                    color: root.on ? root.ink.text : root.ink.muted
                }

                Reading {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.small && root.on
                    size: root.scaled(TimerService.display.length > 5 ? 28 : 36)
                    text: TimerService.display
                    color: TimerService.paused ? root.ink.muted : root.ink.text
                }

                Words {
                    visible: root.small
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(implicitWidth, figure.width * 0.6)
                    text: root.on ? root.note : "5 min"
                    font.pixelSize: root.on ? Theme.fontSizeLabel : Theme.fontSizeMedium
                    color: root.ink.muted
                }
            }
        }

        Hourglass {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: root.small ? -root.scaled(44) : 0
            anchors.verticalCenter: parent.verticalCenter
            visible: root.variant === "hourglass"
            height: parent.height - root.scaled(root.small ? 44 : 20)
            ink: root.ink
            // Full at rest, and grey.
            fraction: root.on ? root.rest : 1
            running: root.on && !TimerService.paused
            tint: root.on ? TimerService.tint : root.ink.lifted
        }

        Column {
            visible: root.small && root.variant === "hourglass"
            x: root.scaled(98)
            width: parent.width - x + 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Reading {
                width: parent.width
                size: root.scaled(30)
                text: root.on ? TimerService.display : "5"
                color: root.ink.text
            }

            Words {
                width: parent.width
                text: root.on ? root.note : Tr.t("minutes")
                font.pixelSize: Theme.fontSizeLabel
                color: root.ink.muted
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.small
        cursorShape: Qt.PointingHandCursor
        onClicked: root.on ? TimerService.toggle() : TimerService.start(5 * 60000, "")
    }

    Loader {
        active: root.wide
        x: root.half + 4
        width: root.width - x - root.pad
        height: root.height
        sourceComponent: Item {
            Words {
                y: root.scaled(30)
                width: parent.width
                text: root.on ? root.note : Tr.t("Timer")
                font.weight: Font.DemiBold
                color: root.ink.muted
            }

            Reading {
                y: root.scaled(48)
                width: parent.width
                size: root.scaled(root.on ? 54 : 34)
                text: root.on ? TimerService.display : Tr.t("Ready")
                color: root.on ? root.ink.text : root.ink.muted
            }

            Row {
                visible: root.on
                y: parent.height - height - root.scaled(26)
                spacing: 8

                RoundButton {
                    icon: TimerService.paused ? "play" : "pause"
                    size: root.scaled(46)
                    active: true
                    onClicked: TimerService.toggle()
                }

                RoundButton {
                    icon: "close"
                    size: root.scaled(46)
                    ground: root.ink.raised
                    onClicked: TimerService.cancel()
                }
            }

            Row {
                visible: !root.on
                y: parent.height - height - root.scaled(26)
                width: parent.width
                spacing: 6

                Repeater {
                    model: [5, 15, 25]

                    Rectangle {
                        id: length

                        required property int modelData

                        width: (parent.width - 12) / 3
                        height: root.scaled(50)
                        radius: Theme.radiusMedium
                        color: press.containsMouse ? root.ink.lifted : root.ink.raised
                        scale: press.pressed ? Theme.pressed : 1

                        Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                        Behavior on scale { Move { duration: Theme.durationMedium } }

                        Column {
                            anchors.centerIn: parent

                            Words {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: `${length.modelData}`
                                font.pixelSize: Theme.fontSizeLarge
                                font.weight: Font.DemiBold
                                color: root.ink.text
                            }

                            Words {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "min"
                                font.pixelSize: Theme.fontSizeLabel
                                color: root.ink.muted
                            }
                        }

                        MouseArea {
                            id: press

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: TimerService.start(length.modelData * 60000, "")
                        }
                    }
                }
            }
        }
    }
}
