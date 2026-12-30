// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S T A G E                                                              │
// │   the preview at the head of a page · the desk as that page leaves it    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell.Widgets

import "../theme"
import "../components"
import "./stage"

// A picture of the desk over the settings that change it, drawn from the same
// values and mostly the same components. Hidden on a page that changes nothing
// you can see, and on the bar's layout, whose editor is the bar itself.
ClippingRectangle {
    id: root

    property string section: ""
    property string tab: ""

    readonly property var scenes: ({
        "bar/style": bar,
        "bar/workspaces": strip,
        "island/island": island,
        "island/notifications": island,
        "controls/": controls,
        "launcher/results": launcher,
        "launcher/sigils": launcher,
        "launcher/clipboard": launcher,
        "dock/": dock,
        "widgets/": desktop,
        "appearance/wallpaper": appearance,
        "appearance/terminal": appearance,
        "appearance/type": appearance,
        "appearance/motion": appearance,
        "windows/": windows,
        "session/lock": lock
    })

    readonly property var scene: root.scenes[`${root.section}/${root.tab}`] ?? null

    visible: root.scene !== null
    radius: Theme.radiusMedium
    color: Theme.islandSurface

    Loader {
        id: loader

        anchors.fill: parent
        sourceComponent: root.scene
        onLoaded: {
            if (loader.item.tab !== undefined)
                loader.item.tab = Qt.binding(() => root.tab)
            into.restart()
        }

        Fade { id: into; target: loader; property: "opacity"; from: 0; to: 1 }
    }

    Component { id: bar;        BarScene {} }
    Component { id: strip;      StripScene {} }
    Component { id: island;     IslandScene {} }
    Component { id: controls;   ControlsScene {} }
    Component { id: launcher;   LauncherScene {} }
    Component { id: dock;       DockScene {} }
    Component { id: desktop;    DesktopScene {} }
    Component { id: appearance; AppearanceScene {} }
    Component { id: windows;    WindowsScene {} }
    Component { id: lock;       LockScene {} }
}
