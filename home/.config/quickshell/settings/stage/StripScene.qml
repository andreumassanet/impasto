// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S T R I P   S C E N E                                                  │
// │   the workspaces strip up close, on the wallpaper                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../bar/widgets"

// The strip the bar carries, live: which one is focused and which are in use.
Item {
    id: root

    Wallpaper {
        anchors.fill: parent
        softened: true
    }

    WorkspacesWidget {
        anchors.centerIn: parent
        enabled: false
        scale: Math.min(1.9, (root.width - 60) / Math.max(1, implicitWidth))
        chromeless: false
    }
}
