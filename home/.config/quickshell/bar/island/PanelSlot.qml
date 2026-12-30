// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P A N E L     S L O T                                                  │
// │   where a panel stands in the island                                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯


import QtQuick

import "../../theme"
import "../../components"

// Holds one panel, laid out at the size the island is going to, which the
// island uncovers: a panel never lays itself out again on the way.
Loader {
    id: root

    property bool shown: false
    property bool animated: true
    readonly property bool ready: root.status === Loader.Ready

    anchors.horizontalCenter: parent?.horizontalCenter
    // Built a little on each frame, so nothing moving stops for it.
    asynchronous: true
    visible: root.shown
    opacity: root.shown && root.ready ? 1 : 0

    Behavior on opacity {
        enabled: root.animated && root.shown && root.ready
        Fade { duration: Theme.durationFast }
    }
}
