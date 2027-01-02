// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D O C K   M E N U                                                      │
// │   one application's windows · and what can be done to it                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../theme"
import "../services"
import "../components"

// Right-click menu for a dock icon: the application's windows by title, with
// the focused one marked and each one's workspace, then the application's own
// actions.
//
// ── LAYOUT ──────────────────────────────────────────────────────────────────
//
// Drawn inside the dock's surface, not a new one: same-layer surfaces stack in
// creation order, so one created on demand would cover the dock and take its
// clicks. While it is open the dock's input region is the whole screen, so a
// click outside closes it.
//
// No keyboard focus, so no Escape: right-click, click outside, or choose an
// item.
//
// Fixed width: fitting the content would make the rows' width and the plate's
// depend on each other, and window titles need eliding anyway.
Item {
    id: root

    required property var item

    signal closed()

    readonly property bool multiple: root.item.windows.length > 1

    // A window with no matching desktop entry: nothing to launch or pin, only
    // its windows.
    readonly property bool known: root.item.id !== ""

    // Application actions, below the windows.
    readonly property var actions: {
        const rows = []
        if (root.known) {
            rows.push({
                id: "launch",
                icon: "plus",
                label: root.item.running ? Tr.t("New window") : Tr.t("Open"),
                warn: false
            })
            rows.push({
                id: "pin",
                icon: "pin",
                label: root.item.pinned
                    ? Tr.t("Remove from the dock")
                    : Tr.t("Keep in the dock"),
                warn: false
            })
        }
        if (root.item.running) {
            rows.push({
                id: "close",
                icon: "close",
                label: root.multiple ? Tr.t("Close all windows") : Tr.t("Close"),
                warn: true
            })
        }
        return rows
    }

    implicitWidth: Theme.dockMenuWidth
    implicitHeight: column.implicitHeight + 2 * Theme.dockMenuPadding
    width: implicitWidth
    height: implicitHeight

    // Grows out of the dock's side as it opens.
    property bool shown: false

    Component.onCompleted: root.shown = true

    opacity: root.shown ? 1 : 0
    scale: root.shown ? 1 : Theme.pressed
    transformOrigin: DockService.edge === "left" ? Item.Left
        : DockService.edge === "right" ? Item.Right : Item.Bottom

    Behavior on opacity { Fade {} }
    Behavior on scale { Move {} }

    // The dock's ground.
    Rectangle {
        id: ground

        anchors.fill: parent
        radius: Theme.radiusMedium + Theme.dockMenuPadding
        color: Theme.groundOf(Theme.dockStyle)
        border.color: Theme.rimOf(Theme.dockStyle)
        border.width: Theme.dockGlass ? 1 : 0

        GlassSheen {
            shape: ground
            style: Theme.dockStyle
            visible: Theme.dockGlass
        }
    }

    component Entry: JoinedRow {
        id: entry

        property string glyph: ""
        // Closing cannot be undone, so it turns red on hover instead of
        // asking for confirmation.
        property bool warn: false

        width: column.width
        height: Theme.controlHeight
        padding: 12

        media: Icon {
            name: entry.glyph
            size: Theme.iconBar
            active: entry.active
            color: entry.active ? Theme.accentInk
                : entry.warn && entry.hovered ? Theme.red : Theme.textMuted

            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
        }
    }

    Column {
        id: column

        x: Theme.dockMenuPadding
        y: Theme.dockMenuPadding
        width: root.width - 2 * Theme.dockMenuPadding
        spacing: Theme.panelGap

        // ── WINDOWS ─────────────────────────────────────────────────────────

        Column {
            width: parent.width
            visible: root.item.windows.length > 0
            spacing: Theme.joinGap

            Repeater {
                model: ScriptModel {
                    values: root.item.windows
                    objectProp: "address"
                }

                Entry {
                    id: window

                    required property var modelData
                    required property int index

                    first: window.index === 0
                    last: window.index === root.item.windows.length - 1
                    // The focused one; hyprctl's order carries no meaning.
                    active: window.modelData.front === true
                    glyph: window.modelData.minimized ? "minimize" : "window"
                    title: window.modelData.title
                    onClicked: {
                        if (window.modelData.minimized)
                            HyprlandService.restoreWindow(window.modelData.address)
                        else
                            HyprlandService.focusWindow(window.modelData.address)
                        root.closed()
                    }

                    // The window's workspace, since choosing it also switches
                    // workspace. A minimized window has none to name.
                    Text {
                        visible: !window.modelData.minimized
                        textFormat: Text.PlainText
                        text: `${window.modelData.workspace}`
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.features: ({ "tnum": 1 })
                        color: window.active ? Theme.accentInk : Theme.textMuted
                    }
                }
            }
        }

        // ── APPLICATION ─────────────────────────────────────────────────────

        Column {
            width: parent.width
            visible: root.actions.length > 0
            spacing: Theme.joinGap

            Repeater {
                model: root.actions

                Entry {
                    id: action

                    required property var modelData
                    required property int index

                    first: action.index === 0
                    last: action.index === root.actions.length - 1
                    glyph: action.modelData.icon
                    title: action.modelData.label
                    warn: action.modelData.warn
                    onClicked: {
                        switch (action.modelData.id) {
                        case "launch":
                            DockService.launch(root.item)
                            break
                        case "pin":
                            DockService.togglePin(root.item.id)
                            break
                        case "close":
                            DockService.closeAll(root.item)
                            break
                        }
                        root.closed()
                    }
                }
            }
        }
    }
}
