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
import Quickshell.Services.UPower

import "../theme"

// Every ephemeral system change arrives at the island through one signal.
//
// Volume, brightness and battery all render in the same layer, so adding an
// event later means emitting `requested`, not writing another layer. A bar is
// drawn when `progress` is 0 or more; pass -1 for a message with no level.
Singleton {
    id: root

    signal requested(string icon, string label, real progress)

    // For the card (`OsdCard`); `tone` is "on", "off" or "bad" (muted).
    signal flipped(string icon, string tone)

    // A switch thrown. The card says it with the icon alone; the island and a
    // notification, which have no room for a large one, with the words.
    function flip(icon: string, label: string, tone: string): void {
        if (!root.armed || root.style === "off")
            return
        if (root.style === "card")
            root.flipped(icon, tone)
        else
            root.requested(icon, label, -1)
    }

    // Where changes are announced (`SettingsService.osdStyle`). Under "card"
    // the switches have a card of their own and the island keeps the levels
    // and the messages. The island draws every event under "island", only the
    // ones with a level under "notification" (a held volume key would flood
    // the notifications), and nothing under "off".
    readonly property string style: SettingsService.osdStyle

    function showsOnIsland(progress: real): bool {
        return root.style === "island" || root.style === "card"
            || (root.style === "notification" && progress >= 0)
    }

    // A transient notification is not kept in the history. It rides over a
    // full-screen window like any other notification on the island, and
    // do-not-disturb silences it like the rest.
    onRequested: (icon, label, progress) => {
        if (root.style === "notification" && progress < 0)
            Quickshell.execDetached(["notify-send", "--app-name=Impasto",
                "--expire-time=2500", "--hint=boolean:transient:true", "--", label])
    }

    function announce(icon: string, label: string): void {
        if (root.armed && root.style !== "off")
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
            root.muteSink = AudioService.sink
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
        // On the card muting is a switch; elsewhere it is read off the level.
        // Another output has its own mute state: that is not the user muting.
        function onMutedChanged(): void {
            if (root.style !== "card" || root.muteSink !== AudioService.sink) {
                root.volumeTimer.restart()
                return
            }
            // Later, once the icon has followed.
            Qt.callLater(() => root.flip(AudioService.icon, "", AudioService.muted ? "bad" : "on"))
        }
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

    // The cable, not the charging: a battery that is full, or held at a limit,
    // stops charging with the charger still in. The state follows the cable a
    // moment later, so the figure and icon wait for it.
    readonly property Connections charger: Connections {
        target: UPower
        enabled: root.armed && BatteryService.available
        function onOnBatteryChanged(): void { root.chargerTimer.restart() }
    }

    readonly property Timer chargerTimer: Timer {
        interval: 300
        onTriggered: root.requested(BatteryService.icon,
            UPower.onBattery ? Tr.t("On battery") : BatteryService.full ? Tr.t("Fully charged") : Tr.t("Charging"),
            BatteryService.percent / 100)
    }

    // ── STATE CHANGES ───────────────────────────────────────────────────────
    //
    // Read off the services, so a change is announced whatever made it: a
    // key, a tile, `wpctl`, another program (Wi-Fi excepted, see below).

    // Another default input has its own mute state; that is a switch of
    // device, announced below, and not the user muting.
    property var micSource: null
    property var muteSink: null

    readonly property Connections microphone: Connections {
        target: AudioService
        enabled: !root.audioSuppressed
        function onSourceMutedChanged(): void {
            if (root.micSource !== AudioService.source) {
                root.micSource = AudioService.source
                return
            }
            root.flip(AudioService.sourceIcon,
                      AudioService.sourceMuted ? Tr.t("Microphone muted") : Tr.t("Microphone live"),
                      AudioService.sourceMuted ? "bad" : "on")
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
            Qt.callLater(() => root.muteSink = AudioService.sink)
            if (!AudioService.sink)
                return
            root.deviceIcon = "󰓃"
            root.deviceLabel = AudioService.sink.description || AudioService.sink.name
            root.deviceTimer.restart()
        }
        function onSourceChanged(): void {
            // After the mute change of the same switch, if there is one.
            Qt.callLater(() => root.micSource = AudioService.source)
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
                root.flip(wifi ? "󰀞" : "󰀝",
                          wifi ? Tr.t("Airplane mode off") : Tr.t("Airplane mode on"), wifi ? "off" : "on")
            else if (wifiMoved)
                root.flip(wifi ? "󰖩" : "󰖪",
                          wifi ? Tr.t("Wi-Fi on") : Tr.t("Wi-Fi off"), wifi ? "on" : "off")
            else if (bluetoothMoved)
                root.flip(bluetooth ? "󰂯" : "󰂲",
                          bluetooth ? Tr.t("Bluetooth on") : Tr.t("Bluetooth off"), bluetooth ? "on" : "off")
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
            root.flip(IdleService.keepAwake ? "󰅶" : "󰾪",
                      IdleService.keepAwake ? Tr.t("Keep awake on") : Tr.t("Keep awake off"),
                      IdleService.keepAwake ? "on" : "off")
        }
    }

    readonly property Connections focus: Connections {
        target: NotificationService
        function onDoNotDisturbChanged(): void {
            root.flip(NotificationService.doNotDisturb ? "󰂛" : "󰂚",
                      NotificationService.doNotDisturb ? Tr.t("Do not disturb on") : Tr.t("Do not disturb off"),
                      NotificationService.doNotDisturb ? "on" : "off")
        }
    }

    readonly property Connections nightLight: Connections {
        target: SettingsService
        function onNightLightChanged(): void {
            root.flip(SunsetService.icon,
                      SettingsService.nightLight ? Tr.t("Night light on") : Tr.t("Night light off"),
                      SettingsService.nightLight ? "on" : "off")
        }
    }

    function suppressAudio(): void {
        root.audioSuppressed = true
        root.suppressionTimer.restart()
    }
}
