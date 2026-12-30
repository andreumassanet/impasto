// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   O S D   S E R V I C E                                                  │
// │   turns system changes into one transient island event                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell

import "../theme"

// Every ephemeral system change arrives at the island through one signal.
//
// Volume, brightness and battery all render in the same layer, so adding an
// event later means emitting `requested`, not writing another layer. A bar is
// drawn when `progress` is 0 or more; pass -1 for a message with no level.
Singleton {
    id: root

    signal requested(string icon, string label, real progress)

    // Two settings of the same three: "island", "edge", the side of the screen
    // (`EdgeLevel`), or "off". One for a level, the volume or a screen's
    // brightness, and one for everything else.
    readonly property string levelStyle: SettingsService.osdStyle === "notification"
        ? "island" : SettingsService.osdStyle

    // Until it is chosen, "off" for the levels is off for these too.
    readonly property string noticeStyle: SettingsService.osdNotices !== "" ? SettingsService.osdNotices
        : SettingsService.osdStyle === "off" ? "off" : "island"

    // A level reads as a percentage; the charger has one and says a word.
    function isLevel(label: string, progress: real): bool {
        return progress >= 0 && label.endsWith("%")
    }

    function styleFor(label: string, progress: real): string {
        return root.isLevel(label, progress) ? root.levelStyle : root.noticeStyle
    }

    // The other one is written out first, so that it does not follow.
    function chooseLevels(style: string): void {
        SettingsService.set("osdNotices", root.noticeStyle)
        SettingsService.set("osdStyle", style)
    }

    function announce(icon: string, label: string): void {
        if (root.armed)
            root.requested(icon, label, -1)
    }

    // Bindings fire once as they initialise. Emitting then would pop an OSD
    // every time the shell starts, so nothing is emitted until this is armed.
    property bool armed: false

    // One frame. Holding a volume key fires dozens of changes and the island
    // would stutter through every one of them.
    readonly property int debounce: 16

    // A device connecting reports its own volume, which is not the user asking
    // to see the volume. Ignore it for as long as the switch takes.
    property bool audioSuppressed: false
    readonly property int suppression: 2000

    readonly property Timer armTimer: Timer {
        interval: 600
        running: true
        onTriggered: {
            root.wasWifi = NetworkService.wifiEnabled
            root.wasBluetooth = BluetoothService.enabled
            root.micSource = AudioService.source
            root.armed = true
        }
    }

    readonly property Timer suppressionTimer: Timer {
        interval: root.suppression
        onTriggered: root.audioSuppressed = false
    }

    readonly property Timer volumeTimer: Timer {
        interval: root.debounce
        // Muted keeps the real level, so raising the volume while muted still
        // shows the new value. Skipped while the volume detail is open: its
        // slider already shows it, and the OSD would cover it.
        onTriggered: {
            if (ModuleService.openId === "volume")
                return
            root.requested(AudioService.icon,
                           `${AudioService.volume}%`,
                           AudioService.volume / 100)
        }
    }

    // The screen whose level changed, which is not always the focused one:
    // the backlight also moves on its own.
    property var brightnessDisplay: null

    readonly property Timer brightnessTimer: Timer {
        interval: root.debounce
        // Skipped while the brightness detail is open.
        onTriggered: {
            const display = root.brightnessDisplay
            if (!display || ModuleService.openId === "brightness")
                return
            root.requested(display.icon, `${display.slider}%`, display.slider / 100)
        }
    }

    readonly property Connections audio: Connections {
        target: AudioService
        enabled: root.armed && !root.audioSuppressed
        function onVolumeChanged(): void { root.volumeTimer.restart() }
        function onMutedChanged(): void { root.volumeTimer.restart() }
    }

    // Not on the reading: that also changes when the focus moves to another
    // screen, which is not the user asking to see it.
    readonly property Connections brightness: Connections {
        target: BrightnessService
        enabled: root.armed
        function onAdjusted(display): void {
            root.brightnessDisplay = display
            root.brightnessTimer.restart()
        }
    }

    // Not debounced: plugging in cannot repeat fast enough to need it. Said
    // once `full` and the icon have followed the same change.
    readonly property Connections battery: Connections {
        target: BatteryService
        enabled: root.armed
        function onChargingChanged(): void { Qt.callLater(root.sayPower) }
        // A full battery unplugged was not charging before either.
        function onPluggedChanged(): void { Qt.callLater(root.sayPower) }
    }

    // Charging also ends with the charger in: full, or at a charge limit.
    function sayPower(): void {
        if (!BatteryService.available || BatteryService.held)
            return
        root.requested(BatteryService.icon,
                       BatteryService.charging ? Tr.t("Charging")
                           : BatteryService.full ? Tr.t("Fully charged") : Tr.t("On battery"),
                       BatteryService.percent / 100)
    }

    // ── STATE CHANGES ───────────────────────────────────────────────────────
    //
    // Read off the services, so a change is announced whatever made it: a
    // key, a tile, `wpctl`, another program (Wi-Fi excepted, see below).

    // Another default input has its own mute state; that is a switch of
    // device, announced below, and not the user muting.
    property var micSource: null

    readonly property Connections microphone: Connections {
        target: AudioService
        enabled: !root.audioSuppressed
        function onSourceMutedChanged(): void {
            if (root.micSource !== AudioService.source) {
                root.micSource = AudioService.source
                return
            }
            root.announce(AudioService.sourceIcon,
                          AudioService.sourceMuted ? Tr.t("Microphone muted") : Tr.t("Microphone live"))
        }
    }

    // Switching the default device moves the volume too, which the volume
    // readout would announce first; waiting a little lets the device name
    // replace it.
    property string deviceIcon: ""
    property string deviceLabel: ""

    readonly property Timer deviceTimer: Timer {
        interval: 300
        onTriggered: root.announce(root.deviceIcon, root.deviceLabel)
    }

    readonly property Connections devices: Connections {
        target: AudioService
        enabled: root.armed && !root.audioSuppressed
        function onSinkChanged(): void {
            if (!AudioService.sink)
                return
            root.deviceIcon = "󰓃"
            root.deviceLabel = AudioService.sink.description || AudioService.sink.name
            root.deviceTimer.restart()
        }
        function onSourceChanged(): void {
            if (!AudioService.source)
                return
            root.deviceIcon = "󰍬"
            root.deviceLabel = AudioService.source.description || AudioService.source.name
            root.deviceTimer.restart()
        }
    }

    // Airplane mode flips Wi-Fi and Bluetooth together. Bluetooth answers at
    // once and Wi-Fi after nmcli has run, so one pass waits for both and says
    // only the largest thing that happened: airplane when both moved, else the
    // one radio. Wi-Fi switched outside the shell is not seen until the
    // shell next asks nmcli, so it is not announced.
    property bool wasWifi: false
    property bool wasBluetooth: false

    readonly property Timer radiosTimer: Timer {
        interval: 1000
        onTriggered: {
            const wifi = NetworkService.wifiEnabled
            const bluetooth = BluetoothService.enabled
            const wifiMoved = wifi !== root.wasWifi
            const bluetoothMoved = bluetooth !== root.wasBluetooth
            if (wifiMoved && bluetoothMoved && wifi === bluetooth)
                root.announce(wifi ? "󰀞" : "󰀝",
                              wifi ? Tr.t("Airplane mode off") : Tr.t("Airplane mode on"))
            else if (wifiMoved)
                root.announce(wifi ? "󰖩" : "󰖪",
                              wifi ? Tr.t("Wi-Fi on") : Tr.t("Wi-Fi off"))
            else if (bluetoothMoved)
                root.announce(bluetooth ? "󰂯" : "󰂲",
                              bluetooth ? Tr.t("Bluetooth on") : Tr.t("Bluetooth off"))
            root.wasWifi = wifi
            root.wasBluetooth = bluetooth
        }
    }

    readonly property Connections radios: Connections {
        target: NetworkService
        function onWifiEnabledChanged(): void { root.radiosTimer.restart() }
    }

    readonly property Connections bluetooth: Connections {
        target: BluetoothService
        function onEnabledChanged(): void { root.radiosTimer.restart() }
    }

    readonly property Connections idle: Connections {
        target: IdleService
        function onKeepAwakeChanged(): void {
            root.announce(IdleService.keepAwake ? "󰅶" : "󰾪",
                          IdleService.keepAwake ? Tr.t("Keep awake on") : Tr.t("Keep awake off"))
        }
    }

    readonly property Connections focus: Connections {
        target: NotificationService
        function onDoNotDisturbChanged(): void {
            root.announce(NotificationService.doNotDisturb ? "󰂛" : "󰂚",
                          NotificationService.doNotDisturb ? Tr.t("Do not disturb on") : Tr.t("Do not disturb off"))
        }
    }

    readonly property Connections nightLight: Connections {
        target: SettingsService
        function onNightLightChanged(): void {
            root.announce(SunsetService.icon,
                          SettingsService.nightLight ? Tr.t("Night light on") : Tr.t("Night light off"))
        }
    }

    function suppressAudio(): void {
        root.audioSuppressed = true
        root.suppressionTimer.restart()
    }
}
