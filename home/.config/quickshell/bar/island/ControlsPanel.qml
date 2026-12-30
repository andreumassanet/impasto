// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C O N T R O L S   P A N E L                                            │
// │   control centre · shortcut row and block grid                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../theme"
import "../../services"
import "../../components"
import "./controls"

// The control centre: a row of small buttons, when any are chosen, over a
// grid of blocks (`ControlsService.blocks`) that the user arranges like
// desktop widgets.
//
// Right-click the background, or press Edit on the row or in the settings, to
// arrange: drag blocks and buttons from the tray (`ControlsTray`, beside the
// island) into place, pull a corner to resize one, press its badge or drop it
// back on the tray to remove it, and pull either edge of the panel for more
// or fewer columns.
// Tiles that lead to a list (Wi-Fi, Bluetooth) open it as an island panel of
// its own, sized as a list rather than a block.
ColumnLayout {
    id: root

    signal closed()
    signal panelRequested(string panel)
    // Settings is a window this panel does not own; the request is passed up.
    signal settingsRequested()

    readonly property bool editing: ControlsService.editing

    spacing: ControlsService.rowGap

    // Escape leaves arranging first; otherwise it reaches the island, which
    // closes.
    Keys.onEscapePressed: event => {
        if (!root.editing) {
            event.accepted = false
            return
        }
        ControlsService.edit(false)
    }

    // ── TOP ROW ─────────────────────────────────────────────────────────────

    Rise {
        implicitWidth: 0
        implicitHeight: 0
        order: 0
        // Over the grid, for a button's name and a piece being carried.
        z: 1
        visible: ControlsService.topShown
        Layout.fillWidth: true
        // A Layout nested in a Layout fills by default; without this it takes
        // the grid's height.
        Layout.fillHeight: false
        Layout.preferredHeight: ControlsService.rowHeight

        TopRow {
            id: topRow

            anchors.fill: parent
            onClosed: root.closed()
            onPanelRequested: panel => root.panelRequested(panel)
            onSettingsRequested: root.settingsRequested()

            Binding {
                target: ControlsService
                property: "topStrip"
                when: presence.present
                value: topRow
            }
        }
    }

    // ── GRID ────────────────────────────────────────────────────────────────

    // Not `board`, the name of the property the blocks are handed: an id and a
    // property with the same name in one scope resolve to the property.
    Item {
        id: surface

        Layout.fillWidth: true
        Layout.fillHeight: true

        // Closing the panel ends arranging too, so it never reopens still in
        // that mode, swallowing clicks.
        Presence {
            id: presence
            onBegan: root.forceActiveFocus()
            onEnded: ControlsService.edit(false)
        }

        // Published for the tray, which lives outside this panel and maps the
        // pointer into these cells.
        Binding {
            target: ControlsService
            property: "board"
            when: presence.present
            value: surface
        }

        // Right-click on the background toggles arranging. Declared first,
        // beneath everything: blocks take the left button and the right one
        // falls through. Exclusive from the press, or the island's catch-all
        // under the panel takes it; that one answers the panel's margin.
        TapHandler {
            acceptedButtons: Qt.RightButton
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: ControlsService.edit(!ControlsService.editing)
        }

        // Left-click on the background closes the inspector. A block's own
        // tap is exclusive from the press, so this never fires under one.
        TapHandler {
            enabled: root.editing
            acceptedButtons: Qt.LeftButton
            onTapped: ControlsService.selected = ""
        }

        // The empty cells, only while arranging.
        Loader {
            anchors.fill: parent
            active: root.editing
            sourceComponent: lattice
        }

        // The drop target, lit on the grid before the drop. Moved
        // imperatively rather than bound, so it appears in place and only
        // animates from cell to cell instead of sliding in from where it was
        // hidden.
        Rectangle {
            id: landing

            readonly property var spot: ControlsService.landing
            property bool showing: false

            visible: root.editing && landing.showing
            radius: Theme.radiusMedium
            color: Theme.accentTint

            onSpotChanged: {
                if (!landing.spot) {
                    landing.showing = false
                    return
                }
                const box = ControlsService.pixels(landing.spot.size)
                slide.enabled = landing.showing
                landing.x = ControlsService.offsetX(landing.spot.col)
                landing.y = ControlsService.offsetY(landing.spot.row)
                landing.width = box.width
                landing.height = box.height
                slide.enabled = true
                landing.showing = true
            }

            Behavior on x { id: slide; Move { duration: Theme.durationMedium } }
            Behavior on y { enabled: slide.enabled; Move { duration: Theme.durationMedium } }
            Behavior on width { enabled: slide.enabled; Move { duration: Theme.durationMedium } }
            Behavior on height { enabled: slide.enabled; Move { duration: Theme.durationMedium } }
        }

        // Keyed on block ids rather than rows: a Repeater given a new array
        // rebuilds every delegate, and the rows are a new array after every
        // drop. Ids change only when a block is added or removed, so the snap
        // animates and a playing track or a scrolled list survives a drag.
        Repeater {
            model: ScriptModel {
                values: ControlsService.keys
            }

            Block {
                board: surface
                onPanelRequested: panel => root.panelRequested(panel)
                onSettingsRequested: root.settingsRequested()
                onDismissed: root.closed()
            }
        }

        // The selected block's options, on a card beside it.
        Loader {
            anchors.fill: parent
            z: 5
            active: root.editing && ControlsService.selected !== ""
            sourceComponent: BlockInspector { board: surface }
        }

        // Both edges pull, since it grows on both sides alike.
        Repeater {
            model: root.editing ? [true, false] : []

            EdgeGrip {
                required property bool modelData

                x: modelData ? -Theme.panelPadding : surface.width
                y: (surface.height - height) / 2
                board: surface
            }
        }

        EdgeGrip {
            visible: root.editing
            foot: true
            x: (surface.width - width) / 2
            y: surface.height
            board: surface
        }
    }

    Component {
        id: lattice

        Item {
            Repeater {
                model: ControlsService.columns * ControlsService.rows

                Rectangle {
                    required property int index
                    readonly property int column: index % ControlsService.columns
                    readonly property int row: Math.floor(index / ControlsService.columns)

                    visible: !ControlsService.overlaps(column, row, "1x1", ControlsService.dragging)
                    x: ControlsService.offsetX(column)
                    y: ControlsService.offsetY(row)
                    width: Theme.centreCellWidth
                    height: Theme.centreCellHeight
                    radius: Theme.radiusMedium
                    color: Theme.surfaceIn(QsWindow.window)
                    opacity: 0.55
                }
            }
        }
    }
}
