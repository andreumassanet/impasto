// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E T T I N G   B L O C K                                              │
// │   settings · free content in a group                                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"

// Anything in a `SettingGroup` that is not a row — a preview, a list, a
// canvas — padded like a row. Children lay themselves out in a column and
// fill its width with `Layout.fillWidth`.
Item {
    id: root

    property int padding: Theme.rowPadding
    property alias spacing: body.spacing

    // What the search calls it, as a row's label is, and whether the search
    // has just taken you to it.
    property string subject: ""
    property bool found: false

    default property alias content: body.data

    Layout.fillWidth: true
    implicitHeight: body.implicitHeight + 2 * root.padding

    SettingGround { lit: root.found }

    ColumnLayout {
        id: body

        x: root.padding
        y: root.padding
        width: root.width - 2 * root.padding
        spacing: 10
    }
}
