// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D Y N A M I C   I S L A N D                                            │
// │   morphing centre capsule · hosts every island layer                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import Quickshell
import "../../theme"
import "../../services"
import "../island"
import "../../components"

// One capsule that changes shape to fit whatever it shows. IslandState picks
// the layer, this sizes the capsule for it, and a Loader swaps the contents;
// the shape animates while the contents cross-fade.
Rectangle {
    id: root

    // Settings is a separate window owned by `shell.qml`; the request is
    // passed up.
    signal settingsRequested()

    readonly property alias state: islandState
    readonly property bool expanded: islandState.expanded

    // The island is drawn on every screen; one of them is the one being
    // worked on (`Bar.live`) and the rest are this shape at rest. Only the
    // live one opens anything, and `IslandState` is where that is enforced.
    property bool active: true

    // While a note is open the island is the note: paper to the edge, with no
    // rim or padding.
    readonly property bool paper: islandState.openPanel === "notes" && NotesService.opened !== ""
    readonly property var paperNote: NotesService.entry(NotesService.opened)
    readonly property color paperColor: NotesService.paperOf(root.paperNote ? root.paperNote.tint : "yellow")
    readonly property int panelPad: root.paper ? 0 : Theme.panelPadding

    // Lit where a click does something: the clock at rest. Not at rest in the
    // one-capsule style, where the band and the island are one shape and
    // cannot light separately; not the glance, which is drawn on the black
    // with a player's controls of its own; not over panels, which have their
    // own controls; and not while `landing` from one.
    readonly property bool lit: hover.hovered && !root.landing
        && islandState.layer === islandState.layerModules && !root.hosted
    // The capsules' ground, a step up under the pointer.
    readonly property color surfaceColor: !root.lit ? Theme.islandGround
        : Theme.solid ? Theme.islandSurface : Theme.islandGroundLit

    // ── HOSTED ──────────────────────────────────────────────────────────────
    //
    // In the one-capsule style the bar draws a band behind the island and puts
    // the sides on it. This flag only changes what the island paints at rest;
    // once it shows more than the clock, the band morphs into it
    // (`Bar.islandTaken`).
    property bool hosted: false

    // Readouts a capsule tall, where the band has no room to grow for one.
    property bool slim: false

    // Width left between the bar's ends (`Bar.panelRoom`). Unconstrained by
    // default, so an island without a bar gets the size it asks for.
    property int roomForPanel: 100000

    // The screen the island is on, whose shape the overview's cells take.
    readonly property var screen: root.QsWindow.window?.screen ?? null

    // ── PANEL SIZES ─────────────────────────────────────────────────────────
    //
    // Declared rather than measured: the island has to reach its final shape
    // before the panel inside it is loaded.
    readonly property var panelSizes: ({
        controls:   { width: ControlsService.panelWidth, height: ControlsService.panelHeight },
        appearance: root.appearanceSize,
        palette:    root.appearanceSize,
        stats:      { width: Theme.panelWide, height: 538 },
        // Depends on the results when `launcherFits` is on.
        launcher:   { width: LauncherService.panelWidth,
                      height: LauncherService.panelHeight },
        wifi:       root.wifiSize,
        // The control centre's volume, opened out.
        sound:      root.soundSize,
        microphone: root.soundSize,
        nightlight: root.brightnessSize,
        power:      { width: SystemService.panelWidth, height: SystemService.panelHeight },
        record:     { width: RecorderService.panelWidth, height: RecorderService.panelHeight },
        brightness: root.brightnessSize,
        bluetooth:  root.bluetoothSize,
        session:    { width: Theme.panelWidth, height: Theme.panelTop + 62 + Theme.panelPadding },
        // A program asking for root (`PolkitService`).
        auth:       { width: Theme.panelWidth, height: 236 },
        machines:   { width: 860, height: VmService.panelHeight },
        // A row per server, from two to six before it scrolls.
        servers:    { width: ServersService.panelWidth, height: ServersService.panelHeight },
        screentime: { width: Theme.panelWide, height: ScreenTimeService.panelHeight },
        camera:     { width: CameraService.panelWidth, height: CameraService.panelHeight },
        player:     MediaService.available ? { width: Theme.panelWide, height: 330 }
            : { width: Theme.panelWidth, height: 160 },
        // Three rows, whatever the family has: the module's detail is it too.
        pet:        { width: PetService.panelWidth, height: PetService.panelHeight },
        // The shelf of cards, or the game being played at its own size.
        games:      GamesService.playing !== ""
            ? GamesService.panelSize(GamesService.playing)
            : { width: GamesService.shelfWidth, height: GamesService.shelfHeight },
        // Declared by their services, which the panels read back for layout.
        notes:      { width: NotesService.panelWidth, height: NotesService.panelHeight },
        board:      { width: TasksService.panelWidth, height: TasksService.panelHeight },
        // The key sheet's columns come from the compositor's bind list.
        keys:       { width: ShortcutService.sheetWidth, height: ShortcutService.sheetHeight },
        packages:   { width: PackagesService.panelWidth, height: PackagesService.panelHeight },
        module:     root.moduleSize,
        // A tray item's menu, a row per entry.
        tray:       { width: TrayService.menuWidth, height: TrayService.menuHeight },
        // The cells take the screen's shape, and the scratchpads' shelf comes
        // and goes under them.
        overview:   { width: HyprlandService.overviewWidth,
                      height: HyprlandService.overviewHeight(root.screen?.name ?? "", root.screen?.width ?? 1920) }
    })

    // Wi-Fi's page and Bluetooth's: the header, the radio's card, and a list
    // of three rows to seven before it scrolls.
    function radioHeight(rows: int): int {
        return Theme.detailBase + Theme.detailGap + Theme.detailHero
            + Theme.detailRows(Math.max(3, Math.min(7, rows)), Theme.rowHeight)
    }

    readonly property var wifiSize: ({
        width: Theme.panelWidth,
        height: root.radioHeight(NetworkService.networks.length - (NetworkService.wifiConnected ? 1 : 0))
    })
    readonly property var bluetoothSize: ({
        width: Theme.panelWidth,
        height: root.radioHeight(BluetoothService.devices.length)
            + (BluetoothService.unnamedCount > 0 ? Theme.fontSizeSmall + 14 : 0)
    })

    readonly property var soundSize: ({ width: AudioService.panelWidth, height: AudioService.panelHeight })
    readonly property var brightnessSize: ({
        width: BrightnessService.panelWidth, height: BrightnessService.panelHeight })

    // One panel under two names (its two strips), so switching between them
    // slides instead of rebuilding. Fits five strip tiles and the large one.
    readonly property var appearanceSize: ({ width: 940, height: 206 })

    // From the bar a page has no way back, and so no header.
    function headless(size: var): var {
        return { width: size.width, height: size.height - Theme.detailLead }
    }

    // A module's detail, or the page it opens (`DetailFace`).
    readonly property var moduleSize: ({
        network: root.wifiSize,
        bluetooth: root.bluetoothSize,
        volume: root.headless(root.soundSize),
        brightness: root.headless(root.brightnessSize)
    })[ModuleService.openId] ?? ModuleService.openSize(ModuleService.openId)

    readonly property var panelSize:
        root.panelSizes[islandState.openPanel] ?? root.panelSizes.controls

    // The bar's limit: the whole bar, or a spread bar's room between its
    // sides, which hide instead for a panel wider than that (`Bar.crowded`).
    readonly property int panelWidth: Math.min(root.panelSize.width, root.roomForPanel)
    readonly property int panelHeight: root.panelSize.height

    // One entry per layer: the capsule's size and the padding inside it.
    readonly property var layerSizes: ({
        modules:      { width: ModuleService.restWidth, height: Theme.capsuleHeight, padding: 0 },
        summary:      { width: ModuleService.summaryWidth,
                        height: ModuleService.summaryHeight,
                        padding: 0 },
        osd:          { width: root.slim ? Theme.osdSlim : Theme.osdWidth,
                        height: root.slim ? Theme.capsuleHeight : Theme.osdHeight,
                        padding: 0 },
        // Taller when the notification brings buttons.
        notification: { width: NotificationService.toastWidth,
                        height: NotificationService.toastHeight,
                        padding: NotificationService.toastPadding },
        panel:        { width: root.panelWidth, height: root.panelHeight, padding: Theme.panelPadding }
    })

    readonly property var size: root.layerSizes[islandState.layer] ?? root.layerSizes.modules

    // Off for the first frame so the island does not animate in from nothing
    // at startup.
    property bool animated: false

    // Attached, only the shape reaches up to the screen edge; the contents keep
    // their padding, so nothing already drawn moves.
    readonly property int notchPad: SettingsService.notched ? Theme.barTopMargin : 0

    // Panels built ahead of being opened.
    readonly property var kept: ["controls", "overview", "launcher", "session"]

    readonly property var layerComponents: ({
        modules: restLayer,
        summary: summaryLayer,
        osd: osdLayer,
        notification: notificationLayer
    })

    readonly property var panelComponents: ({
        controls: controlsPanel,
        appearance: appearancePanel,
        palette: appearancePanel,
        launcher: launcherPanel,
        wifi: networkDetail,
        sound: soundDetail,
        microphone: soundDetail,
        nightlight: brightnessDetail,
        power: powerDetail,
        record: recordDetail,
        brightness: brightnessDetail,
        bluetooth: bluetoothDetail,
        stats: statsPanel,
        overview: overviewPanel,
        session: sessionPanel,
        auth: authPanel,
        machines: machinesPanel,
        servers: serversPanel,
        screentime: screenTimePanel,
        camera: cameraPanel,
        player: mediaPanel,
        pet: petPanel,
        games: gamesPanel,
        notes: notesPanel,
        board: boardPanel,
        keys: keysPanel,
        packages: packagesPanel,
        module: moduleDetail,
        tray: trayMenu
    })

    function open(panel: string): void {
        // A card in the island asking for its piece's detail.
        if (panel === "media" || panel === "weather") {
            ModuleService.activate(panel)
            return
        }
        // Not a panel of its own: the control centre, being edited. After it
        // is built, since the one it replaces ends the editing as it goes.
        if (panel === "arrange") {
            islandState.open("controls")
            Qt.callLater(() => ControlsService.edit(true))
            return
        }
        islandState.open(panel)
    }

    function close(): void {
        islandState.close()
    }

    // Shortcuts toggle: the same key opens and closes.
    function toggle(panel: string): void {
        if (islandState.openPanel === panel)
            root.close()
        else
            root.open(panel)
    }

    // Under everything the island holds; a note's paper is not glass.
    GlassSheen {
        shape: root
        visible: Theme.glass && !root.paper && !root.hosted
        edges: !SettingsService.notched
    }

    IslandState {
        id: islandState

        active: root.active
    }

    // ── GLANCE ──────────────────────────────────────────────────────────────
    //
    // Hovering opens the summary after a short intent delay, leaving closes it
    // after a grace period, and a click opens the control centre. 80 ms is
    // under a perceptible wait but longer than a moving pointer spends
    // crossing the clock; the grace period stops a pointer on the edge from
    // flapping it open and shut.
    //
    // Re-entering cancels the close. A click holds the glance off until the
    // pointer leaves, so a just-dismissed panel is not replaced by the summary.
    // A HoverHandler rather than the MouseArea because it stays hovered over
    // the sides' own click targets.
    HoverHandler {
        id: hover
    }

    property bool summaryHeld: false

    readonly property bool restBusy: islandState.layer === islandState.layerModules
        && (collapsedLoader.item?.busy ?? false)

    readonly property bool canSummarise: SettingsService.islandSummary
        && root.active
        && !root.summaryHeld
        && !root.landing
        && ModuleService.openId === ""
        && (islandState.layer === islandState.layerModules
            || islandState.layer === islandState.layerSummary)

    onCanSummariseChanged: {
        if (!root.canSummarise)
            islandState.summary = false
    }

    onRestBusyChanged: {
        if (root.restBusy)
            dwell.stop()
        else if (hover.hovered && !islandState.summary)
            dwell.restart()
    }

    Timer {
        id: dwell
        interval: 80
        onTriggered: {
            if (hover.hovered && root.canSummarise && !root.restBusy)
                islandState.summary = true
        }
    }

    // Set while the island shrinks back to rest from a panel, detail,
    // notification or OSD: opening the glance mid-morph would turn the shape
    // round halfway. The glance's own close is not a landing, since re-entering
    // should reverse it.
    property bool landing: false
    property string lastLayer: islandState.layerModules

    Connections {
        target: islandState

        function onLayerChanged(): void {
            if (islandState.layer === islandState.layerModules
                    && root.lastLayer !== islandState.layerSummary
                    && root.lastLayer !== islandState.layerModules) {
                root.landing = true
                Qt.callLater(root.checkLanded)
            }
            root.lastLayer = islandState.layer
        }
    }

    onSettledChanged: root.checkLanded()

    // Also called deferred: with motion off `settled` never changes, and the
    // glance would stay blocked.
    function checkLanded(): void {
        if (!root.landing || !root.settled || islandState.layer !== islandState.layerModules)
            return
        root.landing = false
        if (hover.hovered && !islandState.summary)
            dwell.restart()
    }

    Timer {
        id: grace
        interval: 260
        onTriggered: {
            if (!hover.hovered)
                islandState.summary = false
        }
    }

    Connections {
        target: hover

        function onHoveredChanged(): void {
            if (hover.hovered) {
                grace.stop()
                if (!islandState.summary)
                    dwell.restart()
            } else {
                dwell.stop()
                grace.restart()
                root.summaryHeld = false
            }
        }
    }

    width: root.size.width
    height: root.size.height + root.notchPad

    // True once the morph has reached its target size.
    readonly property bool settled: root.width === root.size.width
        && root.height === root.size.height + root.notchPad
    // A pill at rest, a rounded card once it is taller than one. From the
    // size it is going to, so it has one clock.
    radius: Math.min(root.size.height / 2, Theme.radiusLarge)

    // In one capsule the band behind is the ground and covers the island
    // whole; a see-through island painted over it would double the glass.
    color: {
        if (root.paper)
            return root.paperColor
        if (root.hosted && !Theme.solid)
            return "transparent"
        return islandState.expanded ? Theme.islandGround : root.surfaceColor
    }
    border.color: Theme.islandRim

    // The glass's rim; solid black has none. Nor in the one-capsule style: at
    // rest the island's edges run through the band's interior, and while
    // growing the band is the outer edge. `Bar.qml` draws the outline over
    // both. Attached, `Bar.qml` draws it too, down the fillets and open along
    // the screen edge.
    border.width: Theme.solid || root.paper || root.hosted || SettingsService.notched ? 0 : 1
    clip: true

    // Attached, the upper corners go square: the curve is added outside the
    // island by NotchFillet, flaring away from it rather than cutting into it.
    // The share is what moves, never the corner: `radius` is already moving,
    // and a corner chasing it would land after the rest of the island.
    property real rounded: SettingsService.notched ? 0 : 1
    topLeftRadius: root.radius * root.rounded
    topRightRadius: root.radius * root.rounded

    Behavior on rounded {
        enabled: root.animated
        Move {}
    }

    Component.onCompleted: root.animated = true

    // One animated value per axis; everything the bar draws around the island
    // (band, sides, fillets) is derived from it. None of those gets its own
    // Behavior: animating a sum whose other term changes every frame restarts
    // on every change and settles late.
    Behavior on width {
        enabled: root.animated
        Move {}
    }
    Behavior on height {
        enabled: root.animated
        Move {}
    }
    Behavior on radius {
        enabled: root.animated
        Move {}
    }
    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

    // ── COLLAPSED ───────────────────────────────────────────────────────────

    // An Item, not a second rounded rectangle, so the hover light and the
    // click target cover the whole island.
    Item {
        id: capsule

        anchors.fill: parent
        opacity: islandState.expanded ? 0 : 1
        visible: opacity > 0

        Behavior on opacity {
            enabled: root.animated
            Fade { duration: Theme.durationFast }
        }

        // Declared before the layer so the layer's own controls (the media
        // play button) get clicks first; this still gets hover and the rest.
        MouseArea {
            id: capsuleMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.summaryHeld = true
                root.open("controls")
            }
        }

        Item {
            id: middle

            anchors.fill: parent

            // Fades each new layer in.
            Loader {
                id: collapsedLoader

                anchors.fill: parent
                // Attached, the contents are centred in the full height,
                // matching the bar's raised midline (`Bar.laneY`).
                anchors.topMargin: root.size.padding + root.notchPad / 2
                anchors.leftMargin: root.size.padding
                anchors.rightMargin: root.size.padding
                anchors.bottomMargin: root.size.padding + root.notchPad / 2
                sourceComponent: root.layerComponents[islandState.layer] ?? restLayer

                onSourceComponentChanged: fade.restart()

                Fade {
                    id: fade
                    target: collapsedLoader
                    property: "opacity"
                    from: 0
                    to: 1
                }
            }
        }
    }

    // ── EXPANDED ────────────────────────────────────────────────────────────

    // A FocusScope, so one Escape handler covers every panel. A plain Item
    // holding focus here would take it from the launcher's search field; a
    // scope delegates inward, so the field keeps the keyboard and unhandled
    // keys bubble up here. Nothing inside sets `focus: true` for the same
    // reason: on the Loader it takes focus from the field a frame after the
    // field asks for it.
    FocusScope {
        id: panelScope

        anchors.fill: parent
        focus: islandState.expanded

        Keys.onEscapePressed: root.close()

        PanelSlot {
            y: root.panelPad + root.notchPad
            animated: root.animated
            shown: islandState.expanded && !root.kept.includes(islandState.openPanel)
            width: root.panelWidth - 2 * root.panelPad
            height: root.panelHeight - 2 * root.panelPad
            active: shown
            sourceComponent: root.panelComponents[islandState.openPanel] ?? controlsPanel
        }

        // The ones a key opens all day are built before they are asked for, so
        // they are there from the island's first frame. Hidden, a panel reads
        // nothing (`Presence`), and a used one is replaced once the island is
        // back at rest, so each opens as new.
        Repeater {
            model: root.kept

            PanelSlot {
                id: keptSlot

                y: root.panelPad + root.notchPad
                animated: root.animated

                required property string modelData

                readonly property var size: root.panelSizes[keptSlot.modelData]
                property bool warm: false

                shown: islandState.openPanel === keptSlot.modelData
                width: Math.min(keptSlot.size.width, root.roomForPanel) - 2 * root.panelPad
                height: keptSlot.size.height - 2 * root.panelPad
                active: keptSlot.shown || (keptSlot.warm && root.active)
                sourceComponent: root.panelComponents[keptSlot.modelData]

                onShownChanged: {
                    if (keptSlot.shown)
                        renewal.stop()
                    else
                        renewal.restart()
                }

                Timer {
                    id: renewal

                    interval: 2 * Theme.durationIslandGone
                    running: true
                    onTriggered: {
                        if (root.expanded) {
                            renewal.restart()
                            return
                        }
                        keptSlot.warm = false
                        Qt.callLater(() => keptSlot.warm = true)
                    }
                }
            }
        }
    }

    // Swallows clicks on the panel background so they do not reach the
    // dismiss area covering the rest of the bar. On the control centre's
    // margin the right button arranges it, as it does between its blocks.
    MouseArea {
        anchors.fill: parent
        enabled: islandState.expanded
        acceptedButtons: Qt.AllButtons
        z: -1
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton && islandState.openPanel === "controls")
                ControlsService.edit(!ControlsService.editing)
        }
    }

    // ── LAYERS ──────────────────────────────────────────────────────────────

    Component {
        id: restLayer
        IslandRest {}
    }

    Component {
        id: summaryLayer
        IslandSummary {}
    }

    Component {
        id: moduleDetail
        DetailFace {
            moduleId: ModuleService.openId
            onClosed: root.close()
        }
    }

    Component {
        id: notificationLayer
        NotificationLayer {}
    }

    Component {
        id: osdLayer
        OsdLayer {
            icon: islandState.transientIcon
            label: islandState.transientLabel
            progress: islandState.transientProgress
            slim: root.slim
        }
    }

    Component {
        id: controlsPanel
        ControlsPanel {
            onClosed: root.close()
            onPanelRequested: panel => root.open(panel)
            // Settings is a window, not a panel: close the island, then pass
            // the request up.
            onSettingsRequested: {
                root.close()
                root.settingsRequested()
            }
        }
    }

    Component {
        id: appearancePanel
        AppearancePanel {
            page: islandState.openPanel === "palette" ? "palette" : "wallpaper"
            onClosed: root.close()
            // Up and Down switch strips by panel name, so `page` follows
            // `openPanel`.
            onPanelRequested: panel => root.open(panel)
        }
    }

    Component {
        id: launcherPanel
        LauncherPanel {
            onClosed: root.close()
            // `>` lists every panel, so the launcher hands the island over the
            // same way the control centre does.
            onPanelRequested: panel => root.open(panel)
            onSettingsRequested: {
                root.close()
                root.settingsRequested()
            }
        }
    }

    // Wi-Fi and Bluetooth are panels of their own rather than views inside the
    // control centre, because a panel's size is keyed on `openPanel`.
    Component {
        id: networkDetail
        NetworkDetail {
            onBack: root.open("controls")
            onPageRequested: panel => root.open(panel)
        }
    }

    Component {
        id: soundDetail
        SoundDetail { onBack: root.open("controls") }
    }

    Component {
        id: brightnessDetail
        BrightnessDetail { onBack: root.open("controls") }
    }

    Component {
        id: powerDetail
        PowerDetail { onBack: root.open("controls") }
    }

    Component {
        id: recordDetail
        RecordDetail {
            onBack: root.open("controls")
            onDone: root.close()
        }
    }

    Component {
        id: bluetoothDetail
        BluetoothDetail {
            onBack: root.open("controls")
            onPageRequested: panel => root.open(panel)
        }
    }

    Component {
        id: trayMenu
        TrayMenuPanel { onClosed: root.close() }
    }

    Component {
        id: statsPanel
        StatsPanel { onClosed: root.close() }
    }

    Component {
        id: mediaPanel
        MediaPanel { onClosed: root.close() }
    }

    Component {
        id: overviewPanel
        OverviewPanel { onClosed: root.close() }
    }

    Component {
        id: sessionPanel
        SessionPanel { onClosed: root.close() }
    }

    Component {
        id: authPanel
        AuthPanel {}
    }

    Component {
        id: machinesPanel
        MachinesPanel { onClosed: root.close() }
    }

    Component {
        id: serversPanel
        ServersPanel { onClosed: root.close() }
    }

    Component {
        id: screenTimePanel
        ScreenTimePanel { onClosed: root.close() }
    }

    Component {
        id: cameraPanel
        CameraPanel { onClosed: root.close() }
    }

    Component {
        id: petPanel
        PetPanel { onClosed: root.close() }
    }

    Component {
        id: gamesPanel
        GamesPanel { onClosed: root.close() }
    }

    Component {
        id: notesPanel
        NotesPanel { onClosed: root.close() }
    }

    Component {
        id: boardPanel
        BoardPanel { onClosed: root.close() }
    }

    Component {
        id: keysPanel
        KeysPanel { onClosed: root.close() }
    }

    Component {
        id: packagesPanel
        PackagesPanel { onClosed: root.close() }
    }

    // A module asking for a panel: the arcade's detail opening the arcade.
    Connections {
        target: ModuleService

        function onPanelRequested(panel: string): void {
            root.open(panel)
        }
    }
}
