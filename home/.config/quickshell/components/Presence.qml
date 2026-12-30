// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P R E S E N C E                                                        │
// │   whether the item it sits in can be seen                                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯


import QtQuick

// Follows its parent on and off the screen. A panel is built before it is
// opened and kept a moment after (`DynamicIsland`), so what it reads from the
// machine starts when it is seen, not when it exists. `service`, when given,
// is subscribed to for as long.
Item {
    id: root

    property var service: null

    readonly property bool present: root.on

    signal began()
    signal ended()

    property bool on: false
    property bool built: false

    function follow(): void {
        const seen = root.built && root.visible
        if (seen === root.on)
            return
        root.on = seen
        if (seen) {
            root.service?.subscribe()
            root.began()
        } else {
            root.service?.release()
            root.ended()
        }
    }

    onVisibleChanged: root.follow()

    Component.onCompleted: {
        root.built = true
        root.follow()
    }
    Component.onDestruction: {
        if (root.on)
            root.service?.release()
    }
}
