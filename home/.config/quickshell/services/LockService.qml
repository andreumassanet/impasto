// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K   S E R V I C E                                                │
// │   session lock state · background capture and authentication             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

import "../theme"

// Locks the session through ext-session-lock instead of an external locker,
// so the desktop can stay on screen behind the lock, blurred.
//
// The screenshot is a grim process rather than a ScreencopyView because it
// has to finish before the lock surface is mapped. It goes to the runtime
// directory (tmpfs, user-only) and is deleted on unlock.
//
// The password is handed straight to PAM's `respond` and never stored past
// the field it is typed in, which every screen shares and which empties on
// sending, on rest and on unlock. A face
// is a second PAM conversation beside it, where `./setup face` has put howdy.
Singleton {
    id: root

    property bool locked: false

    // `locked` is the request; this is the compositor confirming the screen
    // is covered.
    property bool secure: false

    property bool authenticating: false
    property string message: ""
    property bool failed: false

    // From the moment the lock is answered until the surface has let go of
    // the desktop; `locked` falls after it.
    property bool leaving: false

    // Two stages, shared by every screen: at rest the clock alone, awake the
    // account, the field and the power buttons. A key or a click wakes it,
    // Escape or a while untouched puts it back.
    property bool awake: false

    // What is typed, one field for every screen: each surface shows it and
    // writes to it, so the dots are the same wherever the keyboard is.
    property string typed: ""

    // A drawing for every character typed, picked at random and never twice
    // in a row. They outlive the password: it is gone once it is sent, and
    // they stay until it is answered.
    readonly property ListModel signs: ListModel {}
    readonly property var drawings: ["palette", "brush", "drop", "star", "moon",
        "leaf", "bolt", "cloud", "paw", "music"]
    property bool signsHeld: false

    onTypedChanged: {
        if (root.signsHeld) {
            if (root.typed === "")
                return
            root.dropSigns()
        }
        while (root.signs.count > root.typed.length)
            root.signs.remove(root.signs.count - 1)
        while (root.signs.count < root.typed.length) {
            const last = root.signs.count > 0 ? root.signs.get(root.signs.count - 1).drawing : ""
            const rest = root.drawings.filter(name => name !== last)
            root.signs.append({ drawing: rest[Math.floor(Math.random() * rest.length)] })
        }
    }

    function dropSigns(): void {
        root.signsFade.stop()
        root.signsHeld = false
        root.signs.clear()
    }

    // Long enough to be seen refused.
    readonly property Timer signsFade: Timer {
        interval: 600
        onTriggered: root.dropSigns()
    }

    // How long an awake screen waits untouched before going back to its
    // clock.
    readonly property int awakeFor: 30000

    function rouse(): void {
        if (!root.locked || root.leaving)
            return
        root.awake = true
        root.drowse.restart()
        root.wake()
    }

    // Surfaces clear their field when this falls, and a scan under way stops.
    function rest(): void {
        root.drowse.stop()
        root.awake = false
        root.typed = ""
        root.dropSigns()
        if (root.face.active)
            root.face.abort()
        root.faceScanning = false
        root.failed = false
        root.message = ""
    }

    readonly property Timer drowse: Timer {
        interval: root.awakeFor
        // A password being checked is not a screen left alone.
        onTriggered: root.authenticating ? root.drowse.restart() : root.rest()
    }

    readonly property string shotDirectory:
        `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/quickshell`

    // One picture per screen, named by its output, so each surface shows
    // its own screen rather than all of them squeezed into one.
    function shotPath(output: string): string {
        return `${root.shotDirectory}/lock-${output}.jpg`
    }

    // Bumped per capture so the Image source changes and Qt does not serve
    // the previous lock's cached frame.
    property int shotSerial: 0
    property bool shotReady: false

    // Empty when that screen's capture failed, and the surface stays black.
    function shotSource(output: string): string {
        if (root.wallpaperSource !== "")
            return root.wallpaperSource
        return root.shotReady && output
            ? `file://${root.shotPath(output)}?v=${root.shotSerial}` : ""
    }

    // With `lockGround: wallpaper`, the wallpaper stands behind the lock in
    // place of the screenshot. No screenshot is taken, and a wallpaper that
    // does not load leaves the island's black: nothing that was open ever
    // shows.
    property string wallpaperSource: ""

    // The wallpaper as it was when the screen locked, for a living ground.
    property string liveSource: ""
    readonly property bool live: SettingsService.lockGround !== "desktop"
        && SettingsService.lockGround !== "wallpaper"

    signal unlocked()

    // ── LOCKING ─────────────────────────────────────────────────────────────

    // False while a panel is still on screen and would end up in the
    // screenshot. Bound in `shell.qml`, which can see the bar.
    property bool shellQuiet: true

    property bool pendingCapture: false

    function lock(): void {
        if (root.locked)
            return
        root.prepare()
        if (SettingsService.lockGround === "wallpaper") {
            root.wallpaperSource = root.liveSource
            root.engage()
            return
        }
        // Capture first, surface second — and only once the island has
        // closed, or the screenshot shows the panel the lock came from.
        root.pendingCapture = true
        root.attemptCapture()
    }

    function prepare(): void {
        root.message = ""
        root.failed = false
        root.leaving = false
        root.rest()
        root.faceScanning = false
        root.faceMatched = false
        root.faceCheck.running = true
        FaceService.refresh()
        root.shotReady = false
        const wallpaper = WallpaperService.currentWallpaper
        root.liveSource = wallpaper !== "" ? DesktopService.urlOf(wallpaper) : ""
        root.wallpaperSource = ""
    }

    // The screen is covered and the password is asked for.
    function engage(): void {
        root.locked = true
        root.marker.setText(root.session)
        root.faceMisses = 0
        root.faceQuietUntil = 0
        root.begin()
    }

    // ── AFTER A CRASH ───────────────────────────────────────────────────────
    //
    // The compositor keeps the screens covered when the shell dies while
    // locked, with nothing to type in. A shell started again finds its mark
    // and locks at once. The mark names the compositor's session, since the
    // directory can outlive it.
    readonly property string session: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "session"

    readonly property FileView marker: FileView {
        path: `${root.shotDirectory}/locked`
        blockLoading: true
        blockWrites: true
        printErrors: false
    }

    property bool recovered: false

    Component.onCompleted: {
        if (root.marker.text().trim() !== root.session)
            return
        console.warn("The shell ended while the screen was locked; locking it again.")
        root.recovered = true
        root.prepare()
        root.engage()
    }

    // The wallpaper is not known yet when a new shell locks. There is no
    // desktop to photograph, so it is the ground whatever the setting.
    readonly property Connections recoveredGround: Connections {
        target: root.recovered && root.locked ? WallpaperService : null
        function onCurrentWallpaperChanged(): void {
            root.liveSource = DesktopService.urlOf(WallpaperService.currentWallpaper)
            if (!root.live)
                root.wallpaperSource = root.liveSource
        }
    }

    // Asked for while locked, when it would take the lock down with it.
    property bool reloadOwed: false
    onLockedChanged: {
        if (!root.locked && root.reloadOwed)
            Quickshell.reload(false)
    }

    // The compositor took the lock away; nobody has unlocked.
    function lost(): void {
        console.warn("The compositor ended the lock; the screen is not covered.")
        root.locked = false
        root.rest()
        root.forget()
    }

    function attemptCapture(): void {
        if (!root.pendingCapture)
            return
        if (!root.shellQuiet) {
            root.settleFrame.stop()
            root.quietGiveUp.restart()
            return
        }
        root.settleFrame.restart()
    }

    onShellQuietChanged: root.attemptCapture()

    // grim reads the compositor, not this scene graph, and there is no signal
    // for "the frame is on screen": two frames at 60 Hz.
    readonly property Timer settleFrame: Timer {
        interval: 32
        onTriggered: root.beginCapture()
    }

    // Lock anyway if the shell never settles: an untidy screenshot is better
    // than an unlocked machine.
    readonly property Timer quietGiveUp: Timer {
        interval: 900
        onTriggered: {
            console.warn("The shell did not settle; locking with whatever is on screen.")
            root.beginCapture()
        }
    }

    function beginCapture(): void {
        if (!root.pendingCapture)
            return
        root.pendingCapture = false
        root.settleFrame.stop()
        root.quietGiveUp.stop()
        root.capture.command = ["sh", "-c", root.captureScript()]
        root.capture.running = true
    }

    // Every screen at once, each into its own file, and the lock waits for
    // the slowest.
    function captureScript(): string {
        const shots = Quickshell.screens
            .filter(screen => /^[A-Za-z0-9_.-]+$/.test(screen.name))
            .map(screen => `timeout 2 grim -t jpeg -q 90 -o '${screen.name}' '${root.shotPath(screen.name)}' &`)
        return `mkdir -p '${root.shotDirectory}' && rm -f '${root.shotDirectory}'/lock-*.jpg; ${shots.join(" ")} wait`
    }

    // grim hangs instead of failing when the output is already powered off,
    // and the lock only goes up in `onExited`, hence the timeout. JPEG, since
    // the picture is shown blurred and PNG takes seconds over a painting on a
    // large or doubled screen.
    readonly property Process capture: Process {
        // Lock whether or not the screenshot worked.
        onExited: (code, status) => {
            root.shotSerial += 1
            root.shotReady = code === 0
            root.engage()
        }
    }

    function forget(): void {
        root.typed = ""
        root.recovered = false
        root.marker.setText("")
        root.shotReady = false
        root.wallpaperSource = ""
        root.eraser.running = true
    }

    readonly property Process eraser: Process {
        command: ["sh", "-c", `rm -f '${root.shotDirectory}'/lock-*.jpg`]
    }

    // ── AUTHENTICATING ──────────────────────────────────────────────────────

    // A PAM conversation ends after a refusal, so every attempt starts a new
    // one.
    function begin(): void {
        if (pam.active)
            pam.abort()
        root.authenticating = false
        root.asked = false
        root.said = ""
        pam.start()
    }

    property bool asked: false
    property string said: ""

    readonly property Timer askAgain: Timer {
        interval: 3000
        onTriggered: {
            if (root.locked && !root.leaving)
                root.begin()
        }
    }

    function submit(password: string): void {
        if (root.authenticating || root.leaving)
            return
        // Enter on an empty field asks for the camera instead.
        if (password === "") {
            root.scan()
            return
        }
        root.failed = false
        root.message = ""

        // PAM has normally asked by now. If not, restart it and let the user
        // retry rather than keep the password around until it does.
        if (!pam.responseRequired) {
            root.begin()
            root.message = Tr.t("Not ready — press Enter again")
            return
        }

        root.signsHeld = true
        root.authenticating = true
        pam.respond(password)
    }

    readonly property PamContext pam: PamContext {
        // The same stack hyprlock's PAM file includes.
        config: "login"

        onCompleted: result => {
            root.authenticating = false
            if (result === PamResult.Success) {
                root.release()
                return
            }
            // The face got there first; the lock is already on its way out.
            if (root.leaving || root.faceMatched)
                return
            root.failed = true
            root.signsFade.restart()
            root.message = [!root.asked ? Tr.t("Authentication is unavailable")
                : result === PamResult.MaxTries ? Tr.t("Too many attempts")
                : Tr.t("Wrong password"), root.said].filter(part => part !== "").join(" · ")
            // Refused before it asked anything (logins closed by a pending
            // shutdown): asking again at once would go round without end.
            if (root.asked)
                root.begin()
            else
                root.askAgain.restart()
        }

        // What PAM says besides asking: that the account is locked for ten
        // minutes, say, when "Wrong password" alone would mislead.
        onPamMessage: {
            if (pam.responseRequired)
                root.asked = true
            else if (pam.message !== "")
                root.said = pam.message
        }

        onError: error => {
            root.authenticating = false
            root.failed = true
            root.signsFade.restart()
            root.message = Tr.t("Authentication is unavailable")
            console.warn("PAM error while unlocking:", error)
        }
    }

    // ── KEYBOARD ────────────────────────────────────────────────────────────
    //
    // Caps Lock and the layout, from the main keyboard, read every second
    // while locked: a password typed on the wrong layout or with Caps Lock on
    // is the usual reason for a refusal. Hyprland sends no event for Caps
    // Lock, so it is asked.
    property bool capsLock: false
    property string keymap: ""
    // How many layouts the keyboard switches between; the one in use is
    // worth saying only when there is a choice.
    property int layouts: 1

    readonly property Process keyboardReader: Process {
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const keyboards = JSON.parse(text).keyboards ?? []
                    const main = keyboards.find(keyboard => keyboard.main) ?? keyboards[0]
                    root.capsLock = main?.capsLock ?? false
                    root.keymap = main?.active_keymap ?? ""
                    root.layouts = String(main?.layout ?? "").split(",").filter(name => name !== "").length || 1
                } catch (error) {
                    console.warn("Lock: cannot read the keyboards:", error)
                }
            }
        }
    }

    readonly property Timer keyboardPoll: Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.locked && root.awake
        onTriggered: root.keyboardReader.running = true
    }

    // ── FACE ────────────────────────────────────────────────────────────────

    // A PAM service of its own, `impasto-face`, beside the password and never
    // inside `login`: a face that is not recognised does not count against
    // the password's attempts, and the password never waits for the camera.
    // Ready where `./setup system` put the service and `./setup face` put howdy,
    // and a face has been enrolled — when the list could be read at all.
    property bool facePam: false
    readonly property bool faceReady: root.facePam
        && (!FaceService.listed || FaceService.faces.length > 0)

    // From howdy's first message, which is the camera coming on, until the
    // scan ends. A refusal with nothing said first is howdy declining to look
    // (no face enrolled, the lid shut), and shows nothing.
    property bool faceScanning: false
    property bool faceMatched: false
    signal faceMissed()

    // A scan starts only on an awake screen — on waking it, by a key, a click
    // or the lid, or on the pointer while it is — never on its own: the camera would otherwise
    // find the face that has just locked the screen.
    // A miss rests long enough for its shake to be seen, and after three only
    // Enter on an empty field asks again.
    readonly property int faceRest: 1500
    readonly property int faceIdle: 5000
    readonly property int faceTries: 3
    property int faceMisses: 0
    property real faceQuietUntil: 0

    // How long the ring holds a match before the lock lets go.
    readonly property int faceHold: 650

    function wake(): void {
        if (!root.awake || root.faceMisses >= root.faceTries || Date.now() < root.faceQuietUntil)
            return
        root.scan()
    }

    function scan(): void {
        if (!root.locked || !root.secure || !root.faceReady || root.leaving
                || root.faceMatched || root.face.active)
            return
        root.face.start()
    }

    readonly property Process faceCheck: Process {
        command: ["sh", "-c",
            "test -f /etc/pam.d/impasto-face && test -f /usr/lib/security/pam_howdy.so"]
        onExited: code => root.facePam = code === 0
    }

    readonly property PamContext face: PamContext {
        config: "impasto-face"

        onPamMessage: root.faceScanning = true

        onCompleted: result => {
            const looked = root.faceScanning
            root.faceScanning = false
            if (!root.locked || root.leaving || !root.awake)
                return
            if (result === PamResult.Success) {
                root.faceMatched = true
                root.faceHoldTimer.restart()
                return
            }
            root.faceQuietUntil = Date.now() + (looked ? root.faceRest : root.faceIdle)
            if (looked) {
                root.faceMisses += 1
                root.faceMissed()
            }
        }

        onError: error => console.warn("PAM error while looking for a face:", error)
    }

    readonly property Timer faceHoldTimer: Timer {
        interval: root.faceHold
        onTriggered: root.release()
    }

    // ── UNLOCKING ───────────────────────────────────────────────────────────

    // How long the surface takes to give the desktop back.
    readonly property int leaveFor: root.live ? Math.round(2.4 * Theme.durationMorph) : Theme.durationMorph

    // Both conversations end here. The surface relaxes its blur, or its
    // picture, while `leaving`, and the lock falls once it has.
    function release(): void {
        if (root.leaving)
            return
        root.leaving = true
        root.leave.restart()
    }

    readonly property Timer leave: Timer {
        interval: root.leaveFor
        onTriggered: {
            if (root.pam.active)
                root.pam.abort()
            if (root.face.active)
                root.face.abort()
            root.faceHoldTimer.stop()
            root.locked = false
            root.rest()
            root.forget()
            root.unlocked()
        }
    }

    // ── LOGIN SCREEN ────────────────────────────────────────────────────────

    // The login screen takes the same clock, from one word in a file it can
    // read, written by a helper where `./setup system` put it.
    readonly property string greeterClock: SettingsService.lockClock

    onGreeterClockChanged: if (SettingsService.arrived) root.greeterPause.restart()

    readonly property Timer greeterPause: Timer {
        interval: 1500
        running: SettingsService.arrived
        onTriggered: {
            if (root.live && !root.greeterWriter.running)
                root.greeterWriter.running = true
        }
    }

    readonly property Process greeterWriter: Process {
        command: ["sh", "-c", `helper=/usr/lib/impasto/greeter
            test -x "$helper" && test "$(cat /var/lib/impasto/greeter 2>/dev/null)" != "$1" \
                && exec pkexec "$helper" set "$1"`,
            "sh", root.greeterClock]
    }
}
