// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E T T I N G   F I E L D                                              │
// │   a preference that is a piece of text                                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"

// A setting row whose control is a text field, as wide as a slider's track
// and figure so the two line up. The placeholder is what applies while the
// field is empty; Escape empties it.
SettingRow {
    id: root

    property string placeholder: ""
    property string value: ""
    // What stands beside the field, before it.
    default property alias aside: before.data

    signal edited(string value)

    Row {
        spacing: 12

        Row {
            id: before
            anchors.verticalCenter: parent.verticalCenter
        }

        TextEntry {
            text: root.value
            placeholder: root.placeholder
            onEdited: text => root.edited(text)
        }
    }
}
