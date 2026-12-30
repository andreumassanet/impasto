// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C A R D   R O W S                                                      │
// │   a list on a card · its rows joined, or a gap apart                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// A block of a detail, arriving as one: an optional heading and rows, joined,
// with the list's corners carried by the first and the last of what is
// showing. With a `gap` the rows are pieces of their own (levels). Its height
// is `Theme.listHeight`, and `Theme.cardTitled` more under a heading.
Rise {
    id: root

    default property alias rows: list.data
    property int gap: Theme.joinGap
    property string title: ""
    property string note: ""
    property string action: ""

    signal acted()

    order: 1
    width: parent ? parent.width : 0
    height: list.y + list.height

    CardHeading {
        visible: root.title !== ""
        text: root.title
        note: root.note
        action: root.action
        onActed: root.acted()
    }

    Column {
        id: list

        y: root.title !== "" ? Theme.cardTitled : 0
        width: root.width
        spacing: root.gap

        onPositioningComplete: {
            if (root.gap !== Theme.joinGap)
                return
            const shown = []
            for (const child of list.children)
                if (child.visible && child.height > 0 && child.first !== undefined)
                    shown.push(child)
            shown.forEach((row, index) => {
                row.first = index === 0
                row.last = index === shown.length - 1
            })
        }
    }
}
