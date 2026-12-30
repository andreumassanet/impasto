// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C A R D   C H O I C E                                                  │
// │   one of several on a card · a mark on the one chosen                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// One option of a list on a card — an output, an input. The chosen one is
// lit and ticked; a click on another is `picked`.
JoinedRow {
    id: root

    property string text: ""
    property bool chosen: false

    signal picked()

    width: parent ? parent.width : 0
    title: root.text
    active: root.chosen
    interactive: !root.chosen
    onClicked: root.picked()

    Icon {
        visible: root.chosen
        name: "check"
        size: Theme.iconMedium
        color: Theme.accentInk
    }
}
