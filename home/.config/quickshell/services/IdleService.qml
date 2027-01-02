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
import Quickshell.Services.UPower
import Quickshell.Wayland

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

    // The screen dims this many seconds before the first of the three: time to
    // move the pointer and keep it.
    readonly property int warning: 30
    readonly property int firstAfter: {
        const set = [root.lockAfter, root.screenAfter, root.suspendAfter].filter(minutes => minutes > 0)
        return set.length > 0 ? Math.min(...set) : 0
    }

    // Drawn by `SunsetService` as a lower gamma: it covers every screen and
    // stays out of the lock's picture of the desktop.
    readonly property bool dimmed: root.dimWatch.isIdle
    readonly property IdleWatch dimWatch: IdleWatch {
        held: root.keepAwake
        seconds: Math.max(0, root.firstAfter * 60 - root.warning)
    }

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

    readonly property IdleWatch lockWatch: IdleWatch {
        held: root.keepAwake
        seconds: root.lockAfter * 60

        // `lock()` is a no-op when already locked.
        onIsIdleChanged: {
            if (isIdle)
                LockService.lock()
        }
    }

    readonly property IdleWatch screenWatch: IdleWatch {
        held: root.keepAwake
        seconds: root.screenAfter * 60
        onIsIdleChanged: root.screen(!isIdle)
    }

    readonly property IdleWatch sleepWatch: IdleWatch {
        held: root.keepAwake
        seconds: root.suspendAfter * 60

        // The session action locks and waits for the compositor to confirm
        // before suspending.
        onIsIdleChanged: {
            if (isIdle)
                SessionService.run("suspend")
        }
    }

    // Every screen at once. `action` is the key Hyprland reads: any other name
    // for it is ignored and the call toggles.
    //
    // Waking matters: `key_press_enables_dpms` and `mouse_move_enables_dpms`
    // are off, so only this and `SUPER + SHIFT + D` turn the panel back on.
    function screen(on: bool): void {
        Hyprland.dispatch(`hl.dsp.dpms({ action = "${on ? "on" : "off"}" })`)
    }
}
