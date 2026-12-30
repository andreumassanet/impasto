// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C O N T R O L S   S C E N E                                            │
// │   the control centre whole, as its grid is arranged now                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"
import "../../bar/island/controls"

// The blocks themselves (`BlockFace`) on the panel they sit on. A tall grid
// runs off the foot rather than shrinking until nothing on it reads.
Item {
    id: root

    readonly property real wide: ControlsService.panelWidth
    readonly property real tall: ControlsService.panelHeight
    readonly property real zoom: Math.max(0.5, Math.min(0.62, (root.height - 14) / root.tall))

    Wallpaper { anchors.fill: parent }

    Item {
        width: root.width / root.zoom
        height: root.height / root.zoom
        scale: root.zoom
        transformOrigin: Item.TopLeft
        enabled: false

        Behavior on scale { Move {} }

        StageIsland {
            notched: true
            restWidth: root.wide
            restHeight: root.tall - pad
            corner: Theme.radiusLarge

            // The declared size carries its own padding.
            Item {
                y: -parent.y

                TopRow {
                    visible: ControlsService.topShown
                    x: Theme.panelPadding
                    y: Theme.panelPadding
                    width: root.wide - 2 * Theme.panelPadding
                    height: ControlsService.rowHeight
                    editing: false
                }

                Repeater {
                    model: ControlsService.blocks

                    BlockFace {
                        required property var modelData

                        readonly property var box: ControlsService.geometry(modelData)

                        x: Theme.panelPadding + box.x
                        y: root.tall - Theme.panelPadding - ControlsService.boardHeight + box.y
                        width: box.width
                        height: box.height
                        blockId: modelData.id
                        blockKey: modelData.key
                        size: ControlsService.sizeOf(modelData)
                    }
                }
            }
        }
    }
}
