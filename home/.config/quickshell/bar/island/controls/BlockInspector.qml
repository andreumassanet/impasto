// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B L O C K   I N S P E C T O R                                          │
// │   block inspector · size and tiles                                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../../theme"
import "../../../services"
import "../../../components"

// Opens beside a block clicked while the grid is being arranged: the sizes
// the block offers, drawn as cell footprints, and for the toggles block which
// switches it carries.
//
// Fills the grid so the card can go wherever there is room (right of the
// block, then left, then below) and so clicks on the card stay on it.
Item {
    id: root

    required property Item board

    readonly property string key: ControlsService.selected
    readonly property var block: ControlsService.entryOf(root.key)
    readonly property string blockId: root.block ? root.block.id : ""
    readonly property var entry: ControlsService.entry(root.blockId)
    readonly property var box: root.block
        ? ControlsService.geometry(root.block) : ({ x: 0, y: 0, width: 0, height: 0 })

    readonly property bool onToggles: root.blockId === "toggles"
    readonly property bool onShortcuts: root.blockId === "shortcuts"
    // The two blocks that carry a list chosen here.
    readonly property bool listed: root.onToggles || root.onShortcuts

    readonly property int cardWidth: 268
    readonly property int pad: 14
    readonly property int gap: 14

    Rectangle {
        id: card

        readonly property bool rightFits:
            root.box.x + root.box.width + root.gap + card.width <= root.board.width
        readonly property bool leftFits:
            root.box.x - root.gap - card.width >= 0

        x: card.rightFits ? root.box.x + root.box.width + root.gap
            : (card.leftFits ? root.box.x - root.gap - card.width
                : Math.max(0, Math.min(root.board.width - card.width, root.box.x)))
        y: Math.max(0, Math.min(root.board.height - card.height,
            card.rightFits || card.leftFits
                ? root.box.y : root.box.y + root.box.height + root.gap))

        width: root.cardWidth
        height: Math.min(column.implicitHeight + 2 * root.pad, root.board.height)
        radius: Theme.radiusMedium + 4
        // A step up from the island it lies over, in every style.
        color: Theme.islandSurface

        Behavior on x { Move { duration: Theme.durationMedium } }
        Behavior on y { Move { duration: Theme.durationMedium } }

        // A gap of the island's own ground, or the card merges with the blocks
        // under it, which are the same tone.
        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.margins: -Theme.panelGap
            radius: parent.radius + Theme.panelGap
            color: Theme.island
        }

        // Exclusive from the press, or the ground's tap underneath would close
        // the inspector.
        TapHandler {
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            gesturePolicy: TapHandler.ReleaseWithinBounds
        }

        // Scrolls on a grid shorter than what the block offers.
        Flickable {
            anchors.fill: parent
            anchors.margins: root.pad
            contentHeight: column.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: column

                width: parent.width
                spacing: 8

                // ── NAME ────────────────────────────────────────────────────────

                Text {
                    x: 4
                    height: Theme.controlSmall
                    verticalAlignment: Text.AlignVCenter
                    textFormat: Text.PlainText
                    text: root.entry ? Tr.t(root.entry.name) : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.DemiBold
                    color: Theme.text
                }

                // ── SIZE ────────────────────────────────────────────────────────
                //
                // Every size the block offers, as its footprint in cells. The
                // corner handle and the wheel do the same.

                Flow {
                    width: parent.width
                    spacing: 8

                    Repeater {
                        model: ControlsService.sizesFor(root.blockId)

                        Rectangle {
                            id: sizeTile

                            required property string modelData

                            readonly property var shape: ControlsService.parse(sizeTile.modelData)
                            readonly property bool current:
                                ControlsService.sizeOf(root.block) === sizeTile.modelData

                            width: Math.max(48, sizeTile.shape.cols * 11 + 16)
                            height: 52
                            radius: Theme.radiusSmall
                            color: sizeTile.current ? Theme.accentTint : Theme.islandSurfaceHover

                            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                            Rectangle {
                                anchors.centerIn: parent
                                width: sizeTile.shape.cols * 11
                                height: sizeTile.shape.rows * 5
                                radius: 3
                                color: sizeTile.current ? Theme.accentInk : Theme.textMuted
                            }

                            HoverHandler { cursorShape: Qt.PointingHandCursor }

                            TapHandler {
                                gesturePolicy: TapHandler.ReleaseWithinBounds
                                onTapped: ControlsService.setSize(root.key, sizeTile.modelData)
                            }
                        }
                    }
                }

                // ── TILES ───────────────────────────────────────────────────────
                //
                // The toggles block's switches, or the shortcuts block's buttons:
                // every one there is, ticked when it is on this block. A newly
                // ticked one goes to the end; the arrows reorder.

                Text {
                    x: 4
                    visible: root.listed
                    topPadding: 4
                    textFormat: Text.PlainText
                    text: root.onShortcuts ? Tr.t("Shortcuts") : Tr.t("Toggles")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                }

                Column {
                    visible: root.listed

                    width: parent.width

                    Repeater {
                        model: root.listed ? ControlsService.listRowsOf(root.key) : []

                        InspectorRow {
                            required property var modelData

                            readonly property var order: ControlsService.listKeysOf(root.key)

                            width: parent.width
                            icon: modelData.icon
                            label: Tr.t(modelData.label)
                            at: order.indexOf(modelData.key)
                            count: order.length
                            onToggled: ControlsService.toggleIn(root.key, modelData.key)
                            onNudged: delta => ControlsService.moveIn(root.key, modelData.key, delta)
                        }
                    }
                }
            }
        }
    }
}
