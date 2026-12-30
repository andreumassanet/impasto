// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C O N N E C T I V I T Y   B L O C K                                    │
// │   Wi-Fi over Bluetooth, joined · each opens its page                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../../theme"
import "../../../services"
import "../../../components"

// The two `ControlsService` toggles as one piece.
Column {
    id: root

    signal panelRequested(string panel)

    spacing: Theme.joinGap

    Presence { onBegan: NetworkService.refresh() }

    Repeater {
        model: ["wifi", "bluetooth"]

        QuickTile {
            required property string modelData
            required property int index

            readonly property var tile: ControlsService.tileOf(modelData)

            width: root.width
            height: (root.height - Theme.joinGap) / 2
            topLeftRadius: index === 0 ? Theme.radiusMedium : Theme.radiusJoin
            topRightRadius: topLeftRadius
            bottomLeftRadius: index === 0 ? Theme.radiusJoin : Theme.radiusMedium
            bottomRightRadius: bottomLeftRadius

            icon: tile.icon
            label: tile.label
            detail: tile.detail
            active: tile.active
            available: tile.available
            expandable: tile.expandable

            onToggled: tile.activate()
            onExpanded: root.panelRequested(tile.panel)
        }
    }
}
