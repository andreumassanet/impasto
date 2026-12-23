// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E S S I O N   S E R V I C E                                          │
// │   lock, suspend, log out, reboot, shut down                              │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

import "../theme"

// Session actions as data, rendered from one list. `destructive` marks the
// ones that end the session; the session block (`ButtonsBlock`) and the top
// row (`TopButtons`) ask for confirmation, not this service.
Singleton {
    id: root

    readonly property var actions: [
        { id: "lock",     icon: "󰌾", label: "Lock",      destructive: false },
        { id: "suspend",  icon: "󰤄", label: "Suspend",   destructive: false },
        { id: "logout",   icon: "󰗽", label: "Log out",   destructive: true },
        { id: "reboot",   icon: "󰜉", label: "Restart",   destructive: true },
        { id: "shutdown", icon: "󰐥", label: "Shut down", destructive: true }
    ]

    readonly property Process runner: Process {}

    // Suspend only after the compositor confirms the lock, so the machine
    // never wakes showing the desktop. No confirmation within five seconds
    // means no suspend.
    property bool suspendWhenLocked: false

    readonly property Timer suspendGiveUp: Timer {
        interval: 5000
        onTriggered: {
            if (!root.suspendWhenLocked)
                return
            root.suspendWhenLocked = false
            console.warn("The session did not lock; not suspending.")
        }
    }

    readonly property Connections lockWatch: Connections {
        target: LockService

        function onSecureChanged(): void {
            if (LockService.secure && root.sleepPending) {
                root.sleepPending = false
                root.sleepHold.running = false
            }
            if (!LockService.secure || !root.suspendWhenLocked)
                return
            root.suspendWhenLocked = false
            root.suspendGiveUp.stop()
            root.exec(["systemctl", "suspend"])
        }
    }

    // ── SLEEP ───────────────────────────────────────────────────────────────

    // Every sleep locks first — the lid, a key, `systemctl suspend` — so the
    // machine never wakes on the desktop. A delay inhibitor makes logind wait
    // for the lock, at most InhibitDelayMaxSec (5 s by default), and is let go
    // once the compositor confirms it; waking takes it again.
    property bool sleepPending: false

    // `cat` waits on the shell's end of stdin, so the hold never outlives the
    // shell.
    readonly property Process sleepHold: Process {
        command: ["systemd-inhibit", "--what=sleep", "--mode=delay",
            "--who=impasto", "--why=Locking the screen first", "cat"]
        stdinEnabled: true
        running: true
    }

    // ── POWER KEY ───────────────────────────────────────────────────────────

    // logind shuts the machine down on the power key at once, beside the
    // session menu the key opens. Held while the shell runs to answer it; with
    // no shell the key is logind's again.
    readonly property Process powerKeyHold: Process {
        command: ["systemd-inhibit", "--what=handle-power-key", "--mode=block",
            "--who=impasto", "--why=The session menu answers the power key", "cat"]
        stdinEnabled: true
        running: true
    }

    // ── WAKING ──────────────────────────────────────────────────────────────

    // logind's PrepareForSleep, true before sleeping and false after waking.
    readonly property Process sleepWatch: Process {
        command: ["dbus-monitor", "--system",
            "type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const found = line.match(/^\s*boolean (true|false)$/)
                if (found)
                    root.sleeping(found[1] === "true")
            }
        }
        onExited: root.sleepWatchRevive.start()
    }

    // Without the watcher no sleep locks.
    readonly property Timer sleepWatchRevive: Timer {
        interval: 5000
        onTriggered: root.sleepWatch.running = true
    }

    function sleeping(going: bool): void {
        if (!going) {
            // The lock was asked for and had not come up when logind stopped
            // waiting.
            if (root.sleepPending)
                NoticeService.say("unlocked-sleep", {
                    summary: Tr.t("The machine slept unlocked"),
                    body: Tr.t("The lock did not come up in time."),
                    icon: "dialog-warning",
                    critical: true
                })
            root.sleepPending = false
            root.sleepHold.running = true
            return
        }
        if (LockService.secure) {
            root.sleepHold.running = false
            return
        }
        root.sleepPending = true
        LockService.lock()
    }

    // ── PACKAGES ────────────────────────────────────────────────────────────

    // Ending the session under a running pacman can leave the system without a
    // kernel to boot. The lock file also outlives a pacman that crashed, so
    // this asks and does not refuse.
    property string guarded: ""

    readonly property Process pacmanLock: Process {
        command: ["test", "-e", "/var/lib/pacman/db.lck"]
        onExited: code => {
            const wanted = root.guarded
            root.guarded = ""
            if (code !== 0) {
                root.perform(wanted)
                return
            }
            const action = root.actions.find(entry => entry.id === wanted)
            const summary = Tr.t("Packages are being installed")
            if (LockService.locked)
                LockService.message = summary
            NoticeService.say("packages", {
                summary: summary,
                body: Tr.t("Stopping now can leave the system unable to start."),
                icon: "system-software-update",
                critical: true,
                actions: [{ id: "anyway", label: Tr.t("%1 anyway").arg(Tr.t(action.label)),
                            run: () => root.perform(wanted) }]
            })
        }
    }

    function run(actionId: string): void {
        if (root.actions.find(entry => entry.id === actionId)?.destructive) {
            root.guarded = actionId
            root.pacmanLock.running = true
            return
        }
        root.perform(actionId)
    }

    function perform(actionId: string): void {
        switch (actionId) {
        case "lock":
            LockService.lock()
            break
        case "suspend":
            // Already locked (the idle service): `lock()` would be a no-op
            // and `secure` would never change.
            if (LockService.secure) {
                root.exec(["systemctl", "suspend"])
                break
            }
            root.suspendWhenLocked = true
            root.suspendGiveUp.restart()
            LockService.lock()
            break
        case "logout":
            Hyprland.dispatch("hl.dsp.exit()")
            break
        case "reboot":
            root.exec(["systemctl", "reboot"])
            break
        case "shutdown":
            root.exec(["systemctl", "poweroff"])
            break
        default:
            console.warn("Unknown session action:", actionId)
        }
    }

    function exec(command: var): void {
        root.runner.command = command
        root.runner.running = true
    }
}
