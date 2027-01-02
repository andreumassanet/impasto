// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   O V E R V I E W   P A N E L                                            │
// │   workspace overview · live previews, keyboard navigation                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

import "../../theme"
import "../../services"
import "../../components"

// Workspaces in numbered order, each a scale model of the screen: every window
// is drawn at its real position and size divided by one factor, so a
// workspace's layout is recognisable at a glance.
//
// Thumbnails are live ScreencopyView captures of each toplevel, on every
// workspace. A hidden client gets no frame callbacks, but capturing a toplevel
// makes it draw again, so `render_unfocused` is not needed.
//
// Under them, while it is of any use, the shelf: a piece per scratchpad with
// the windows it holds, to click open, drop on and drag out of.
Item {
    id: root

    signal closed()

    // Every workspace up to the maximum, not only those with a dot on the bar;
    // per screen, every screen's.
    readonly property var ids: HyprlandService.overviewIds
    readonly property int count: root.ids.length
    readonly property int columns: HyprlandService.overviewColumns
    readonly property int gap: HyprlandService.overviewGap

    // The screen this panel is on. It decides the shape of a cell; what a cell
    // MODELS is the screen its own workspace is on, which is not always this
    // one (`areaOf`).
    readonly property var screen: root.QsWindow.window?.screen ?? null
    readonly property string screenName: root.screen?.name ?? ""
    readonly property int base: HyprlandService.baseOn(root.screenName)
    readonly property int activeId: HyprlandService.activeOn(root.screenName)
        || HyprlandService.activeId

    // The declared sizes (`HyprlandService.overviewHeight`), from the first
    // frame, so nothing is laid out again while the island grows round it.
    readonly property size cellSize: HyprlandService.overviewCell(root.screenName, root.screen?.width ?? 1920)

    // The area a workspace's own screen offers. One nobody has made yet is
    // modelled on this screen, since that is where it would be made. A
    // window's position is its real one, in the layout every screen shares, so
    // the wrong monitor would put every window outside the cell.
    function areaOf(workspaceId: int): rect {
        return HyprlandService.areaOn(HyprlandService.monitorOf(workspaceId) || root.screenName)
    }

    // Hyprland knows each window's workspace and the Wayland toplevel has its
    // pixels, but Hyprland's address is not a handle the Wayland side knows.
    // They are matched on app id, then title; two windows of the same app with
    // the same title share a thumbnail. `Hyprland.toplevels` would join them
    // properly but reports nothing on Hyprland 0.55.
    function toplevelFor(client: var): var {
        const entries = ToplevelManager.toplevels.values
        return entries.find(entry => entry.appId === client.class
                                  && entry.title === client.title)
            ?? entries.find(entry => entry.title === client.title)
            ?? null
    }

    // ── ARROWS AND ENTER ────────────────────────────────────────────────────
    //
    // The bar's layer surface has the keyboard while a panel is open, so the
    // overview reads arrows rather than swallowing them. It opens with the
    // ring on the current workspace, so Enter alone is a no-op.
    property int selectedId: 1
    // The scratchpad the ring is on instead, or "". The shelf is one row more
    // under the last.
    property string selectedPad: ""

    // The shelf gone, the ring is back on the workspaces.
    Connections {
        target: HyprlandService

        function onOverviewShelfChanged(): void {
            if (!HyprlandService.overviewShelf)
                root.selectedPad = ""
        }
    }

    function selectCell(workspaceId: int): void {
        root.selectedPad = ""
        root.selectedId = workspaceId
    }

    // Left and right by one, up and down by a row, wrapping modulo the count.
    // That also keeps a short last row in range, since the count need not
    // divide by the column count.
    function selectBy(delta: int): void {
        const at = Math.max(0, root.ids.indexOf(root.selectedId))
        root.selectCell(root.ids[(at + delta + root.count) % root.count])
    }

    function walk(delta: int): void {
        if (root.selectedPad === "") {
            root.selectBy(delta)
            return
        }
        const names = root.pads.map(pad => pad.name)
        const at = Math.max(0, names.indexOf(root.selectedPad))
        root.selectedPad = names[(at + delta + names.length) % names.length]
    }

    function climb(delta: int): void {
        const at = Math.max(0, root.ids.indexOf(root.selectedId))
        const column = at % root.columns
        if (root.selectedPad !== "") {
            const last = Math.floor((root.count - 1) / root.columns) * root.columns
            root.selectCell(root.ids[delta > 0 ? column : Math.min(root.count - 1, last + column)])
            return
        }
        const next = at + delta * root.columns
        if (HyprlandService.overviewShelf && (next < 0 || next >= root.count))
            root.selectedPad = root.pads[Math.floor(column * root.pads.length / root.columns)].name
        else
            root.selectBy(delta * root.columns)
    }

    function activate(): void {
        const pad = root.pads.find(entry => entry.name === root.selectedPad)
        if (pad)
            root.toggle(pad)
        else {
            HyprlandService.focus(root.selectedId)
            root.closed()
        }
    }

    function toggle(pad: var): void {
        root.closed()
        HyprlandService.toggleScratchpad(pad.name, pad.command ?? "")
    }

    Keys.onLeftPressed: root.walk(-1)
    Keys.onRightPressed: root.walk(1)
    Keys.onUpPressed: root.climb(-1)
    Keys.onDownPressed: root.climb(1)
    Keys.onReturnPressed: root.activate()
    Keys.onEnterPressed: root.activate()

    // Focus on open, or the arrows go to whatever had the keyboard before.
    // Escape bubbles up to the island.
    Presence {
        id: presence

        onBegan: {
            board.still()
            HyprlandService.loadClients()
            HyprlandService.loadMonitors()
            root.selectedPad = ""
            root.selectedId = root.ids.indexOf(root.activeId) >= 0 ? root.activeId : root.ids[0]
            scroller.reveal()
            root.forceActiveFocus()
        }
        onEnded: HyprlandService.carry(false)
    }

    Component.onCompleted: void ToplevelManager.toplevels

    // An application's icon, resolved as the dock resolves it.
    function iconOf(client: var): string {
        const windowClass = client.class || client.initialClass || ""
        const entry = DockService.entryOf(DockService.idFor(windowClass))
        return Theme.appIcon(entry ? entry.icon : windowClass.toLowerCase())
    }

    // ── GRID ────────────────────────────────────────────────────────────────

    Item {
        id: board

        x: Math.round((root.width - width) / 2)
        y: Theme.panelTop - Theme.panelPadding
        width: root.columns * (root.cellSize.width + root.gap) - root.gap
        height: HyprlandService.overviewRowsShown * (root.cellSize.height + root.gap) - root.gap

        // The box a cell's model is drawn into. The scale is a cell's own,
        // since the screens it models need not be the same size.
        readonly property real inset: HyprlandService.overviewInset
        readonly property real modelWidth: root.cellSize.width - 2 * board.inset
        readonly property real modelHeight: root.cellSize.height - 2 * board.inset

        // False while the panel opens and whenever the cells change size, so
        // the windows are drawn in their places instead of travelling to them,
        // and a pointer at rest does not take the ring.
        property bool settled: false
        readonly property size cell: root.cellSize

        onCellChanged: board.still()

        // Whatever moves next takes its place without being seen to.
        function still(): void {
            board.settled = false
            settle.restart()
        }

        readonly property Timer settle: Timer {
            id: settle

            interval: 120
            running: true
            onTriggered: board.settled = true
        }

        // The rows, scrolling by the wheel (or the arrows, which follow the
        // selection) once there are more than fit.
        Flickable {
            id: scroller

            anchors.fill: parent
            contentWidth: width
            contentHeight: Math.max(height, grid.height)
            clip: true
            interactive: grid.height > height
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            ScrollBar.vertical: ScrollBar {
                policy: grid.height > scroller.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                width: 6
            }

            // Brings the selected cell's row into view.
            function reveal(): void {
                const at = Math.max(0, root.ids.indexOf(root.selectedId))
                const top = Math.floor(at / root.columns) * (root.cellSize.height + root.gap)
                if (top < scroller.contentY)
                    scroller.contentY = top
                else if (top + root.cellSize.height > scroller.contentY + scroller.height)
                    scroller.contentY = top + root.cellSize.height - scroller.height
            }

            Connections {
                target: root

                function onSelectedIdChanged(): void { scroller.reveal() }
            }

            GridLayout {
                id: grid

                x: Math.max(0, (scroller.width - width) / 2)
                columns: root.columns
                rowSpacing: root.gap
                columnSpacing: root.gap

                Repeater {
                    model: root.count

                    Item {
                        id: cell

                        required property int index

                        readonly property int workspaceId: root.ids[cell.index]
                        readonly property bool focused: root.activeId === cell.workspaceId
                        readonly property bool selected: root.selectedPad === ""
                            && root.selectedId === cell.workspaceId
                        readonly property var windows: HyprlandService.clientsOn(cell.workspaceId)
                        readonly property bool empty: cell.windows.length === 0

                        // The screen this cell models, and one scale that fits it
                        // into the cell whichever way it runs out first.
                        readonly property rect area: root.areaOf(cell.workspaceId)
                        readonly property real factor: Math.min(
                            board.modelWidth / cell.area.width,
                            board.modelHeight / cell.area.height)

                        // The topmost window at a point on the real screen
                        // (floating above tiled, as drawn). Resolves drops without
                        // a DropArea in every thumbnail.
                        function windowAt(screenX: real, screenY: real, exclude: string): var {
                            const stack = cell.windows.slice().sort(
                                (a, b) => (a.floating ? 1 : 0) - (b.floating ? 1 : 0))
                            for (let i = stack.length - 1; i >= 0; i--) {
                                const client = stack[i]
                                if (client.address === exclude)
                                    continue
                                if (screenX >= client.at[0]
                                        && screenX <= client.at[0] + client.size[0]
                                        && screenY >= client.at[1]
                                        && screenY <= client.at[1] + client.size[1])
                                    return client
                            }
                            return null
                        }
                        readonly property bool lit: cellHover.containsMouse || dropTarget.containsDrag

                        Layout.preferredWidth: root.cellSize.width
                        Layout.preferredHeight: root.cellSize.height

                        // ── PICTURE ─────────────────────────────────────────────
                        //
                        // A ClippingRectangle clips the wallpaper and thumbnails
                        // to the cell's rounded border. `clip` is rectangular, and
                        // a layer mask would cost a texture per cell.
                        ClippingRectangle {
                            id: picture

                            anchors.fill: parent
                            // Border over the content. Otherwise the content item
                            // is inset by the border width, which shifts every
                            // window, and shifts them again when the border
                            // thickens on focus.
                            contentUnderBorder: true
                            radius: Theme.radiusMedium
                            color: Theme.island
                            // One ring, in two strengths of the accent: deep round
                            // the current workspace, bright round Enter's target.
                            // They coincide on open and separate on the first
                            // arrow press.
                            border.width: 2
                            border.color: cell.selected || dropTarget.containsDrag ? Theme.accentInk
                                : Qt.alpha(Theme.accentFill, cell.focused ? 1 : 0)

                            Behavior on border.color {
                                ColorAnimation { duration: Theme.durationFast }
                            }

                            // The wallpaper. The same picture in every cell, so Qt
                            // loads it once.
                            Image {
                                anchors.fill: parent
                                source: WallpaperService.currentWallpaper !== ""
                                    ? `file://${WallpaperService.currentWallpaper}` : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 480
                                opacity: cell.empty ? 0.62 : 0.3

                                Behavior on opacity { Fade {} }
                            }

                            // ── WINDOWS ─────────────────────────────────────────

                            Repeater {
                                model: ScriptModel {
                                    values: cell.windows
                                    objectProp: "address"
                                }

                                Item {
                                    id: thumb

                                    required property var modelData

                                    // Monitor coordinates, scaled.
                                    x: board.inset
                                        + (thumb.modelData.at[0] - cell.area.x) * cell.factor
                                    y: board.inset
                                        + (thumb.modelData.at[1] - cell.area.y) * cell.factor
                                    width: Math.max(8, thumb.modelData.size[0] * cell.factor)
                                    height: Math.max(8, thumb.modelData.size[1] * cell.factor)

                                    // Animate moves (swap, float, resize), but not
                                    // until the grid has settled.
                                    Behavior on x {
                                        enabled: board.settled
                                        Move {}
                                    }
                                    Behavior on y {
                                        enabled: board.settled
                                        Move {}
                                    }
                                    Behavior on width {
                                        enabled: board.settled
                                        Move {}
                                    }
                                    Behavior on height {
                                        enabled: board.settled
                                        Move {}
                                    }

                                    // Floating above tiled: the only stacking
                                    // information hyprctl reports.
                                    z: thumb.modelData.floating ? 2 : 1

                                    // Per-corner radius: a corner touching the
                                    // workspace's corner takes the cell's curve;
                                    // elsewhere it gets a small one.
                                    readonly property real gapL: thumb.x - board.inset
                                    readonly property real gapT: thumb.y - board.inset
                                    readonly property real gapR:
                                        cell.width - board.inset - (thumb.x + thumb.width)
                                    readonly property real gapB:
                                        cell.height - board.inset - (thumb.y + thumb.height)

                                    function corner(a: real, b: real): real {
                                        return Math.max(Theme.radiusCap,
                                                        Theme.radiusMedium - Math.max(a, b))
                                    }

                                    ClippingRectangle {
                                        id: frame

                                        anchors.fill: parent
                                        topLeftRadius: thumb.corner(thumb.gapL, thumb.gapT)
                                        topRightRadius: thumb.corner(thumb.gapR, thumb.gapT)
                                        bottomLeftRadius: thumb.corner(thumb.gapL, thumb.gapB)
                                        bottomRightRadius: thumb.corner(thumb.gapR, thumb.gapB)
                                        color: Theme.island
                                        // Drawn over the capture and only under
                                        // the pointer, so it never moves the edge
                                        // the thumbnail is scaled to.
                                        contentUnderBorder: true
                                        border.width: 2
                                        border.color: Qt.alpha(Theme.accentInk, windowHover.containsMouse ? 1 : 0)

                                        Behavior on border.color {
                                            ColorAnimation { duration: Theme.durationFast }
                                        }

                                        // A window resized while the overview is
                                        // open (a neighbour moved away) hands the
                                        // compositor a buffer of another size, and
                                        // a live capture ends on that failure
                                        // rather than following it. One that loses
                                        // its picture is started again.
                                        Loader {
                                            id: capture

                                            anchors.fill: parent

                                            readonly property Timer again: Timer {
                                                interval: Theme.durationFast
                                                onTriggered: {
                                                    capture.showing = false
                                                    capture.active = false
                                                    capture.active = true
                                                }
                                            }

                                            // Whether the capture shows a frame now,
                                            // and whether any capture here has, which
                                            // the still below holds.
                                            property bool showing: false
                                            property bool held: false

                                            // A new size is a capture about to fail:
                                            // the still holds from the moment
                                            // Hyprland reports it, and a fresh
                                            // capture starts once the window has
                                            // drawn at that size.
                                            readonly property string shape:
                                                thumb.modelData.size[0] + "x" + thumb.modelData.size[1]
                                            property bool resizing: false
                                            onShapeChanged: {
                                                capture.resizing = true
                                                capture.tries = 0
                                                capture.settle.restart()
                                            }
                                            readonly property Timer settle: Timer {
                                                interval: Theme.durationMorph
                                                onTriggered: capture.again.restart()
                                            }

                                            // Restarts spent on a capture that has
                                            // not shown a frame yet (below).
                                            property int tries: 0

                                            // A capture keeps its window drawing, so
                                            // there is none until the panel is seen.
                                            sourceComponent: presence.present ? shot : null

                                            Component {
                                                id: shot

                                                ScreencopyView {
                                                    id: view

                                                    captureSource: root.toplevelFor(thumb.modelData)
                                                    live: true
                                                    paintCursor: false
                                                    // Whole pixels of the size the frame
                                                    // settles at, so the compositor is not
                                                    // asked to rescale every frame.
                                                    constraintSize: Qt.size(
                                                        Math.max(1, Math.round(thumb.modelData.size[0] * cell.factor)),
                                                        Math.max(1, Math.round(thumb.modelData.size[1] * cell.factor)))
                                                    // A window carried to another cell
                                                    // starts a capture that can fail
                                                    // before its first frame. A few more
                                                    // tries; a window with nothing to draw
                                                    // stays blank after them.
                                                    Timer {
                                                        interval: Theme.durationMorph
                                                        running: !view.hasContent && capture.tries < 8
                                                        onTriggered: {
                                                            capture.tries += 1
                                                            capture.again.restart()
                                                        }
                                                    }

                                                    // The failure ends the capture without
                                                    // `stopped`; the picture going away is
                                                    // the sign.
                                                    property bool had: false
                                                    onHasContentChanged: {
                                                        if (had && !hasContent)
                                                            capture.again.restart()
                                                        had = hasContent
                                                        capture.showing = hasContent
                                                        if (hasContent) {
                                                            capture.held = true
                                                            capture.resizing = false
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        // The last frame, held while a capture
                                        // that lost its picture starts again, so
                                        // the gap is never a black hole.
                                        ShaderEffectSource {
                                            anchors.fill: parent
                                            sourceItem: capture
                                            hideSource: false
                                            live: capture.showing && !capture.resizing
                                            visible: !live && capture.held
                                        }

                                        // The app icon, for a window with no
                                        // capture, or none yet.
                                        Image {
                                            anchors.centerIn: parent
                                            width: Math.min(26, parent.width * 0.5)
                                            height: width
                                            visible: root.toplevelFor(thumb.modelData) === null
                                                || (!capture.held && !capture.showing)
                                            source: root.iconOf(thumb.modelData)
                                            sourceSize.width: 52
                                            sourceSize.height: 52
                                        }
                                    }

                                    WindowGrip {
                                        id: windowHover

                                        anchors.fill: parent
                                        client: thumb.modelData
                                        onTaken: pointer => {
                                            const at = thumb.mapToItem(root, 0, 0)
                                            ghost.x = at.x
                                            ghost.y = at.y
                                            ghost.width = thumb.width
                                            ghost.height = thumb.height
                                            ghost.hold = Qt.point(pointer.x - at.x, pointer.y - at.y)
                                        }
                                        onWalked: root.selectCell(cell.workspaceId)
                                        onChosen: {
                                            HyprlandService.focusWindow(thumb.modelData.address)
                                            root.closed()
                                        }
                                    }
                                }
                            }
                        }

                        // Which screen a row of workspaces belongs to, and which ten it
                        // is when the screen has more than one, on its first cell.
                        Rectangle {
                            visible: HyprlandService.manyBlocks && cell.index % 10 === 0
                            x: 8
                            y: 8
                            z: 6
                            width: chipText.implicitWidth + 14
                            height: 20
                            radius: height / 2
                            color: Qt.alpha(Theme.island, 0.85)

                            Text {
                                id: chipText

                                anchors.centerIn: parent
                                textFormat: Text.PlainText
                                text: HyprlandService.overviewBlocks[Math.floor(cell.index / 10)]?.label ?? ""
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLabel
                                font.weight: Font.Medium
                                color: Theme.textMuted
                            }
                        }

                        // The workspace number, only on empty cells; occupied ones
                        // are recognised by their windows. Hidden under the
                        // pointer. Opacity rather than `visible`, so it fades in
                        // when a cell empties.
                        Text {
                            anchors.centerIn: parent
                            textFormat: Text.PlainText
                            text: HyprlandService.numberOn(cell.workspaceId, HyprlandService.overviewBlocks[Math.floor(cell.index / 10)]?.screen ?? "")
                            font.family: Theme.fontDisplay
                            font.pixelSize: Math.round(cell.height * 0.44)
                            font.weight: Font.DemiBold
                            // Plain text colour; the frame already marks the
                            // focused workspace.
                            color: Theme.text
                            opacity: {
                                if (!cell.empty)
                                    return 0
                                return cell.lit ? 0.2 : 0.3
                            }
                            z: 4

                            Behavior on opacity { Fade {} }
                        }

                        // A click on the cell switches to it; windows on top take
                        // their own clicks first.
                        MouseArea {
                            id: cellHover

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            z: -1

                            // Hover moves the same ring as the arrows, so what is
                            // lit is what Enter does. `onPositionChanged` also
                            // fires when the item itself moves, which it does while
                            // the panel morphs open, so it is ignored until
                            // `board.settled`; otherwise the ring would land on
                            // whichever cell grew under a resting pointer.
                            onPositionChanged: {
                                if (board.settled)
                                    root.selectCell(cell.workspaceId)
                            }
                            onClicked: {
                                HyprlandService.focus(cell.workspaceId)
                                root.closed()
                            }
                        }

                        // One drop area per cell; where the drop lands decides
                        // what happens.
                        DropArea {
                            id: dropTarget

                            anchors.fill: parent

                            onDropped: dropped => {
                                const client = ghost.client
                                if (!client) {
                                    dropped.accept()
                                    return
                                }

                                // The pointer, back in monitor coordinates.
                                const screenX = cell.area.x
                                    + (dropped.x - board.inset) / cell.factor
                                const screenY = cell.area.y
                                    + (dropped.y - board.inset) / cell.factor

                                // Another workspace: just move it. Tiling decides
                                // the position; a floating window keeps its own.
                                if (client.workspace.id !== cell.workspaceId) {
                                    HyprlandService.moveClient(client.address, cell.workspaceId)
                                    dropped.accept()
                                    return
                                }

                                // Same workspace, floating: move it to exactly
                                // where it was dropped.
                                if (client.floating) {
                                    HyprlandService.moveFloating(client.address,
                                        Math.round(screenX - ghost.hold.x / cell.factor),
                                        Math.round(screenY - ghost.hold.y / cell.factor))
                                    dropped.accept()
                                    return
                                }

                                // Same workspace, tiled, dropped on another tiled
                                // window: swap them. Anywhere else, nothing to do.
                                const under = cell.windowAt(screenX, screenY, client.address)
                                if (under && !under.floating)
                                    HyprlandService.swapWindows(client.address, under.address)

                                dropped.accept()
                            }
                        }
                    }
                }
            }
        }
    }

    // ── SHELF ───────────────────────────────────────────────────────────────
    //
    // The scratchpads as joined pieces across the whole width, so it closes
    // the grid rather than hanging off it, and is an easy place to drop on.
    // The cells above do not move when it comes or goes; the island opens
    // under them.
    readonly property var pads: HyprlandService.overviewPads
    readonly property int padsAcross: HyprlandService.overviewPadsAcross

    Item {
        id: shelf

        x: board.x
        y: board.y + board.height + root.gap
        width: board.width
        height: HyprlandService.overviewShelfHeight
        visible: opacity > 0
        opacity: HyprlandService.overviewShelf ? 1 : 0

        Behavior on opacity { Fade {} }

        Repeater {
            model: root.pads.length

            Rectangle {
                id: pad

                required property int index

                readonly property var entry: root.pads[pad.index] ?? ({ name: "" })
                readonly property string workspace: `special:${pad.entry.name}`
                readonly property var windows: HyprlandService.specialClientsOf(pad.workspace)
                readonly property bool open: HyprlandService.specialOn(root.screenName) === pad.workspace
                readonly property color ink: pad.open ? Theme.accentInk : Theme.text

                // Its line, and the pieces that share it.
                readonly property int line: Math.floor(pad.index / root.padsAcross)
                readonly property int column: pad.index % root.padsAcross
                readonly property int lastLine: Math.floor((root.pads.length - 1) / root.padsAcross)
                readonly property int beside: pad.line < pad.lastLine ? root.padsAcross
                    : root.pads.length - pad.lastLine * root.padsAcross
                readonly property bool starts: pad.column === 0
                readonly property bool ends: pad.column === pad.beside - 1

                x: pad.column * (width + Theme.joinGap)
                y: pad.line * (height + Theme.joinGap)
                width: (shelf.width - (pad.beside - 1) * Theme.joinGap) / pad.beside
                height: Theme.controlHeight
                topLeftRadius: pad.starts && pad.line === 0 ? Theme.radiusMedium : Theme.radiusJoin
                topRightRadius: pad.ends && pad.line === 0 ? Theme.radiusMedium : Theme.radiusJoin
                bottomLeftRadius: pad.starts && pad.line === pad.lastLine ? Theme.radiusMedium : Theme.radiusJoin
                bottomRightRadius: pad.ends && pad.line === pad.lastLine ? Theme.radiusMedium : Theme.radiusJoin
                color: pad.open ? Theme.accentTint : Theme.surfaceIn(QsWindow.window)
                // Enter's target, and a drop's: the cells' ring.
                border.width: 2
                border.color: Qt.alpha(Theme.accentInk,
                    padDrop.containsDrag || root.selectedPad === pad.entry.name ? 1 : 0)

                Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                Behavior on border.color { ColorAnimation { duration: Theme.durationFast } }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: {
                        if (board.settled)
                            root.selectedPad = pad.entry.name
                    }
                    onClicked: root.toggle(pad.entry)
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 10

                    PadIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pad.windows.length === 0 && value !== ""
                        value: pad.entry.glyph ?? ""
                        size: Theme.iconMedium
                        color: pad.ink
                    }

                    // A window each, dragged like the ones above.
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pad.windows.length > 0
                        spacing: 4

                        Repeater {
                            model: ScriptModel {
                                values: pad.windows.slice(0, 4)
                                objectProp: "address"
                            }

                            Image {
                                id: held

                                required property var modelData

                                width: Theme.iconLarge
                                height: Theme.iconLarge
                                source: root.iconOf(held.modelData)
                                sourceSize: Qt.size(2 * width, 2 * height)
                                opacity: ghost.dragging && ghost.client?.address === held.modelData.address
                                    ? Theme.disabled : 1

                                WindowGrip {
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    client: held.modelData
                                    onTaken: pointer => {
                                        const area = HyprlandService.areaOn(root.screenName)
                                        const factor = board.modelWidth / area.width
                                        ghost.width = held.modelData.size[0] * factor
                                        ghost.height = held.modelData.size[1] * factor
                                        ghost.hold = Qt.point(ghost.width / 2, ghost.height / 2)
                                        ghost.x = pointer.x - ghost.hold.x
                                        ghost.y = pointer.y - ghost.hold.y
                                    }
                                    onChosen: root.toggle(pad.entry)
                                }
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: pad.windows.length > 4
                            textFormat: Text.PlainText
                            text: `+${pad.windows.length - 4}`
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.textMuted
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, pad.width / 3)
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: pad.entry.name === "scratchpad" ? Tr.t("Scratchpad")
                            : (pad.entry.label || pad.entry.name)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: pad.ink
                    }

                    // Its key, where there is room to say it.
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pad.beside < 6 && (pad.entry.keys ?? "") !== ""
                        spacing: 4

                        Repeater {
                            model: String(pad.entry.keys ?? "").split("+")

                            KeyCap {
                                required property string modelData

                                label: modelData.trim()
                                ground: pad.open ? Theme.accentTintHigh : Theme.surfaceHoverIn(QsWindow.window)
                            }
                        }
                    }
                }

                DropArea {
                    id: padDrop

                    anchors.fill: parent
                    onDropped: dropped => {
                        if (ghost.client && ghost.client.workspace?.name !== pad.workspace)
                            HyprlandService.moveClientToNamed(ghost.client.address, pad.workspace)
                        dropped.accept()
                    }
                }
            }
        }
    }

    // ── GHOST ───────────────────────────────────────────────────────────────
    //
    // One ghost for the whole panel, declared last so it passes over every
    // cell and the shelf, and no cell's mask clips it. It carries its own
    // capture of the toplevel, since one view cannot be in two places.
    Rectangle {
        id: ghost

        property var client: null
        property bool dragging: false
        // Where on it the pointer holds it, which is what lands on a target.
        property point hold: Qt.point(0, 0)

        onDraggingChanged: HyprlandService.carry(ghost.dragging)

        visible: ghost.client !== null && ghost.dragging
        radius: Theme.radiusSmall
        color: Theme.island
        border.color: Theme.accentInk
        border.width: 2
        opacity: 0.92
        z: 100

        Drag.active: ghost.visible
        Drag.source: ghost
        Drag.hotSpot.x: ghost.hold.x
        Drag.hotSpot.y: ghost.hold.y

        Image {
            anchors.centerIn: parent
            width: Theme.iconHuge
            height: Theme.iconHuge
            visible: !carried.hasContent
            source: ghost.client ? root.iconOf(ghost.client) : ""
            sourceSize: Qt.size(2 * width, 2 * height)
        }

        ScreencopyView {
            id: carried

            anchors.fill: parent
            anchors.margins: 2
            captureSource: ghost.client ? root.toplevelFor(ghost.client) : null
            live: true
            paintCursor: false
        }
    }

    // What the pointer does to a window, in a cell or on the shelf: drag it
    // away with the left button, close it with the right, float or tile it
    // with the middle one. The panel stays open for the last two.
    component WindowGrip: MouseArea {
        id: grip

        required property var client

        // Pressed, before it is known whether it is a drag: where the ghost
        // starts from is the owner's, given the pointer's place in the panel.
        signal taken(pointer: point)
        signal walked()
        signal chosen()

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

        // The ghost lives above everything. Inside a cell it would be clipped
        // by the cell's mask and stacked under every later cell.
        drag.target: ghost
        drag.threshold: 6
        // From where it was pressed, so what lands is what is under the pointer.
        drag.smoothed: false

        // Only the left button starts a drag; a middle press is a click.
        onPressed: mouse => {
            if (mouse.button !== Qt.LeftButton)
                return
            ghost.client = grip.client
            grip.taken(grip.mapToItem(root, mouse.x, mouse.y))
        }

        // Not shown on press, or a click would flash a copy of the window.
        onPositionChanged: {
            if (drag.active)
                ghost.dragging = true
            else if (board.settled)
                grip.walked()
        }

        onReleased: {
            if (drag.active)
                ghost.Drag.drop()
            grip.letGo()
        }
        onCanceled: grip.letGo()

        function letGo(): void {
            ghost.dragging = false
            ghost.client = null
        }

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                HyprlandService.closeWindow(grip.client.address)
            else if (mouse.button === Qt.MiddleButton)
                HyprlandService.toggleFloating(grip.client.address)
            else
                grip.chosen()
        }
    }
}
