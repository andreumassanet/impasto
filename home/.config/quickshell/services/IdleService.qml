// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I D L E   S E R V I C E                                                │
// │   idle actions · lock, screen off and suspend timeouts                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.UPower

// Idle dim, lock, screen off and suspend, in place of hypridle.
//
// Quickshell's `IdleMonitor` speaks `ext-idle-notify` directly, so timeouts
// follow the settings live with no daemon to restart. A timeout of zero means
// never. `respectInhibitors` lets video players hold all of them off.
Singleton {
    id: root

    // Minutes; `IdleMonitor` takes seconds.
    readonly property int lockAfter: root.timeFor(SettingsService.idleLock, SettingsService.idleLockBattery)
    readonly property int screenAfter: root.timeFor(SettingsService.idleScreen, SettingsService.idleScreenBattery)
    readonly property int suspendAfter: root.timeFor(SettingsService.idleSuspend, SettingsService.idleSuspendBattery)

    function timeFor(onCharger: int, onBattery: int): int {
        return UPower.onBattery && onBattery >= 0 ? onBattery : onCharger
    }

    // Seconds between the dim and the first of the three: time to move the
    // pointer and keep the screen.
    readonly property int warning: 30
    readonly property int firstAfter: [root.lockAfter, root.screenAfter, root.suspendAfter]
        .filter(minutes => minutes > 0).sort((a, b) => a - b)[0] ?? 0
    readonly property bool dimmed: root.dimWatch.isIdle

    // Keeps the screen on: while set, none of them acts. Not stored, so
    // a new session starts as the settings say, but kept over a reload.
    property alias keepAwake: kept.keepAwake

    PersistentProperties {
        id: kept

        property bool keepAwake: false

        reloadableId: "idle"
    }

    // A screen already turned off by idle comes back on when keeping awake
    // starts: nothing but this and SUPER + SHIFT + D wakes it.
    onKeepAwakeChanged: {
        if (root.keepAwake)
            root.screen(true)
    }

    // One monitor per value, built anew when it changes: an `IdleMonitor`
    // whose timeout changes after it exists stops reporting (Quickshell 0.3.2
    // asks the compositor again but listens to the old request), and every
    // timeout changes once at startup, when the settings are read.
    component Watch: Variants {
        id: watch

        property int seconds: 0
        readonly property bool isIdle: watch.instances[0]?.isIdle ?? false

        model: watch.seconds > 0 && !root.keepAwake ? [watch.seconds] : []

        IdleMonitor {
            required property int modelData

            timeout: modelData
            respectInhibitors: true
        }
    }

    // Drawn by `SunsetService`, through the gamma: it covers every screen and
    // stays out of the lock's picture of the desktop.
    readonly property Watch dimWatch: Watch {
        seconds: root.firstAfter * 60 - root.warning
    }

    readonly property Watch lockWatch: Watch {
        seconds: root.lockAfter * 60

        // `lock()` is a no-op when already locked.
        onIsIdleChanged: {
            if (isIdle)
                LockService.lock()
        }
    }

    readonly property Watch screenWatch: Watch {
        seconds: root.screenAfter * 60
        onIsIdleChanged: root.screen(!isIdle)
    }

    readonly property Watch sleepWatch: Watch {
        seconds: root.suspendAfter * 60

        // The session action locks and waits for the compositor to confirm
        // before suspending.
        onIsIdleChanged: {
            if (isIdle)
                SessionService.run("suspend")
        }
    }

    // Every screen. Waking matters: `key_press_enables_dpms` and
    // `mouse_move_enables_dpms` are off, so only this and `SUPER + SHIFT + D`
    // turn them back on.
    function screen(on: bool): void {
        Hyprland.dispatch(`hl.dsp.dpms({ action = "${on ? "enable" : "disable"}" })`)
    }
}
