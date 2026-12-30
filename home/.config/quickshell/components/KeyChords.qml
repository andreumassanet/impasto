// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   K E Y   C H O R D S                                                    │
// │   the keys of an action · caps, and `or` between two ways of pressing it │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick

import "../theme"

// Each chord is the labels of its caps, as `ShortcutService.sheetAll` gives
// them. `stacked` puts three or more under each other, for a narrow column.
Grid {
    id: root

    property var chords: []
    property bool stacked: false

    columns: root.stacked && root.chords.length > 2 ? 1 : Math.max(1, root.chords.length)
    horizontalItemAlignment: Grid.AlignRight
    spacing: 8
    rowSpacing: 4

    Repeater {
        model: root.chords

        Row {
            id: chord

            required property var modelData
            required property int index

            spacing: 4

            Text {
                height: parent.height
                visible: chord.index > 0
                rightPadding: 4
                verticalAlignment: Text.AlignVCenter
                text: Tr.t("or")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.textMuted
            }

            Repeater {
                model: chord.modelData

                KeyCap {
                    required property string modelData

                    label: modelData
                }
            }
        }
    }
}
