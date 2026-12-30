// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E T T I N G   G R O U P                                              │
// │   settings · a titled card of rows                                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"

// Its heading, then its rows, joined: a hair apart, with the group's corners
// on the first and the last (`SettingGround`). A `SettingTiles` among them
// stands on the page itself and parts the rows either side of it. `bare`
// spaces the children out, for controls that draw their own surfaces.
ColumnLayout {
    id: root

    property string title: ""

    // Both open behind the heading's info mark.
    property string note: ""
    property string hint: ""

    property bool bare: false

    default property alias rows: list.data

    Layout.fillWidth: true
    spacing: 8

    GroupHeading {
        visible: root.title !== ""
        title: root.title
        note: root.note
        hint: root.hint
    }

    ColumnLayout {
        id: list

        readonly property bool joinsRows: true
        readonly property var breaks:
            Array.from(list.children).filter(item => item.partsRows === true && item.visible)

        Layout.fillWidth: true
        spacing: root.bare ? Theme.panelGap : Theme.joinGap
    }
}
