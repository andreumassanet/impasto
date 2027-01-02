// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L A Y O U T   E D I T O R                                              │
// │   bar layout editor · preview and module catalogue                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

import "../theme"
import "../services"
import "../components"
import "../bar/widgets"
import "../bar/modules"
import "./stage"

// The bar drawn as it will look, with a card of what is not on it under it, as
// the control centre and the desktop have theirs. Clicking a piece on the card
// puts it on the right side; dragging one puts it on whichever half of the bar
// it is dropped over. On the bar a piece is dragged along it, across the
// island, or off it to remove it, and a click opens its rows: its own look,
// and Remove.
//
// The bar is rebuilt whenever the drop gap moves, which would destroy a piece
// that owned its own drag. So pieces are only drawn, and one MouseArea over
// the editor hit-tests, carries a copy and writes the lists on release.
Item {
    id: root

    // `{ id, shape, figure }` per piece (`SettingsService.barItems`), less
    // any piece no longer in the catalogue and the split it leaves loose, so
    // the next write drops both.
    readonly property var leftItems: SettingsService.tidy(SettingsService.barItems("left")
        .filter(item => ModuleService.placeable(item.id)))
    readonly property var rightItems: SettingsService.tidy(SettingsService.barItems("right")
        .filter(item => ModuleService.placeable(item.id)))

    signal partRequested(string part)

    // What shows something, the strip, the tray and the split first and then
    // the gauges, and what opens something.
    readonly property var catalogueGroups: {
        const gauges = []
        const readings = []
        for (const entry of ModuleService.catalogue) {
            if (!entry.bar)
                continue
            if (ModuleService.ringed.indexOf(entry.id) >= 0)
                gauges.push(entry.id)
            else
                readings.push(entry.id)
        }
        return [{ id: "modules", title: Tr.t("Modules"),
                    ids: ["workspaces", "tray", "split"].concat(gauges, readings) },
                { id: "buttons", title: Tr.t("Buttons"), ids: Object.keys(ModuleService.buttons) }]
    }

    // The half of the catalogue on the card, and what of it is off the bar.
    property string shelf: "modules"

    readonly property var spare: root.catalogueGroups.find(group => group.id === root.shelf).ids
        .filter(id => root.placeOf(id) === null)

    readonly property var catalogueIds:
        root.catalogueGroups.reduce((all, group) => all.concat(group.ids), [])

    readonly property var catalogueItems:
        root.catalogueIds.map(id => ({ id: id, shape: "", figure: "", when: "" }))

    readonly property string barStyle: SettingsService.barStyle
    readonly property bool unified: root.barStyle === "island" || root.barStyle === "bezel"
    // No capsules round the sides: in one capsule the band is their ground,
    // and bare they sit on the wallpaper.
    readonly property bool chromeless: root.unified || SettingsService.barSides === "bare"

    readonly property int tileHeight: Theme.capsuleHeight + 4
    // Under the bar, and over it: cut into the edge as the desk's is, or a
    // margin down.
    readonly property int stagePad: 52
    readonly property int stageTop: SettingsService.notched ? Theme.barTopMargin / 2 : Theme.barTopMargin
    readonly property int notchPad: SettingsService.notched ? Theme.barTopMargin : 0
    readonly property int sceneMargin: 12
    readonly property int bandPad: 10

    // ── THE DRAG ────────────────────────────────────────────────────────────

    property string held: ""
    property var heldItem: null
    property string heldFrom: ""
    property int heldIndex: -1
    property string overSide: ""
    property int overIndex: -1
    property bool moved: false
    property point pressedAt: Qt.point(0, 0)
    property point pointer: Qt.point(0, 0)

    // The piece whose figure is in a pill under it, in that style of hover.
    property Item peeked: null

    // ── PICKED PIECE ────────────────────────────────────────────────────────
    //
    // Identified by position, since the same piece can appear twice. Any move
    // clears the pick.

    property string pickedSide: ""
    property int pickedIndex: -1

    readonly property var picked: root.pickedSide === ""
        ? null : (root.listOf(root.pickedSide)[root.pickedIndex] ?? null)
    readonly property bool pickedModule: root.picked !== null
        && root.picked.id !== "workspaces" && root.picked.id !== "tray" && root.picked.id !== "split"
        && !ModuleService.isButton(root.picked.id)

    function pick(side: string, index: int): void {
        const again = root.pickedSide === side && root.pickedIndex === index
        root.pickedSide = again ? "" : side
        root.pickedIndex = again ? -1 : index
    }

    // Where a piece is on the bar, as { side, index }, or null. A split is a
    // seam and not a thing to find.
    function placeOf(id: string): var {
        for (const side of id === "split" ? [] : ["left", "right"]) {
            const index = root.listOf(side).findIndex(item => item.id === id)
            if (index >= 0)
                return { side: side, index: index }
        }
        return null
    }

    function unpick(): void {
        root.pickedSide = ""
        root.pickedIndex = -1
    }

    // On the list as drawn: a saved piece that has left the catalogue would
    // otherwise shift the look onto its neighbour. The write drops it, as
    // every write from here does. An empty value reverts that field to the
    // bar-wide setting.
    function setLook(changes: var): void {
        const items = root.listOf(root.pickedSide).slice()
        if (root.pickedIndex < 0 || root.pickedIndex >= items.length)
            return
        items[root.pickedIndex] = Object.assign({}, items[root.pickedIndex], changes)
        SettingsService.setBarZone(root.pickedSide, items)
    }

    function removePicked(): void {
        const items = root.listOf(root.pickedSide).slice()
        items.splice(root.pickedIndex, 1)
        const side = root.pickedSide
        root.unpick()
        SettingsService.setBarZone(side, items)
    }

    function listOf(side: string): var {
        return side === "left" ? root.leftItems
            : side === "right" ? root.rightItems : root.catalogueItems
    }

    // A side's list during a drag: the carried piece removed and a gap
    // inserted where it would land.
    function shown(side: string): var {
        const list = root.listOf(side).slice()
        if (root.held === "" || !root.moved)
            return list
        if (root.heldFrom === side)
            list.splice(root.heldIndex, 1)
        if (root.overSide === side)
            list.splice(Math.min(root.overIndex, list.length), 0,
                { id: "__gap", shape: "", figure: "", when: "" })
        return list
    }

    // Splits a side's list into what the bar draws: capsules of adjacent
    // modules, the workspace strip, and splits. Each piece keeps its index.
    function groupsOf(list: var): var {
        const out = []
        let chips = []
        const flush = () => {
            if (chips.length > 0)
                out.push({ kind: "chips", items: chips })
            chips = []
        }
        list.forEach((item, index) => {
            const piece = Object.assign({ index: index }, item)
            if (item.id === "split") {
                flush()
                out.push({ kind: "split", items: [piece] })
            } else if (item.id === "workspaces" || item.id === "tray") {
                flush()
                out.push({ kind: item.id, items: [piece] })
            } else {
                chips.push(piece)
            }
        })
        flush()
        return out
    }

    function nameOf(id: string): string {
        if (id === "workspaces")
            return Tr.t("Workspaces")
        if (id === "tray")
            return Tr.t("Tray")
        if (id === "split")
            return Tr.t("Split")
        if (ModuleService.isButton(id))
            return Tr.t(ModuleService.buttons[id].name)
        return Tr.t(ModuleService.entry(id).name)
    }

    // Every tile in the editor. Repeater delegates are children of their Row,
    // so the tree has to be walked.
    function tilesIn(item: var, out: var): var {
        for (const child of item.children) {
            if (child.isTile === true)
                out.push(child)
            else
                root.tilesIn(child, out)
        }
        return out
    }

    function tileAt(point: point): var {
        for (const tile of root.tilesIn(root, [])) {
            if (tile.isGap || !tile.visible || tile.ghost)
                continue
            const at = tile.mapFromItem(root, point.x, point.y)
            if (at.x >= 0 && at.y >= 0 && at.x < tile.width && at.y < tile.height)
                return tile
        }
        return null
    }

    function inside(item: var, point: point): bool {
        const at = item.mapFromItem(root, point.x, point.y)
        return at.x >= 0 && at.y >= 0 && at.x < item.width && at.y < item.height
    }

    // "left"/"right" by which half of the bar the pointer is over, "tray" for
    // the catalogue, or "".
    function sideAt(point: point): string {
        if (root.inside(stage, point))
            return scene.mapFromItem(root, point.x, point.y).x < scene.width / 2 ? "left" : "right"
        if (root.inside(tray, point))
            return "tray"
        return ""
    }

    // Insertion index: the tiles on that side whose centre is left of the
    // pointer.
    function indexIn(side: string, point: point): int {
        let count = 0
        for (const tile of root.tilesIn(scene, [])) {
            if (tile.side !== side || tile.isGap)
                continue
            if (tile.mapToItem(root, tile.width / 2, 0).x < point.x)
                count++
        }
        return count
    }

    function commit(): void {
        const left = root.leftItems.slice()
        const right = root.rightItems.slice()
        if (root.heldFrom === "left")
            left.splice(root.heldIndex, 1)
        if (root.heldFrom === "right")
            right.splice(root.heldIndex, 1)

        // Dropped outside: leave everything as it was.
        if (root.overSide === "")
            return
        // Catalogue to catalogue: nothing to do.
        if (root.heldFrom === "tray" && root.overSide === "tray")
            return

        if (root.overSide === "left")
            left.splice(root.overIndex, 0, root.heldItem)
        if (root.overSide === "right")
            right.splice(root.overIndex, 0, root.heldItem)

        SettingsService.setBarZone("left", left)
        SettingsService.setBarZone("right", right)
    }

    implicitHeight: column.implicitHeight

    ColumnLayout {
        id: column

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 10

        // ── THE BAR ─────────────────────────────────────────────────────────

        ClippingRectangle {
            id: stage

            Layout.fillWidth: true
            implicitHeight: Theme.capsuleHeight + root.stageTop + root.stagePad
            radius: Theme.radiusMedium
            color: Theme.islandSurface

            Wallpaper { anchors.fill: parent }

            // Highlights the half a carried piece would land in.
            Rectangle {
                readonly property bool shown: root.moved
                    && (root.overSide === "left" || root.overSide === "right")

                x: root.overSide === "right" ? parent.width / 2 : 0
                width: parent.width / 2
                height: parent.height
                color: Theme.accentFill
                opacity: shown ? 0.35 : 0

                Behavior on opacity { Fade { duration: Theme.durationFast } }
                Behavior on x { enabled: root.moved; Move {} }
            }

            // The bar at natural size, scaled down as a whole when it does not
            // fit.
            Item {
                id: scene

                readonly property real islandWidth: ModuleService.entry("clock").width
                readonly property real reach: Math.max(leftSide.implicitWidth, rightSide.implicitWidth)
                readonly property real half: scene.islandWidth / 2 + Theme.capsuleSpacing
                    + scene.reach + root.sceneMargin + (root.unified ? root.bandPad : 0)
                readonly property real natural: 2 * scene.half

                width: Math.max(stage.width, scene.natural)
                height: Theme.capsuleHeight
                x: (stage.width - scene.width) / 2
                y: root.stageTop * scene.scale
                transformOrigin: Item.Top
                scale: Math.min(1, stage.width / scene.natural)

                readonly property real middle: scene.width / 2

                // Single-capsule style: one band, sides at its ends.
                Rectangle {
                    id: band

                    visible: root.unified
                    readonly property real reach: scene.islandWidth / 2 + Theme.capsuleSpacing
                        + scene.reach + root.bandPad
                    x: root.barStyle === "bezel" ? 0 : scene.middle - reach
                    y: -root.notchPad / 2
                    width: root.barStyle === "bezel" ? scene.width : 2 * reach
                    height: Theme.capsuleHeight + root.notchPad
                    radius: root.barStyle === "bezel" ? 0 : Theme.capsuleHeight / 2
                    topLeftRadius: root.notchPad > 0 ? 0 : radius
                    topRightRadius: root.notchPad > 0 ? 0 : radius
                    color: Theme.islandGround
                    border.color: Theme.islandRim
                    border.width: Theme.glass && root.notchPad === 0 ? 1 : 0

                    GlassSheen { shape: band; visible: Theme.glass; edges: root.notchPad === 0 }
                }

                NotchFillet {
                    visible: root.notchPad > 0 && !root.unified
                    x: clockIsland.x - width
                    y: clockIsland.y
                    mirrored: true
                }

                NotchFillet {
                    visible: root.notchPad > 0 && !root.unified
                    x: clockIsland.x + clockIsland.width
                    y: clockIsland.y
                }

                Side {
                    id: leftSide

                    side: "left"
                    x: {
                        if (root.barStyle === "spread")
                            return root.sceneMargin
                        if (root.unified)
                            return scene.middle - scene.islandWidth / 2 - Theme.capsuleSpacing
                                - scene.reach
                        return scene.middle - scene.islandWidth / 2 - Theme.capsuleSpacing
                            - leftSide.implicitWidth
                    }
                }

                // The island at rest, with the real time on it.
                Rectangle {
                    id: clockIsland

                    x: scene.middle - scene.islandWidth / 2
                    y: -root.notchPad / 2
                    width: scene.islandWidth
                    height: Theme.capsuleHeight + root.notchPad
                    radius: Theme.capsuleHeight / 2
                    topLeftRadius: root.notchPad > 0 ? 0 : radius
                    topRightRadius: root.notchPad > 0 ? 0 : radius
                    // On glass the band is the ground and would double it.
                    color: root.unified && Theme.glass ? "transparent" : Theme.islandGround
                    border.color: Theme.islandRim
                    border.width: !Theme.glass || root.unified || root.notchPad > 0 ? 0 : 1

                    GlassSheen {
                        shape: clockIsland
                        edges: root.notchPad === 0
                        visible: Theme.glass && !root.unified
                    }

                    ClockModule {
                        anchors.fill: parent
                    }
                }

                Rectangle {
                    readonly property Item over: root.peeked

                    visible: over !== null
                    x: over ? over.mapToItem(scene, 0, 0).x + (over.width - width) / 2 : 0
                    y: Theme.capsuleHeight + 6
                    width: peekText.implicitWidth + 28
                    height: 30
                    radius: Theme.radiusSmall
                    color: Theme.islandGround
                    border.color: Theme.islandRim
                    border.width: Theme.glass ? 1 : 0

                    Text {
                        id: peekText

                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: root.peeked ? root.peeked.said : ""
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        font.features: ({ "tnum": 1 })
                        color: Theme.text
                    }
                }

                Side {
                    id: rightSide

                    side: "right"
                    x: {
                        if (root.barStyle === "spread")
                            return scene.width - root.sceneMargin - rightSide.implicitWidth
                        if (root.unified)
                            return scene.middle + scene.islandWidth / 2 + Theme.capsuleSpacing
                                + scene.reach - rightSide.implicitWidth
                        return scene.middle + scene.islandWidth / 2 + Theme.capsuleSpacing
                    }
                }
            }
        }

        // ── THE PICKED PIECE ────────────────────────────────────────────────
        //
        // Its own look, "" for the bar's. A button, the tray and a split have
        // none, and the strip's is its style, on the Workspaces part.

        SettingGroup {
            visible: root.picked !== null

            SettingRow {
                label: root.picked ? root.nameOf(root.picked.id) : ""

                Row {
                    spacing: 8

                    PillButton {
                        visible: root.picked !== null && root.picked.id === "workspaces"
                        text: Tr.t("Style")
                        icon: "right"
                        onClicked: root.partRequested("workspaces")
                    }

                    PillButton {
                        text: Tr.t("Remove")
                        icon: "trash"
                        warn: true
                        onClicked: root.removePicked()
                    }

                    RoundButton {
                        icon: "close"
                        size: Theme.controlSmall
                        ground: Theme.surfaceHoverIn(QsWindow.window)
                        onClicked: root.unpick()
                    }
                }
            }

            SettingRow {
                visible: root.pickedModule
                label: Tr.t("Shape")
                locked: root.picked !== null && ModuleService.ringed.indexOf(root.picked.id) < 0
                reason: Tr.t("Nothing it measures to draw as a ring")

                SegmentedControl {
                    options: [{ id: "", label: Tr.t("Like the bar") }].concat(
                        SettingsService.chipShapes.map(entry =>
                            ({ id: entry.id, label: Tr.t(entry.label) })))
                    current: root.picked ? root.picked.shape : ""
                    onSelected: id => root.setLook({ shape: id })
                }
            }

            SettingRow {
                visible: root.pickedModule
                label: Tr.t("Figure")

                SegmentedControl {
                    options: [{ id: "", label: Tr.t("Like the bar") }].concat(
                        SettingsService.chipFigures.map(entry =>
                            ({ id: entry.id, label: Tr.t(entry.label) })))
                    current: root.picked ? root.picked.figure : ""
                    onSelected: id => root.setLook({ figure: id })
                }
            }

            // Only for `ModuleService.runners`: on the bar always, or only
            // while running.
            SettingRow {
                visible: root.pickedModule && ModuleService.runners.indexOf(root.picked.id) >= 0
                label: Tr.t("When")

                SegmentedControl {
                    options: [{ id: "", label: Tr.t("Always") },
                              { id: "running", label: root.picked?.id === "keyboard"
                                  ? Tr.t("With two or more") : Tr.t("While it runs") }]
                    current: root.picked ? root.picked.when : ""
                    onSelected: id => root.setLook({ when: id })
                }
            }
        }

        // ── THE CATALOGUE ───────────────────────────────────────────────────

        Rectangle {
            id: tray

            Layout.fillWidth: true
            implicitHeight: shelves.implicitHeight + 24
            radius: Theme.radiusMedium
            color: root.moved && root.overSide === "tray" && root.heldFrom !== "tray"
                ? Theme.accentTint : Theme.surfaceIn(QsWindow.window)

            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

            Column {
                id: shelves

                x: 12
                y: 12
                width: parent.width - 24
                spacing: 10

                Item {
                    width: parent.width
                    height: halves.implicitHeight

                    SegmentedControl {
                        id: halves

                        options: root.catalogueGroups.map(group => ({ id: group.id, label: group.title }))
                        current: root.shelf
                        onSelected: id => root.shelf = id
                    }

                    Text {
                        anchors.left: halves.right
                        anchors.leftMargin: 16
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignRight
                        text: Tr.t("Drag them on or off the bar")
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textMuted
                    }
                }

                Grid {
                    id: grid

                    width: parent.width
                    columns: 4

                    Repeater {
                        model: root.spare

                        Entry {
                            required property string modelData

                            width: Math.floor(grid.width / grid.columns)
                            entryId: modelData
                            place: root.catalogueIds.indexOf(modelData)
                        }
                    }
                }
            }
        }
    }

    // `preventStealing`: the page is a Flickable, and a vertical drag down to
    // the catalogue would otherwise be taken as a scroll.
    MouseArea {
        anchors.fill: parent
        preventStealing: true
        cursorShape: root.held !== "" ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        onPressed: mouse => {
            const hit = root.tileAt(Qt.point(mouse.x, mouse.y))
            if (!hit) {
                // Clicking the bar's background clears the pick.
                if (root.inside(stage, Qt.point(mouse.x, mouse.y)))
                    root.unpick()
                mouse.accepted = false
                return
            }
            root.held = hit.entryId
            root.heldItem = root.listOf(hit.side)[hit.place]
            root.heldFrom = hit.side
            root.heldIndex = hit.place
            root.pressedAt = Qt.point(mouse.x, mouse.y)
            root.pointer = root.pressedAt
            root.moved = false
            root.overSide = hit.side
            root.overIndex = hit.place
        }

        onPositionChanged: mouse => {
            if (root.held === "")
                return
            root.pointer = Qt.point(mouse.x, mouse.y)
            if (!root.moved && Math.hypot(mouse.x - root.pressedAt.x, mouse.y - root.pressedAt.y) < 5)
                return
            root.moved = true
            root.overSide = root.sideAt(root.pointer)
            root.overIndex = root.overSide === "left" || root.overSide === "right"
                ? root.indexIn(root.overSide, root.pointer) : -1
        }

        onReleased: {
            if (root.held === "")
                return
            if (root.moved) {
                root.unpick()
                root.commit()
            } else if (root.heldFrom === "tray") {
                SettingsService.setBarZone("right", root.rightItems.concat([root.heldItem]))
            } else {
                root.pick(root.heldFrom, root.heldIndex)
            }
            root.held = ""
            root.moved = false
            root.overSide = ""
        }

        onCanceled: {
            root.held = ""
            root.moved = false
            root.overSide = ""
        }
    }

    // The copy under the pointer. Its width also sizes the drop gap.
    Piece {
        id: carried

        ghost: true
        visible: root.held !== "" && root.moved
        x: root.pointer.x - carried.width / 2
        y: root.pointer.y - carried.height / 2
        entryId: root.held !== "" ? root.held : "split"
        ownShape: root.heldItem ? root.heldItem.shape : ""
        ownFigure: root.heldItem ? root.heldItem.figure : ""
        opacity: 0.92
        z: 10
    }

    // ── SIDE ────────────────────────────────────────────────────────────────

    component Side: Row {
        id: lane

        property string side: ""

        readonly property var groups: root.groupsOf(root.shown(lane.side))

        height: Theme.capsuleHeight
        spacing: root.chromeless ? 14 : Theme.capsuleSpacing

        // Drop target for an empty side.
        Rectangle {
            visible: lane.groups.length === 0
            width: 64
            height: Theme.capsuleHeight
            radius: height / 2
            color: Theme.islandGround

            Text {
                anchors.centerIn: parent
                text: Tr.t("Empty")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.textMuted
            }
        }

        Repeater {
            model: lane.groups

            Item {
                id: group

                required property var modelData

                readonly property string kind: group.modelData.kind
                readonly property var items: group.modelData.items
                readonly property var pieces: group.items.filter(item => item.id !== "__gap")
                readonly property bool alone: group.kind === "chips" && group.pieces.length === 1

                // A lone ring is its own outline, as in `BarZone`.
                readonly property bool bare: group.alone
                    && !ModuleService.isButton(group.pieces[0].id)
                    && ModuleService.shapeOf(group.pieces[0].id, group.pieces[0].shape) === "ring"
                    && ModuleService.figureOf(group.pieces[0].figure) !== "on"

                readonly property int pad: root.chromeless || group.alone ? 0 : 4

                width: group.kind === "chips" ? chips.implicitWidth + 2 * group.pad
                    : group.kind === "split" ? seam.width : (strip.item ? strip.item.width : 0)
                height: Theme.capsuleHeight

                Rectangle {
                    id: capsule

                    anchors.fill: parent
                    visible: group.kind === "chips"
                    radius: height / 2
                    color: root.chromeless ? "transparent" : Theme.islandGround
                    border.color: Theme.islandRim
                    border.width: !Theme.glass || root.chromeless || group.bare ? 0 : 1

                    GlassSheen {
                        shape: capsule
                        visible: Theme.glass && !root.chromeless && !group.bare
                    }

                    Row {
                        id: chips

                        x: group.pad
                        height: Theme.capsuleHeight

                        Repeater {
                            model: group.kind === "chips" ? group.items : []

                            Chip {
                                required property var modelData

                                anchors.verticalCenter: parent.verticalCenter
                                entryId: modelData.id
                                ownShape: modelData.shape
                                ownFigure: modelData.figure
                                ownWhen: modelData.when ?? ""
                                place: modelData.index
                                side: lane.side
                                alone: group.alone
                            }
                        }
                    }
                }

                Seam {
                    id: seam

                    visible: group.kind === "split"
                    side: lane.side
                    place: group.kind === "split" ? group.items[0].index : -1
                }

                // The live workspace strip or tray, built only where the
                // layout has one.
                Loader {
                    id: strip

                    active: group.kind === "workspaces" || group.kind === "tray"
                    sourceComponent: group.kind === "tray" ? laneTray : laneStrip
                }

                Component {
                    id: laneStrip
                    Strip {
                        side: lane.side
                        place: group.items[0].index
                    }
                }

                Component {
                    id: laneTray
                    TrayTile {
                        side: lane.side
                        place: group.items[0].index
                    }
                }
            }
        }
    }

    // ── PIECES ──────────────────────────────────────────────────────────────

    // A module or button, drawn exactly as the bar draws it. The drop gap is
    // also a Chip: empty, filled with the accent's tint.
    component Chip: Item {
        id: chip

        property string entryId: ""
        property string ownShape: ""
        property string ownFigure: ""
        property string ownWhen: ""
        property int place: -1
        property string side: ""
        property bool alone: false
        property bool ghost: false

        readonly property bool isTile: !chip.isGap
        readonly property bool isGap: chip.entryId === "__gap"
        readonly property bool button: ModuleService.isButton(chip.entryId)
        readonly property string figure: ModuleService.figureOf(chip.ownFigure)
        readonly property bool picked: !chip.ghost && root.pickedSide === chip.side
            && root.pickedIndex === chip.place

        // Figure reveal as on the bar, but frozen during a drag so widths do
        // not shift under the pointer.
        property real reveal: {
            if (chip.figure === "on")
                return 1
            if (chip.figure === "hover" && hover.hovered && root.held === "" && !chip.pills)
                return 1
            return 0
        }

        // The figure drops in a pill under the piece instead of opening it.
        readonly property bool pills: chip.figure === "hover" && SettingsService.chipHover === "card"
        readonly property bool peeking: chip.pills && hover.hovered && root.held === ""
            && !chip.button && !chip.isGap && !chip.ghost
        readonly property string said: face.value === "" ? root.nameOf(chip.entryId)
            : `${root.nameOf(chip.entryId)} · ${face.value}`

        onPeekingChanged: {
            if (chip.peeking)
                root.peeked = chip
            else if (root.peeked === chip)
                root.peeked = null
        }

        Behavior on reveal {
            Fade { duration: Theme.durationFast }
        }

        width: chip.isGap ? carried.width : chip.button ? Theme.capsuleHeight : face.implicitWidth
        height: Theme.capsuleHeight

        // Dimmed when the bar would not show it right now: unavailable on
        // this machine, or set to show only while running.
        opacity: chip.isGap || chip.button || ModuleService.shows(chip.entryId, chip.ownWhen)
            ? 1 : 0.45

        HoverHandler { id: hover }

        // Behind the drop gap and the picked piece.
        Rectangle {
            anchors.fill: parent
            anchors.margins: chip.isGap ? 3 : 1
            visible: chip.isGap || chip.picked
            radius: height / 2
            color: chip.picked ? Theme.accentFill : Theme.accentTintHigh
        }

        Icon {
            anchors.centerIn: parent
            visible: chip.button
            name: chip.button ? ModuleService.buttons[chip.entryId].glyph : ""
            size: Theme.iconBar
        }

        ChipFace {
            id: face

            visible: !chip.button && !chip.isGap
            moduleId: chip.button || chip.isGap ? "" : chip.entryId
            shape: ModuleService.shapeOf(chip.entryId, chip.ownShape)
            alone: chip.alone
            reveal: chip.reveal
        }
    }

    // A split between two capsules. Picked, moved and removed like any piece.
    component Seam: Item {
        id: seamTile

        property string side: ""
        property int place: -1
        property bool ghost: false

        readonly property bool isTile: visible
        readonly property bool isGap: false
        readonly property string entryId: "split"
        readonly property bool picked: !seamTile.ghost && root.pickedSide === seamTile.side
            && root.pickedIndex === seamTile.place

        width: 10
        height: Theme.capsuleHeight

        Rectangle {
            anchors.centerIn: parent
            width: 2
            height: Math.round(Theme.capsuleHeight * 0.45)
            radius: 1
            color: seamTile.picked ? Theme.accentInk : Theme.textMuted
        }
    }

    // The live workspace strip.
    component Strip: Item {
        id: stripTile

        property string side: ""
        property int place: -1
        property bool ghost: false

        readonly property bool isTile: visible
        readonly property bool isGap: false
        readonly property string entryId: "workspaces"

        width: workspaces.implicitWidth
        height: Theme.capsuleHeight

        WorkspacesWidget {
            id: workspaces

            anchors.fill: parent
            chromeless: root.chromeless
        }

        // Over a strip with fills of its own, only a ring shows as picked.
        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            visible: !stripTile.ghost && root.pickedSide === stripTile.side
                && root.pickedIndex === stripTile.place
            radius: height / 2
            color: "transparent"
            border.color: Theme.accentInk
            border.width: 2
        }
    }

    // The live tray, or its glyph in a capsule while no application has an
    // icon in it, so the piece can still be seen and moved.
    readonly property string trayGlyph: "tray"

    component TrayTile: Item {
        id: trayTile

        property string side: ""
        property int place: -1
        property bool ghost: false

        readonly property bool isTile: visible
        readonly property bool isGap: false
        readonly property string entryId: "tray"
        readonly property bool empty: TrayService.items.length === 0

        width: trayTile.empty ? Theme.capsuleHeight : tray.implicitWidth
        height: Theme.capsuleHeight

        TrayWidget {
            id: tray

            anchors.fill: parent
            visible: !trayTile.empty
            chromeless: root.chromeless
            still: true
        }

        Rectangle {
            anchors.fill: parent
            visible: trayTile.empty
            radius: height / 2
            color: root.chromeless ? "transparent" : Theme.islandGround
            border.color: Theme.islandRim
            border.width: !Theme.glass || root.chromeless ? 0 : 1

            Icon {
                anchors.centerIn: parent
                name: root.trayGlyph
                size: Theme.iconBar
                color: Theme.textMuted
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            visible: !trayTile.ghost && root.pickedSide === trayTile.side
                && root.pickedIndex === trayTile.place
            radius: height / 2
            color: "transparent"
            border.color: Theme.accentInk
            border.width: 2
        }
    }

    // A standalone piece: the carried copy, and what sizes the drop gap.
    component Piece: Item {
        id: piece

        property string entryId: ""
        property string ownShape: ""
        property string ownFigure: ""
        property bool ghost: false

        readonly property bool module: piece.entryId !== "workspaces" && piece.entryId !== "tray"
            && piece.entryId !== "split"

        width: piece.module ? lone.width
            : piece.entryId === "split" ? 10 : (pieceStrip.item ? pieceStrip.item.width : 0)
        height: Theme.capsuleHeight

        Rectangle {
            anchors.fill: parent
            visible: piece.module || piece.entryId === "split"
            radius: height / 2
            color: Theme.accentFill
        }

        Chip {
            id: lone

            visible: piece.module
            ghost: true
            entryId: piece.module ? piece.entryId : ""
            ownShape: piece.ownShape
            ownFigure: piece.ownFigure
            alone: true
        }

        Seam {
            anchors.centerIn: parent
            visible: piece.entryId === "split"
            ghost: true
        }

        Loader {
            id: pieceStrip

            active: piece.entryId === "workspaces" || piece.entryId === "tray"
            sourceComponent: piece.entryId === "tray" ? pieceTray : pieceWorkspaces
        }

        Component {
            id: pieceWorkspaces
            Strip { ghost: true }
        }

        Component {
            id: pieceTray
            TrayTile { ghost: true }
        }
    }

    // A piece on the card: its mark, without its figure, and its name. No
    // ground until it is pointed at.
    component Entry: Rectangle {
        id: entry

        property string entryId: ""
        property int place: -1

        readonly property bool isTile: true
        readonly property bool isGap: false
        readonly property bool ghost: false
        readonly property string side: "tray"
        readonly property bool moduled: entry.entryId !== "workspaces" && entry.entryId !== "tray"
            && entry.entryId !== "split" && !ModuleService.isButton(entry.entryId)

        height: root.tileHeight
        radius: Theme.radiusSmall
        color: over.hovered && root.held === "" ? Theme.surfaceHoverIn(QsWindow.window) : "transparent"

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

        HoverHandler { id: over }

        Item {
            id: sign

            x: 4
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.capsuleHeight
            height: Theme.capsuleHeight

            ChipFace {
                anchors.centerIn: parent
                visible: entry.moduled
                moduleId: entry.moduled ? entry.entryId : ""
                reveal: 0
                width: entry.moduled ? implicitWidth : 0
            }

            Icon {
                anchors.centerIn: parent
                visible: ModuleService.isButton(entry.entryId) || entry.entryId === "tray"
                name: entry.entryId === "tray" ? root.trayGlyph
                    : visible ? ModuleService.buttons[entry.entryId].glyph : ""
                size: Theme.iconBar
            }

            Row {
                anchors.centerIn: parent
                visible: entry.entryId === "workspaces"
                spacing: 3

                Repeater {
                    model: [false, true, false]

                    Rectangle {
                        required property bool modelData
                        width: modelData ? 10 : 4
                        height: 4
                        radius: 2
                        color: modelData ? Theme.accentInk : Theme.indicatorDim
                    }
                }
            }

            Rectangle {
                anchors.centerIn: parent
                visible: entry.entryId === "split"
                width: 2
                height: 14
                radius: 1
                color: Theme.textMuted
            }
        }

        Text {
            anchors.left: sign.right
            anchors.leftMargin: 4
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: root.nameOf(entry.entryId)
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Medium
            color: Theme.text
        }
    }
}
