// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S H E L L                                                              │
// │   quickshell entry point · windows and top-level wiring                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

// Greyscale text: subpixel edges assume an opaque ground and fringe on a
// transparent surface.
//@ pragma Env QSG_DISTANCEFIELD_ANTIALIASING=gray

// Behind the application icons `IconService` reads: what that theme lacks.
//@ pragma IconTheme Papirus-Dark

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

import "./bar"
import "./capture"
import "./desktop"
import "./dock"
import "./lock"
import "./osk"
import "./services"
import "./settings"
import "./theme"

// Entry point: the windows, the services that must start at boot, and the
// wiring between services that may not reference each other.
ShellRoot {
    id: root

    // Singletons are built on first use. Each of these has to be running from
    // boot, not from the moment a panel first reads it.
    Component.onCompleted: {
        // Restores the saved palette.
        void ThemeService.activeId
        // Builds the launcher index ahead of the first open.
        void LauncherService.applications
        // Keeps history, so the graph has data before the panel opens.
        void StatsService.ready
        // Re-applies the animation preset and every other overridden
        // Hyprland option.
        void CompositorService.animationPreset
        // Re-applies the monitor arrangement kept for this set of screens.
        void MonitorService.loaded
        // Writes the profile's keys to keys.tsv for keybinds.lua.
        void ShortcutService.catalogue
        // Reads the user's name and face ahead of the first lock.
        void AccountService.user
        // Counts the time in each application from the start of the session.
        void ScreenTimeService.away
        // Registers the polkit agent, so a request is answered from the start.
        void PolkitService.asking
        // Probes for hyprpicker, so the first press is not the one that asks.
        void PickerService.available
        // Starts the clipboard watcher.
        void ClipboardService.count
        // Reads the virtual machines, one of which may be running from before.
        void VmService.loaded
        // Probes the monitor source, so the first take is not silent, and
        // picks up a take left running by a previous shell.
        void RecorderService.available
        // Says when a battery runs low or a disk fills up.
        void WarningService.told
        // Locks again if the shell died while locked.
        void LockService.session
        // Says when a network wants a login before it lets anything through.
        void NetworkService.portal
        // Changes the power profile with the charger.
        void SystemService.powerAvailable
        // Restores the night light and follows its hours.
        void SunsetService.available
        // Arms the idle monitors.
        void IdleService.lockAfter
        // Holds every sleep until the lock is up.
        void SessionService.sleepPending
        // Seeds the example profiles on a first install.
        void ProfileService.arrived
        // Lists the virtual camera, so a call can pick it.
        void CameraService.ready
    }

    // ── HELD NOTIFICATIONS ──────────────────────────────────────────────────
    //
    // They wait while the screen is shared or the window in front is full
    // screen: work on a second screen goes on hearing them. Let go a moment
    // later, so crossing between two full screen windows does not.
    readonly property bool occupied: SettingsService.holdNotifications
        && (PrivacyService.sharing || (ToplevelManager.activeToplevel?.fullscreen ?? false))

    onOccupiedChanged: {
        if (root.occupied)
            NotificationService.holding = true
        else
            letGo.restart()
    }

    Timer {
        id: letGo

        interval: 1500
        onTriggered: NotificationService.holding = root.occupied
    }

    Connections {
        target: NotificationService

        function onReleased(count: int, senders: var): void {
            NoticeService.say("held", {
                summary: count === 1 ? Tr.t("1 notification while you were busy")
                    : Tr.t("%1 notifications while you were busy").arg(count),
                body: senders.slice(0, 4).join(", "),
                icon: "impasto-bell",
                transient: true,
                actions: [{ id: "default", label: Tr.t("Show"),
                            run: () => root.island?.open("controls") }]
            })
        }
    }

    // ── SCREENS ─────────────────────────────────────────────────────────────
    //
    // Every surface is a Variants over the screens. A PanelWindow whose
    // ShellScreen is destroyed (output unplugged) does not recover when handed
    // a new one; Variants destroys and rebuilds the window with the list,
    // which does.

    // The island is the same bar on every screen, and one of them is LIVE: the
    // screen being worked on. It changes hands the moment the focus does —
    // nothing is created and nothing is destroyed, so the crossing costs no
    // frame and what is under the pointer is always what answers it. It waits
    // only while a panel is open, since moving then is a panel closing itself.
    // The primary is the fallback.
    property string islandName: MonitorService.effectivePrimaryName

    readonly property string wantedIslandName: {
        const focused = HyprlandService.focusedMonitor
        for (const screen of Quickshell.screens)
            if (screen.name === focused)
                return focused
        return MonitorService.effectivePrimaryName
    }

    onWantedIslandNameChanged: root.settleIsland()

    function settleIsland(): void {
        root.claimIsland(root.wantedIslandName)
    }

    // A bar saying the pointer is on it (`Bar.claimed`), which is the same
    // answer the compositor's focus gives a moment earlier — except when the
    // pointer was warped there rather than walked.
    function claimIsland(name: string): void {
        if (name === "" || root.islandName === name || (root.island?.expanded ?? false))
            return
        root.islandName = name
    }

    readonly property Connections islandRests: Connections {
        target: root.island

        function onExpandedChanged(): void {
            root.settleIsland()
        }
    }

    // `islandName` with a screen that is not plugged in resolved away, so an
    // output leaving never leaves every bar inert.
    readonly property string liveScreenName: {
        for (const screen of Quickshell.screens)
            if (screen.name === root.islandName)
                return root.islandName
        return MonitorService.effectivePrimaryName
    }

    // The live bar's island. Notifiable through `instances` and through each
    // bar's own `live`, so it follows the flag rather than a window.
    readonly property var island: {
        for (const bar of bars.instances)
            if (bar.live)
                return bar.island
        return null
    }

    // ── BARS ────────────────────────────────────────────────────────────────
    //
    // One bar per screen, exactly one of them live. A layer surface cannot
    // change output, so an island that moved would be a bar built from
    // nothing on the far screen, its clock and workspaces animating in over
    // the same drawing. Every screen carrying the whole bar, with one flag
    // deciding which is live, costs one transparent surface per screen and no
    // frames at all.

    // The space the bars keep, held per screen and never rebuilt, so swapping
    // one kind of bar for another moves no windows.
    Variants {
        model: Quickshell.screens

        BarReserve {
            required property var modelData

            screen: modelData
        }
    }

    Variants {
        id: bars

        model: Quickshell.screens

        Bar {
            required property var modelData

            screen: modelData
            live: modelData.name === root.liveScreenName

            onClaimed: root.claimIsland(modelData.name)
        }
    }

    // Widgets under the windows, on every screen: a row carries the screen it
    // is on, and every board has a grid of its own.
    Variants {
        model: Quickshell.screens

        Desktop {
            required property var modelData

            screen: modelData
        }
    }

    // A dock on every screen, each drawn or not by `dockEverywhere` and
    // which screen is live.
    Variants {
        model: Quickshell.screens

        Dock {
            required property var modelData

            screen: modelData
            live: modelData.name === root.liveScreenName

            // The dock cannot see the island, so it asks.
            onLauncherRequested: root.island?.toggle("launcher")
        }
    }

    // The screens' corners, rounded off only while the setting is on.
    Variants {
        model: SettingsService.screenCorners ? Quickshell.screens : []

        ScreenCorners {
            required property var modelData

            screen: modelData
            live: modelData.name === root.liveScreenName
        }
    }

    // Notes docked on the screen edges, on every screen, for the desktop's
    // reason. A deck is a row like a widget and carries its screen too.
    Variants {
        model: Quickshell.screens

        Deck {
            required property var modelData

            screen: modelData
        }
    }

    // What changed, on the side, while either setting puts it there.
    Variants {
        model: OsdService.levelStyle === "edge" || OsdService.noticeStyle === "edge" ? Quickshell.screens : []

        EdgeLevel {
            required property var modelData

            screen: modelData
            live: modelData.name === root.liveScreenName
        }
    }

    Osk {}

    // A normal window rather than an island panel, so the island stays
    // visible while its settings change.
    SettingsWindow {
        id: settingsWindow

        // The palette and wallpaper pickers live on the island.
        onPanelRequested: panel => root.island?.open(panel)
    }

    // The control centre's gear. The island has already closed itself.
    Connections {
        target: root.island

        function onSettingsRequested(): void {
            settingsWindow.open()
        }
    }

    Connections {
        target: DesktopService

        function onSettingsRequested(): void {
            root.island?.close()
            settingsWindow.open()
        }
    }

    // The bar's settings button, which closes the window it opened.
    Connections {
        target: ModuleService

        function onSettingsRequested(): void {
            root.toggleSettings()
        }
    }

    // A program asking for root opens the island on its request, and the
    // island closes once it is answered.
    Connections {
        target: PolkitService

        function onRequested(): void {
            root.island?.open("auth")
        }

        function onSettled(): void {
            if (root.island?.state.openPanel === "auth")
                root.island?.close()
        }
    }

    // Optional clipboard wipe on lock. Joined here so neither service depends
    // on the other. Password-manager copies are never stored in the first
    // place; this covers everything else.
    Connections {
        target: LockService

        function onLockedChanged(): void {
            if (LockService.locked && SettingsService.clipboardWipeOnLock)
                ClipboardService.wipe()
        }
    }

    // ext-session-lock. The bar is not on screen while it is up.
    LockScreen {}

    // A file changed under the shell reloads it, which would open a locked
    // session without a password. `shell reload` waits for the unlock.
    Binding {
        target: Quickshell
        property: "watchFiles"
        value: false
        when: LockService.locked || LockService.pendingCapture
    }

    // The lock screenshots the desktop before covering it, so it waits until
    // the island is collapsed and settled.
    Binding {
        target: LockService
        property: "shellQuiet"
        value: !root.island || (!root.island.expanded && root.island.settled)
    }

    // Global shortcuts: keybinds.lua binds a key to the name, and the action
    // lives here, so a new panel needs no compositor config.
    GlobalShortcut {
        name: "launcher"
        description: "Open the island launcher"
        onPressed: root.island?.toggle("launcher")
    }

    // ── SUPER ALONE ─────────────────────────────────────────────────────────
    //
    // Tap Super for the launcher, hold it for the workspace numbers, each
    // only while its setting is on (`superTapLauncher`, the strip's
    // `workspaceNumbersOnSuper`). `workspaceNumber` is
    // bound on the press of Super itself, and Hyprland sends its release when
    // the key comes up; `superTap` on the release
    // of Super with no other key pressed in between, which Hyprland decides.
    // A tap is short: a held Super that was let go does not open the launcher.
    readonly property int tapLimit: 600     // ms
    readonly property int tapMinimum: 40    // programs that send Super chords press and release within a few ms

    GlobalShortcut {
        name: "workspaceNumber"
        description: "Show the workspace numbers while Super is held"
        onPressed: {
            HyprlandService.superAt = Date.now()
            HyprlandService.superHeld = true
        }
        onReleased: {
            HyprlandService.superHeld = false
            superAtClear.restart()
        }
    }

    // The release of `superTap` can arrive before or after this one's own.
    Timer {
        id: superAtClear

        interval: 250
        onTriggered: HyprlandService.superAt = 0
    }

    GlobalShortcut {
        name: "superTap"
        description: "Open the launcher when Super is tapped"
        // Bound on release, and Hyprland sends a release bind's global as a
        // release alone.
        onReleased: {
            const held = Date.now() - HyprlandService.superAt
            if (!SettingsService.superTapLauncher)
                return
            if (HyprlandService.superAt === 0 || (held >= root.tapMinimum && held < root.tapLimit))
                root.island?.toggle("launcher")
        }
    }

    // ── CAPS LOCK ───────────────────────────────────────────────────────────
    //
    // The key is bound without being taken (`keybinds.lua`), so the shell
    // hears it. Hyprland updates the state it reports only as the key comes
    // up, so the press says the opposite of what was last read, and the
    // release reads it again and corrects it. The lock says it its own way.
    property bool capsOn: false

    function sayCaps(): void {
        OsdService.requested(root.capsOn ? "󰪛" : "󰬶",
            root.capsOn ? Tr.t("Caps Lock is on") : Tr.t("Caps Lock is off"), -1)
    }

    GlobalShortcut {
        name: "capsLock"
        description: "Say when Caps Lock turns on or off"
        onPressed: {
            capsSettle.stop()
            root.capsOn = !root.capsOn
            if (!LockService.locked)
                root.sayCaps()
        }
        onReleased: capsSettle.restart()
    }

    Timer {
        id: capsSettle

        interval: 80
        onTriggered: {
            capsReader.asked = true
            capsReader.running = true
        }
    }

    Process {
        id: capsReader

        // Whether a key asked, or only the start.
        property bool asked: false

        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const keyboards = JSON.parse(text).keyboards ?? []
                    const main = keyboards.find(keyboard => keyboard.main) ?? keyboards[0]
                    if (!main || main.capsLock === root.capsOn)
                        return
                    root.capsOn = main.capsLock
                    if (capsReader.asked && !LockService.locked)
                        root.sayCaps()
                } catch (error) {
                    console.warn("Cannot read the keyboards:", error)
                }
            }
        }
    }

    // ── LID ─────────────────────────────────────────────────────────────────
    //
    // Handled here rather than with `switch:` binds in Lua. MonitorService's
    // display profile is the one owner of whether the panel is lit, and it is
    // re-applied on hotplug and after config reloads. A `switch:` bind in the
    // same file as `hl.monitor()` calls is also silently not registered, and
    // a runtime monitor rule does not survive a reload.
    GlobalShortcut {
        name: "lidClosed"
        description: "The laptop lid was closed"
        onPressed: MonitorService.lid(true)
    }

    // Opening the lid is somebody sitting down: it wakes the lock, which
    // looks for them.
    GlobalShortcut {
        name: "lidOpened"
        description: "The laptop lid was opened"
        onPressed: {
            MonitorService.lid(false)
            LockService.rouse()
        }
    }

    GlobalShortcut {
        name: "controls"
        description: "Open the island quick controls"
        onPressed: root.island?.toggle("controls")
    }

    // The brightness keys act on the focused screen, which only the shell
    // knows how to dim. A held key repeats the press.
    GlobalShortcut {
        name: "brightnessUp"
        description: "Raise the focused screen's brightness"
        onPressed: BrightnessService.step(5)
    }

    GlobalShortcut {
        name: "brightnessDown"
        description: "Lower the focused screen's brightness"
        onPressed: BrightnessService.step(-5)
    }

    GlobalShortcut {
        name: "overview"
        description: "Open the workspace overview"
        onPressed: root.island?.toggle("overview")
    }

    GlobalShortcut {
        name: "stats"
        description: "Open the system statistics"
        onPressed: root.island?.toggle("stats")
    }

    GlobalShortcut {
        name: "session"
        description: "Open the session menu"
        onPressed: root.island?.toggle("session")
    }

    GlobalShortcut {
        name: "lock"
        description: "Lock the screen"
        onPressed: LockService.lock()
    }

    // An open panel holds the keyboard exclusively, which beats a normal
    // window, so the island closes first or the window cannot be typed in.
    function toggleSettings(): void {
        if (!settingsWindow.shown)
            root.island?.close()
        settingsWindow.toggle()
    }

    GlobalShortcut {
        name: "settings"
        description: "Open the settings window"
        onPressed: root.toggleSettings()
    }

    GlobalShortcut {
        name: "appearance"
        description: "Open the island appearance panel"
        onPressed: root.island?.toggle("appearance")
    }

    // Same panel, on the palette strip. Each name only closes from its own
    // strip.
    GlobalShortcut {
        name: "palette"
        description: "Open the island appearance panel on the palettes"
        onPressed: root.island?.toggle("palette")
    }

    GlobalShortcut {
        name: "pet"
        description: "Open the pet"
        onPressed: root.island?.toggle("pet")
    }

    GlobalShortcut {
        name: "games"
        description: "Open the games"
        onPressed: root.island?.toggle("games")
    }

    GlobalShortcut {
        name: "notes"
        description: "Open the notes"
        onPressed: root.island?.toggle("notes")
    }

    GlobalShortcut {
        name: "board"
        description: "Open the task board"
        onPressed: root.island?.toggle("board")
    }

    GlobalShortcut {
        name: "keys"
        description: "Show every key"
        onPressed: root.island?.toggle("keys")
    }

    // The key sheet in a window, beside the island's.
    KeysWindow {
        id: keysWindow
    }

    GlobalShortcut {
        name: "cheatsheetWindow"
        description: "Open the cheatsheet in a window"
        onPressed: {
            if (!keysWindow.shown)
                root.island?.close()
            keysWindow.toggle()
        }
    }

    GlobalShortcut {
        name: "zen"
        description: "Hide or show the bar"
        onPressed: SettingsService.set("barHidden", !SettingsService.barHidden)
    }

    GlobalShortcut {
        name: "osk"
        description: "Show or hide the on-screen keyboard"
        onPressed: OskService.toggle()
    }

    GlobalShortcut {
        name: "widgets"
        description: "Hide or show the desktop widgets"
        onPressed: SettingsService.set("desktopHidden", !SettingsService.desktopHidden)
    }

    // Unbound until a key is set in Settings › Keys: each opens what was
    // otherwise only reached with the pointer.
    GlobalShortcut {
        name: "widgetsEdit"
        description: "Arrange the desktop widgets"
        onPressed: DesktopService.edit(!DesktopService.editing)
    }

    GlobalShortcut {
        name: "media"
        description: "Open the media panel"
        onPressed: root.island?.toggle("player")
    }

    // Wi-Fi first; Bluetooth is its other tab.
    GlobalShortcut {
        name: "connectivity"
        description: "Open Wi-Fi, Bluetooth and Sound"
        onPressed: root.island?.toggle("wifi")
    }

    // Closes the notification on the island, telling its application.
    GlobalShortcut {
        name: "dismissNotification"
        description: "Dismiss the notification"
        onPressed: NotificationService.close()
    }

    GlobalShortcut {
        name: "game"
        description: "Turn game mode on or off"
        onPressed: {
            const on = !SettingsService.gameMode
            SettingsService.set("gameMode", on)
            OsdService.requested("󰺵", Tr.t(on ? "Game mode on" : "Game mode off"), -1)
        }
    }

    GlobalShortcut {
        name: "layout"
        description: "Cycle the layout"
        onPressed: CompositorService.cycleLayout()
    }

    GlobalShortcut {
        name: "packages"
        description: "Open the packages"
        onPressed: root.island?.toggle("packages")
    }

    GlobalShortcut {
        name: "machines"
        description: "Open the virtual machines"
        onPressed: root.island?.toggle("machines")
    }

    GlobalShortcut {
        name: "servers"
        description: "Open the development servers"
        onPressed: root.island?.toggle("servers")
    }

    GlobalShortcut {
        name: "screentime"
        description: "Open the screen time"
        onPressed: root.island?.toggle("screentime")
    }

    GlobalShortcut {
        name: "camera"
        description: "Open the camera effects"
        onPressed: root.island?.toggle("camera")
    }

    // The clipboard and the emoji are launcher modes: pressed again on that
    // mode it closes, pressed on another mode it switches. The query is set
    // before opening because with `launcherFits` the panel's height depends on
    // it, and the island is sized before the panel exists.
    function openLauncherOn(mode: string): void {
        const sigil = SettingsService.launcherPrefix(mode)
        const showing = root.island?.state.openPanel === "launcher"
        if (showing && LauncherService.query.startsWith(sigil)) {
            root.island?.close()
            return
        }
        LauncherService.query = sigil
        root.island?.open("launcher")
    }

    GlobalShortcut {
        name: "clipboard"
        description: "Open the launcher on the clipboard"
        onPressed: root.openLauncherOn("clipboard")
    }

    GlobalShortcut {
        name: "emoji"
        description: "Open the launcher on the emoji"
        onPressed: root.openLauncherOn("emoji")
    }

    // hyprpicker freezes a screenshot of the screen, so an open panel has to
    // finish closing before it starts.
    GlobalShortcut {
        name: "picker"
        description: "Pick a colour off the screen"
        onPressed: {
            const wasOpen = root.island?.expanded ?? false
            root.island?.close()
            PickerService.pick(wasOpen ? PickerService.settle : 0)
        }
    }

    // ── CAPTURE ─────────────────────────────────────────────────────────────
    //
    // `capture` opens the surface in its last mode; the others preset a shape
    // or destination and are unbound by default. The photo is taken with
    // whatever panel is open, so a panel can be captured.
    function capture(shape: string, to: string): void {
        CaptureService.open(shape, "photo", to, 0)
    }

    GlobalShortcut {
        name: "capture"
        description: "Open the capture surface"
        onPressed: CaptureService.open("", "", "", 0)
    }

    GlobalShortcut {
        name: "captureRegion"
        description: "Capture a region"
        onPressed: root.capture("region", "file")
    }

    GlobalShortcut {
        name: "captureWindow"
        description: "Capture a window"
        onPressed: root.capture("window", "file")
    }

    GlobalShortcut {
        name: "captureScreen"
        description: "Capture the whole screen"
        onPressed: root.capture("screen", "file")
    }

    GlobalShortcut {
        name: "captureEdit"
        description: "Capture a region and annotate it"
        onPressed: root.capture("region", "editor")
    }

    GlobalShortcut {
        name: "captureText"
        description: "Read a region as text"
        onPressed: root.capture("region", "text")
    }

    GlobalShortcut {
        name: "record"
        description: "Start or stop recording the screen"
        onPressed: {
            root.island?.close()
            RecorderService.toggle()
        }
    }

    // Always built rather than behind a Loader: creating a layer surface at
    // capture time flashes a black frame over the screen being captured. One
    // per screen, so every screen can take the capture.
    Variants {
        model: Quickshell.screens

        CaptureOverlay {
            required property var modelData

            screen: modelData
        }
    }

    // Region recording, joined here to keep the two services acyclic.
    Connections {
        target: CaptureService

        function onRecordRequested(shape: string, geometry: string): void {
            RecorderService.startAt(shape, geometry)
        }
    }

    // A new wallpaper re-derives the adaptive palette. Wired here so the
    // dependency runs one way: the theme knows about wallpapers, not the
    // reverse.
    Connections {
        target: WallpaperService

        function onApplied(path: string): void {
            ThemeService.reloadAdaptiveColors()
        }
    }

    // ── IPC ─────────────────────────────────────────────────────────────────
    //
    // Everything the impasto command and `qs ipc call` can reach. Every
    // palette push hangs off WallpaperService.applied, which only fires
    // inside this process, so the file manager's "Set as Wallpaper" comes in
    // here too:
    //   qs ipc call wallpaper set <path>
    Commands {
        island: root.island
    }

}
