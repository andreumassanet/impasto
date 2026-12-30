// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S O U N D   D E T A I L                                                │
// │   the level, the output, every application's level and the microphone    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// The sound's page, from the control centre's volume and microphone or the
// bar's module: the level, the outputs to choose from, a level per application
// playing, and the same three for the microphone. A list of devices is there
// only with more than one to choose. Every level is a `SliderRow` whose icon
// mutes it. Sizes are `AudioService`'s.
DetailPage {
    id: root

    title: Tr.t("Sound")
    detail: !AudioService.ready ? Tr.t("No output") : AudioService.muted ? Tr.t("Muted")
        : AudioService.outputName(AudioService.sink)

    Component.onCompleted: {
        AudioService.refreshEasyEffects()
        if (root.backable)
            root.forceActiveFocus()
    }

    // 1 to 9 choose the Nth output.
    Keys.onPressed: event => {
        const output = event.key >= Qt.Key_1 && event.key <= Qt.Key_9
            ? AudioService.outputs[event.key - Qt.Key_1] : null
        event.accepted = !!output
        if (output)
            AudioService.choose(output)
    }

    Rise {
        order: 1
        width: parent.width
        height: Theme.centreLevel

        SliderRow {
            width: parent.width
            height: parent.height
            icon: AudioService.icon
            value: AudioService.volume
            to: AudioService.ceiling
            available: AudioService.ready
            dimmed: AudioService.muted
            onMoved: value => AudioService.setVolume(value)
            iconActs: true
            dimmedText: Tr.t("Muted")
            onIconClicked: AudioService.toggleMute()
        }
    }

    Rise {
        order: 2
        width: parent.width
        visible: AudioService.outputs.length > 1

        DetailSection {
            title: Tr.t("Output")

            Repeater {
                id: outputs

                model: AudioService.outputs

                ChoiceRow {
                    required property var modelData
                    required property int index

                    place: index
                    count: outputs.count
                    icon: "speaker"
                    title: AudioService.outputName(modelData)
                    active: AudioService.sink === modelData
                    onClicked: AudioService.choose(modelData)
                }
            }
        }
    }

    Rise {
        order: 3
        width: parent.width
        visible: AudioService.streams.length > 0

        DetailSection {
            title: Tr.t("Apps")
            levels: true

            Repeater {
                model: AudioService.streams

                StreamLevel {}
            }
        }
    }

    Rise {
        order: 4
        width: parent.width
        visible: AudioService.sourceReady

        DetailSection {
            title: Tr.t("Microphone")
            levels: true

            SliderRow {
                width: parent.width
                height: Theme.centreLevel
                icon: AudioService.sourceIcon
                value: AudioService.sourceVolume
                available: AudioService.sourceReady
                dimmed: AudioService.sourceMuted
                onMoved: value => AudioService.setSourceVolume(value)
                iconActs: true
                dimmedText: Tr.t("Muted")
                onIconClicked: AudioService.toggleSourceMute()
            }

            InputList { visible: AudioService.inputs.length > 1 }
        }
    }

    Rise {
        order: 5
        width: parent.width
        visible: AudioService.captures.length > 0

        DetailSection {
            title: Tr.t("Recording")
            levels: true

            Repeater {
                model: AudioService.captures

                StreamLevel {}
            }
        }
    }

    // Only when EasyEffects is installed.
    Rise {
        order: 6
        width: parent.width
        visible: AudioService.easyEffectsAvailable

        DetailSection {
            title: Tr.t("Effects")

            JoinedRow {
                width: parent.width
                icon: "sliders"
                title: "EasyEffects"
                detail: !AudioService.easyEffectsRunning ? Tr.t("EasyEffects is not running")
                    : AudioService.easyEffectsBypassed ? Tr.t("EasyEffects is bypassed")
                    : Tr.t("EasyEffects is on")
                onClicked: AudioService.openEasyEffects()

                TextAction {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Tr.t("Open")
                    onClicked: AudioService.openEasyEffects()
                }
            }
        }
    }
}
