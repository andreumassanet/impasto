// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W A R N I N G   S E R V I C E                                          │
// │   a word before a battery runs out or a disk fills up                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

import "../theme"

// Each thing is told once, and again only after it has recovered.
Singleton {
    id: root

    // ── THE BATTERY ─────────────────────────────────────────────────────────

    // The last two are critical: they pass do-not-disturb and stay. Plugging
    // in takes the notice back and starts over.
    readonly property var levels: [20, 10, 5]

    readonly property bool draining: BatteryService.available
        && BatteryService.state === UPowerDeviceState.Discharging

    // The lowest level told since the last charge.
    property int told: 100

    // Percentage and state arrive one after the other; judged once both have.
    readonly property Timer settle: Timer {
        interval: 200
        running: true
        onTriggered: root.judgeBattery()
    }

    readonly property Connections battery: Connections {
        target: BatteryService
        function onPercentChanged(): void { root.settle.restart() }
        function onStateChanged(): void { root.settle.restart() }
        function onAvailableChanged(): void { root.settle.restart() }
    }

    function judgeBattery(): void {
        if (!root.draining) {
            root.told = 100
            NoticeService.retract("battery")
            return
        }
        // The lowest it is under: a laptop woken at 4 % hears one, not three.
        const level = root.levels.filter(level => BatteryService.percent <= level && level < root.told).pop()
        if (level === undefined)
            return
        root.told = level
        const critical = level < root.levels[0]
        NoticeService.say("battery", {
            summary: Tr.t(critical ? "Battery almost empty" : "Battery low"),
            body: [`${BatteryService.percent}%`, BatteryService.estimate].filter(part => part !== "").join(" · "),
            icon: critical ? "battery-empty" : "battery-low",
            critical: critical
        })
    }

    // ── A MOUSE, A HEADSET ──────────────────────────────────────────────────

    property var toldDevices: ({})

    readonly property var devices: DeviceService.devices
    onDevicesChanged: {
        for (const device of root.devices) {
            const percent = Math.round(device.level * 100)
            const key = `device:${device.name}`
            if (device.charging || percent >= 30) {
                delete root.toldDevices[device.name]
                NoticeService.retract(key)
            } else if (percent > 0 && percent <= 15 && !root.toldDevices[device.name]) {
                root.toldDevices[device.name] = true
                NoticeService.say(key, {
                    summary: Tr.t("Battery low"), body: `${device.name} · ${percent}%`, icon: "battery-low"
                })
            }
        }
    }

    // ── THE DISKS ───────────────────────────────────────────────────────────

    readonly property real gib: 1024 * 1024 * 1024

    // mount → 1 almost full, 2 full, where programs begin to fail to save.
    property var toldDisks: ({})

    function diskLevel(disk: var): int {
        const share = disk.used / (disk.used + disk.available)
        if (share >= 0.97 && disk.available < 3 * root.gib)
            return 2
        // A boot partition is small and lives almost full.
        return share >= 0.9 && disk.available < 10 * root.gib && !/^\/(boot|efi)/.test(disk.target) ? 1 : 0
    }

    readonly property var disks: StatsService.disks
    onDisksChanged: {
        for (const disk of root.disks) {
            const key = `disk:${disk.target}`
            const level = root.diskLevel(disk)
            if (level === 0 && disk.used / (disk.used + disk.available) < 0.88) {
                delete root.toldDisks[disk.target]
                NoticeService.retract(key)
            }
            if (level <= (root.toldDisks[disk.target] ?? 0))
                continue
            root.toldDisks[disk.target] = level
            NoticeService.say(key, {
                summary: Tr.t(level === 2 ? "The disk is full" : "The disk is almost full"),
                body: `${disk.target} · ${Tr.t("%1 free").arg(StatsService.bytes(disk.available))}`,
                icon: "drive-harddisk",
                critical: level === 2
            })
        }
    }
}
