// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L E V E L   F A C E                                                    │
// │   the volume and the brightness · a slider, a dial, or the two           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// One face for both modules; `service` is the one it belongs to, and the one
// that comes first when both are drawn.
WidgetFace {
    id: root

    property string service: "volume"

    readonly property bool volume: root.service === "volume"
    readonly property bool muted: root.volume && AudioService.muted
    readonly property bool available: root.volume ? AudioService.ready : BrightnessService.available
    readonly property real level: root.volume ? AudioService.volume / AudioService.ceiling
        : BrightnessService.slider / 100
    readonly property string reading: !root.available ? "—"
        : root.muted ? Tr.t("Muted") : `${root.volume ? AudioService.volume : BrightnessService.slider}%`
    readonly property string source: root.volume
        ? (AudioService.sink ? AudioService.outputName(AudioService.sink) : Tr.t("output"))
        : BrightnessService.available ? "" : Tr.t("no backlight")

    function set(service: string, value: real): void {
        if (service === "volume")
            AudioService.setVolume(Math.round(value * AudioService.ceiling))
        else
            BrightnessService.setSlider(Math.round(Math.max(BrightnessService.sliderMinimum, value * 100)))
    }

    title: root.variant === "pair" ? "" : root.volume ? Tr.t("Volume") : Tr.t("Brightness")
    icon: root.volume ? AudioService.icon : BrightnessService.icon
    tint: root.muted ? root.ink.faint : root.ink.accent
    aside: root.wide ? root.source : ""

    component One: Level {
        property string service: "volume"

        readonly property bool sound: service === "volume"

        ink: root.ink
        icon: sound ? AudioService.icon : BrightnessService.icon
        off: sound && AudioService.muted
        available: sound ? AudioService.ready : BrightnessService.available
        value: sound ? (AudioService.muted ? 0 : AudioService.volume / AudioService.ceiling)
            : BrightnessService.slider / 100
        reading: !available ? "—" : sound
            ? (AudioService.muted ? Tr.t("Muted") : `${AudioService.volume}`) : `${BrightnessService.slider}`
        onMoved: value => root.set(service, value)
        onTapped: if (sound) AudioService.toggleMute()
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.variant === "pair" ? pair : root.variant === "dial" ? dial : slider
    }

    Component {
        id: slider

        Item {
            Reading {
                x: root.pad
                y: root.body - 6
                width: parent.width - 2 * root.pad
                size: root.scaled(root.wide ? 46 : 40)
                text: root.reading
                color: root.muted || !root.available ? root.ink.muted : root.ink.text
            }

            One {
                x: root.pad - 4
                y: parent.height - height - root.pad + 4
                width: parent.width - 2 * x
                height: root.scaled(62)
                service: root.service
                row: true
                reading: ""
            }
        }
    }

    Component {
        id: dial

        Item {
            Gauge {
                id: gauge

                x: root.wide ? root.pad + 4 : (parent.width - width) / 2
                y: root.body
                width: root.wide ? parent.height - y - 8 : parent.height - y - 6
                ink: root.ink
                needle: false
                value: root.muted ? 0 : root.level

                Reading {
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width * 0.62)
                    size: Math.round(gauge.width * 0.27)
                    text: root.reading
                    color: root.muted || !root.available ? root.ink.muted : root.ink.text
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: root.available
                    cursorShape: Qt.PointingHandCursor

                    function send(event: var): void {
                        const x = event.x - width / 2
                        const y = event.y - height / 2
                        // From the foot, clockwise; the gap is 45° either side.
                        const turn = (Math.atan2(-x, y) * 180 / Math.PI + 360) % 360
                        root.set(root.service, Math.max(0, Math.min(1, (turn - 45) / 270)))
                    }

                    onPressed: event => send(event)
                    onPositionChanged: event => send(event)
                    // 5% a notch: a touchpad sends many small deltas.
                    property real turned: 0
                    onWheel: event => {
                        turned += event.angleDelta.y
                        const notches = Math.trunc(turned / 120)
                        turned -= notches * 120
                        if (notches !== 0)
                            root.set(root.service, Math.max(0, Math.min(1, root.level + notches * 0.05)))
                    }
                }
            }

            Row {
                visible: root.wide
                x: gauge.x + gauge.width + (parent.width - gauge.x - gauge.width - width) / 2
                anchors.verticalCenter: gauge.verticalCenter
                spacing: 10

                RoundButton {
                    icon: "minus"
                    size: root.scaled(48)
                    ground: root.ink.raised
                    available: root.available
                    onClicked: root.set(root.service, Math.max(0, root.level - 0.05))
                }

                RoundButton {
                    icon: "plus"
                    size: root.scaled(48)
                    ground: root.ink.raised
                    available: root.available
                    onClicked: root.set(root.service, Math.min(1, root.level + 0.05))
                }

                RoundButton {
                    visible: root.volume
                    icon: AudioService.icon
                    size: root.scaled(48)
                    ground: root.ink.raised
                    active: root.muted
                    available: root.available
                    onClicked: AudioService.toggleMute()
                }
            }
        }
    }

    Component {
        id: pair

        Grid {
            anchors.fill: parent
            anchors.margins: 14
            columns: root.small ? 2 : 1
            spacing: 10

            Repeater {
                model: root.volume ? ["volume", "brightness"] : ["brightness", "volume"]

                One {
                    required property string modelData
                    required property int index

                    width: root.small ? (parent.width - 10) / 2 : parent.width
                    height: root.small ? parent.height : (parent.height - 10) / 2
                    service: modelData
                    row: !root.small
                    fill: index === 0 ? root.ink.fill : root.ink.text
                    on: index === 0 ? root.ink.on : root.ink.ground
                }
            }
        }
    }
}
