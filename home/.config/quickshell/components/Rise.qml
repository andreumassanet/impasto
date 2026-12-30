// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   R I S E                                                                │
// │   a row of a panel arriving, a beat after the one above it               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// Wraps one row of a panel. `order` is its place from the top; `shown` is the
// panel being open. Takes the size of what it holds.
Item {
    id: root

    property int order: 0
    property bool shown: true
    default property alias content: body.data

    implicitWidth: body.childrenRect.width
    implicitHeight: body.childrenRect.height

    Component.onCompleted: body.ready = true

    Item {
        id: body

        property bool ready: false

        width: root.width
        height: root.height
        opacity: 0
        transform: Translate { id: drop; y: Theme.riseBy }

        states: State {
            name: "in"
            when: root.shown && body.ready
            PropertyChanges { body.opacity: 1 }
            PropertyChanges { drop.y: 0 }
        }
        transitions: [
            Transition {
                to: "in"
                SequentialAnimation {
                    PauseAnimation { duration: root.order * Theme.riseBeat }
                    ParallelAnimation {
                        Fade { target: body; property: "opacity" }
                        Move { target: drop; property: "y" }
                    }
                }
            },
            Transition { to: ""; Fade { target: body; property: "opacity"; duration: Theme.durationFast } }
        ]
    }
}
