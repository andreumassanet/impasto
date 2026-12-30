// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I N P U T   L I S T                                                    │
// │   the microphones to choose from · the sound and microphone pages        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"

// The one in use is ticked; a click changes it for the whole desk.
Column {
    width: parent ? parent.width : 0
    spacing: Theme.joinGap

    Repeater {
        id: inputs

        model: AudioService.inputs

        ChoiceRow {
            required property var modelData
            required property int index

            place: index
            count: inputs.count
            icon: "mic"
            title: AudioService.outputName(modelData)
            active: AudioService.source === modelData
            onClicked: AudioService.chooseInput(modelData)
        }
    }
}
