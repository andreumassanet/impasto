// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O W   B A T T E R Y   S E R V I C E                                  │
// │   a word before the laptop or a device runs out                          │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

import "../theme"

// Notices at 20, 10 and 5 % while the laptop discharges: UPower turns the
// machine off (or hibernates it) a few percent later, without a word of its
// own. The first is an ordinary notification; the other two are critical, so
// they pass do-not-disturb and stay until answered. Plugging in takes the
// notice back and starts over. A device (a mouse, a headset) is told once at
// 15 % until it has been charged past 30.
Singleton {
    id: root

    readonly property var levels: [20, 10, 5]
    readonly property int deviceLow: 15
    readonly property int deviceFine: 30

    readonly property bool draining: BatteryService.available
        && BatteryService.state === UPowerDeviceState.Discharging

    // The lowest level told since the last charge; 100 for none.
    property int told: 100

    // Every level the battery is under and has not been told of, as the lowest
    // of them: a laptop woken at 4 % hears one notice, not three.
    function due(percent: int, told: int): int {
        return root.levels.filter(level => percent <= level && level < told).pop() ?? 0
    }

    // Percentage and state arrive one after the other; judged once both have.
    readonly property Timer settle: Timer {
        interval: 200
        onTriggered: root.judge()
    }

    readonly property Connections battery: Connections {
        target: BatteryService
        function onPercentChanged(): void { root.settle.restart() }
        function onStateChanged(): void { root.settle.restart() }
        function onAvailableChanged(): void { root.settle.restart() }
    }

    Component.onCompleted: root.settle.restart()

    function judge(): void {
        if (!root.draining) {
            root.told = 100
            NoticeService.retract("battery")
            return
        }
        const level = root.due(BatteryService.percent, root.told)
        if (level === 0)
            return
        root.told = level
        const critical = level < root.levels[0]
        NoticeService.say("battery", {
            summary: Tr.t(critical ? "Battery almost empty: %1 %" : "Battery low: %1 %").arg(BatteryService.percent),
            body: [BatteryService.estimate, critical ? Tr.t("Plug in now, or save your work.") : ""]
                .filter(part => part !== "").join(" · "),
            icon: critical ? "battery-empty" : "battery-low",
            critical: critical
        })
    }

    // ── DEVICES ─────────────────────────────────────────────────────────────

    // name → true, told and not charged since.
    property var toldDevices: ({})

    readonly property var devices: DeviceService.devices
    onDevicesChanged: root.judgeDevices()

    function judgeDevices(): void {
        for (const device of root.devices) {
            const percent = Math.round(device.level * 100)
            if (device.charging || percent >= root.deviceFine) {
                if (root.toldDevices[device.name])
                    NoticeService.retract(`device:${device.name}`)
                delete root.toldDevices[device.name]
            } else if (percent > 0 && percent <= root.deviceLow && !root.toldDevices[device.name]) {
                root.toldDevices[device.name] = true
                NoticeService.say(`device:${device.name}`, {
                    summary: Tr.t("%1: battery low").arg(device.name),
                    body: `${percent} %`,
                    icon: "battery-low"
                })
            }
        }
    }
}
