// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C O N T R O L S   T R A Y                                              │
// │   block tray · shown while arranging the control centre                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../../theme"
import "../../../services"
import "../../../components"

// The card of what is off the control centre, on the bar's surface while it is
// being arranged, so a piece can be dragged from it onto the island within one
// window: the top row's buttons first, then the blocks. A click puts one in
// the first place there is.
//
// Every block at the smallest size it offers, which is the size it is added
// at, packed in the grid's own cells; it grows on the grid.
EditTray {
    id: root

    // Parent for the drag ghost (the bar's overlay), so it can cross the
    // island.
    required property Item host

    // Where the card stands, handed in by the bar: centred under the island,
    // or beside it from `homeLeft`, with as many columns as `room` takes and
    // `tall` high. It is neither moved nor resized: only the desktop's is.
    property real homeTop: 0
    property real homeLeft: -1
    property real room: 0
    property real tall: 0

    // The block, or the row's button, being dragged out of the card.
    property string pulling: ""
    property string pullingTop: ""

    title: Tr.t("Control centre")
    actions: [
        PillButton {
            anchors.verticalCenter: parent.verticalCenter
            text: Tr.t("Reset")
            confirm: true
            onClicked: ControlsService.restore()
        },
        PillButton {
            anchors.verticalCenter: parent.verticalCenter
            text: Tr.t("Done")
            active: true
            onClicked: ControlsService.edit(false)
        }
    ]

    // What a block is for, in the order the card shows them.
    groups: [
        { id: "controls", label: "Controls" },
        { id: "glance", label: "At a glance" },
        { id: "personal", label: "Personal" }
    ]
    readonly property var groupOf: ({
        connectivity: "controls", toggles: "controls", volume: "controls", brightness: "controls", media: "controls",
        appearance: "controls", session: "controls", shortcuts: "controls",
        clock: "glance", calendar: "glance", weather: "glance", notifications: "glance",
        notes: "personal", tasks: "personal", pet: "personal", games: "personal", impasto: "personal"
    })

    entries: ControlsService.catalogue.map(entry => {
        const shape = ControlsService.parse(root.smallest(entry.id))
        return { id: entry.id, name: entry.name, cols: shape.cols, rows: shape.rows,
            group: root.groupOf[entry.id] ?? "personal" }
    })
    unitWidth: Theme.centreCellWidth
    unitHeight: Theme.centreCellHeight
    unitGap: Theme.centreGutter
    // A block is drawn denser than a desktop widget, so it is shown larger
    // than the desktop's three quarters: at nine tenths, six across and five
    // down, the card opens at the desktop card's size. Beside a panel on a
    // narrow screen it shrinks until the widest block fits.
    readonly property bool beside: root.homeLeft >= 0
    startColumns: root.beside
        ? Math.max(1, Math.floor((root.room - 2 * root.pad + root.street) / root.strideX)) : 6
    startRows: 5
    leastFactor: 0.6
    factor: root.beside ? Math.min(0.9, (root.room - 2 * root.pad) / root.widestSpan) : 0.9
    homeX: root.beside ? root.homeLeft : (root.width - root.card.width) / 2
    homeY: root.homeTop
    fixed: true
    fixedHeight: root.beside ? root.tall : 0
    receiving: (ControlsService.dragging !== "" && ControlsService.landing === null)
        || (ControlsService.topHeld !== "" && ControlsService.topLanding === null && root.pullingTop === "")

    function smallest(id: string): string {
        return ControlsService.sizesFor(id)[0] ?? "2x2"
    }

    // Published as an item rather than a rectangle so the service maps points
    // into it on demand; the card moves, and the island may still be
    // animating when it is made.
    Binding {
        target: ControlsService
        property: "tray"
        value: root.card
    }

    Component.onDestruction: {
        ControlsService.tray = null
        ControlsService.landing = null
    }

    // ── BUTTONS ─────────────────────────────────────────────────────────────

    preface: Column {
        width: parent?.width ?? 0
        spacing: 0

        Item {
            width: parent.width
            height: root.headingHeight

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Tr.t("The top row")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.textMuted
            }
        }

        Flow {
            width: parent.width
            spacing: Theme.panelGap

            Repeater {
                model: ScriptModel {
                    values: ControlsService.topSpare.map(entry => entry.id)
                }

                Rectangle {
                    id: button

                    required property string modelData

                    readonly property var entry: ControlsService.topEntry(button.modelData)

                    width: Theme.controlHeight
                    height: width
                    radius: width / 2
                    z: buttonHover.hovered ? 1 : 0
                    color: buttonHover.hovered ? Theme.islandSurfaceHover : Theme.islandSurface
                    opacity: root.pullingTop === button.modelData ? 0.3 : 1

                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    Icon {
                        anchors.centerIn: parent
                        name: button.entry?.icon ?? ""
                        size: Theme.iconMedium
                    }

                    // What it is, over it.
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.top
                        anchors.bottomMargin: 6
                        visible: buttonHover.hovered && root.pullingTop === ""
                        width: tip.implicitWidth + 20
                        height: tip.implicitHeight + 10
                        radius: height / 2
                        color: Theme.islandRaised

                        Text {
                            id: tip

                            anchors.centerIn: parent
                            textFormat: Text.PlainText
                            text: Tr.t(button.entry?.label ?? "")
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                            color: Theme.text
                        }
                    }

                    HoverHandler {
                        id: buttonHover

                        cursorShape: root.pullingTop !== "" ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    }

                    TapHandler {
                        gesturePolicy: TapHandler.ReleaseWithinBounds
                        onTapped: ControlsService.placeTop(button.modelData, "right",
                            ControlsService.topRow.right.length)
                    }

                    DragHandler {
                        id: lift

                        target: null

                        onActiveChanged: {
                            if (lift.active) {
                                root.pullingTop = button.modelData
                                ControlsService.topHeld = button.modelData
                                root.aimTop(lift.centroid.scenePosition)
                                return
                            }
                            root.pullingTop = ""
                            ControlsService.dropTop()
                        }
                        onCentroidChanged: {
                            if (lift.active)
                                root.aimTop(lift.centroid.scenePosition)
                        }
                    }
                }
            }
        }
    }

    function aimTop(scene: point): void {
        const at = root.host.mapFromItem(null, scene.x, scene.y)
        carried.x = at.x - carried.width / 2
        carried.y = at.y - carried.height / 2
        ControlsService.topStrip?.aim(scene)
    }

    Rectangle {
        id: carried

        parent: root.host
        z: 100
        visible: root.pullingTop !== ""
        width: Theme.controlHeight
        height: width
        radius: width / 2
        color: Theme.accentFill

        Icon {
            anchors.centerIn: parent
            name: ControlsService.topEntry(root.pullingTop)?.icon ?? ""
            size: Theme.iconMedium
            active: true
            color: Theme.accentOn
        }
    }

    // ── PIECE ───────────────────────────────────────────────────────────────

    delegate: Item {
        id: tile

        required property var modelData

        readonly property string blockId: tile.modelData.id
        readonly property string size: root.smallest(tile.blockId)
        readonly property var box: ControlsService.pixels(tile.size)
        readonly property real factor: tile.width / tile.box.width
        readonly property bool pulled: root.pulling === tile.blockId

        x: tile.modelData.x
        y: tile.modelData.y
        width: tile.modelData.width
        height: tile.modelData.height

        Item {
            width: tile.box.width
            height: tile.box.height
            scale: tile.factor
            transformOrigin: Item.TopLeft

            BlockFace {
                anchors.fill: parent
                blockId: tile.blockId
                size: tile.size
                enabled: false
                opacity: tile.pulled ? 0.3 : 1
            }
        }

        HoverHandler {
            cursorShape: tile.pulled ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        }

        TapHandler {
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: ControlsService.add(tile.blockId)
        }

        DragHandler {
            id: pull

            target: null

            onActiveChanged: {
                if (pull.active) {
                    root.pulling = tile.blockId
                    root.aim(pull.centroid.scenePosition)
                    return
                }
                const spot = ControlsService.landing
                const blockId = root.pulling
                root.pulling = ""
                ControlsService.landing = null
                if (spot)
                    ControlsService.add(blockId, spot.col, spot.row)
            }

            onCentroidChanged: {
                if (pull.active)
                    root.aim(pull.centroid.scenePosition)
            }
        }
    }

    // ── GHOST ───────────────────────────────────────────────────────────────
    //
    // The dragged block at its landing size, over the island, with the landing
    // cell highlighted on the grid. Hidden while the pointer is over the card.
    function aim(scene: point): void {
        const board = ControlsService.board
        const at = root.host.mapFromItem(null, scene.x, scene.y)
        ghost.x = at.x - ghost.width / 2
        ghost.y = at.y - ghost.height / 2
        if (!board)
            return
        const pointer = board.mapFromItem(null, scene.x, scene.y)
        if (ControlsService.overTray(pointer.x, pointer.y)) {
            ControlsService.landing = null
            return
        }
        const corner = board.mapFromItem(root.host, ghost.x, ghost.y)
        const spot = ControlsService.nearestFree(
            ControlsService.cellX(corner.x), ControlsService.cellY(corner.y), ghost.size, "")
        ControlsService.landing = spot
            ? { col: spot.col, row: spot.row, size: ghost.size } : null
    }

    Item {
        id: ghost

        readonly property string size: root.smallest(root.pulling)
        readonly property var box: ControlsService.pixels(ghost.size)

        parent: root.host
        z: 100
        visible: root.pulling !== ""
        width: ghost.box.width
        height: ghost.box.height
        opacity: 0.9

        Rectangle {
            anchors.fill: parent
            anchors.margins: -8
            radius: Theme.radiusMedium + 8
            color: Theme.island
        }

        BlockFace {
            anchors.fill: parent
            blockId: root.pulling
            size: ghost.size
            enabled: false
        }
    }
}
