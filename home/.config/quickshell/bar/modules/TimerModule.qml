// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T I M E R   M O D U L E                                                │
// │   countdown timer · set, pause and cancel                                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"
import "../widgets"

// Idle, the ring is empty and the detail sets a countdown; running, the ring
// drains and the detail holds, restarts or stops it. Clicking the chip never
// cancels.
Item {
    id: root

    property bool compact: false

    // The duration Start will use.
    property int hours: 0
    property int minutes: 5
    property int seconds: 0

    // The countdown Start would begin, shown while idle.
    readonly property string preview: {
        const pad = value => value < 10 ? `0${value}` : `${value}`
        if (root.hours > 0)
            return `${root.hours}:${pad(root.minutes)}:${pad(root.seconds)}`
        return `${root.minutes}:${pad(root.seconds)}`
    }

    implicitWidth: holder.implicitWidth
    implicitHeight: holder.implicitHeight

    readonly property int pending:
        (root.hours * 3600 + root.minutes * 60 + root.seconds) * 1000

    Loader {
        id: holder
        anchors.fill: parent
        sourceComponent: root.compact ? chip : detail
    }

    // Ring face; `ChipFace` draws the remaining time beside it.
    Component {
        id: chip

        Item {
            TimerWidget {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                size: Theme.capsuleHeight
            }
        }
    }

    Component {
        id: detail

        ModuleCard {
            id: card

            title: TimerService.running ? (TimerService.label || Tr.t("Countdown")) : Tr.t("Set a countdown")
            subtitle: {
                if (!TimerService.running)
                    return ""
                return TimerService.paused ? Tr.t("Held")
                    : Tr.t("ends %1").arg(Tr.date(new Date(TimerService.endsAt), "HH:mm"))
            }
            figure: TimerService.running ? TimerService.display : root.preview
            figureColor: TimerService.paused ? Theme.textMuted : Theme.text

            mark: RingIndicator {
                anchors.fill: parent
                thickness: Theme.cardGaugeLine
                progress: TimerService.running ? TimerService.progress : 0
                fillColor: TimerService.tint

                Icon {
                    anchors.centerIn: parent
                    name: TimerService.paused ? "pause" : "timer"
                    size: 40
                    active: TimerService.running
                    color: TimerService.running && !TimerService.paused ? TimerService.tint : Theme.textMuted
                }
            }

            Rise {
                order: 1
                visible: !TimerService.running
                width: parent.width
                height: Theme.controlHeight

                Row {
                    spacing: Theme.panelGap

                    Repeater {
                        model: [
                            { unit: "h", maximum: 23, part: "hours" },
                            { unit: "m", maximum: 59, part: "minutes" },
                            { unit: "s", maximum: 59, part: "seconds" }
                        ]

                        Stepper {
                            required property var modelData

                            width: (card.width - 2 * Theme.panelGap) / 3
                            height: Theme.controlHeight
                            value: root[modelData.part]
                            maximum: modelData.maximum
                            unit: modelData.unit
                            onChanged: value => root[modelData.part] = value
                        }
                    }
                }
            }

            // Hold or Start takes the spare width; the rest are round.
            Rise {
                order: 2
                width: parent.width
                height: Theme.controlHeight

                Row {
                    spacing: Theme.panelGap

                    PillButton {
                        width: card.width - (TimerService.running ? 2 : 1) * (Theme.controlHeight + Theme.panelGap)
                        height: Theme.controlHeight
                        text: {
                            if (!TimerService.running)
                                return Tr.tIn("timer", "Start")
                            return TimerService.paused ? Tr.t("Resume") : Tr.t("Hold")
                        }
                        icon: TimerService.running && !TimerService.paused ? "pause" : "play"
                        active: !TimerService.running || TimerService.paused
                        enabled: TimerService.running || root.pending > 0
                        onClicked: {
                            if (TimerService.running)
                                TimerService.toggle()
                            else
                                TimerService.start(root.pending)
                        }
                    }

                    // Running, it starts over; idle, it clears the fields.
                    RoundButton {
                        icon: "restart"
                        onClicked: {
                            if (TimerService.running)
                                TimerService.restart()
                            else {
                                root.hours = 0
                                root.minutes = 0
                                root.seconds = 0
                            }
                        }
                    }

                    RoundButton {
                        visible: TimerService.running
                        icon: "stop"
                        onClicked: TimerService.cancel()
                    }
                }
            }
        }
    }
}
