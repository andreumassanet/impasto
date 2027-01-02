// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N E T W O R K   S E R V I C E                                          │
// │   what we are connected to, and the wifi radio                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

import "../theme"

// Connection state read from NetworkManager through Quickshell's own module,
// so the tile can name the network instead of only saying "on".
Singleton {
    id: root

    readonly property var devices: Networking.devices.values

    readonly property NetworkDevice wifiDevice: root.deviceOf(DeviceType.Wifi)
    readonly property NetworkDevice wiredDevice: root.deviceOf(DeviceType.Wired)

    // The connected one where there are several, as with a dock's port beside
    // the laptop's own.
    function deviceOf(type: int): NetworkDevice {
        const found = root.devices.filter(device => device.type === type)
        return found.find(device => device.connected) ?? found[0] ?? null
    }

    readonly property bool wifiEnabled: root.radioOn
    readonly property bool wifiConnected: root.wifiDevice !== null && root.wifiDevice.connected
    readonly property bool wiredConnected: root.wiredDevice !== null && root.wiredDevice.connected

    readonly property bool online: Networking.connectivity === NetworkConnectivity.Full

    // Connected to a network that wants a login page first (a hotel, a
    // campus), or with nothing behind the router. Unknown, where
    // NetworkManager does not check, is no fault.
    readonly property bool linked: root.wiredConnected || root.wifiConnected
    readonly property bool portal: root.linked && Networking.connectivity === NetworkConnectivity.Portal
    readonly property bool offline: root.linked && (Networking.connectivity === NetworkConnectivity.None
        || Networking.connectivity === NetworkConnectivity.Limited)

    // Any page over plain HTTP brings the login page up in its place; this is
    // the one NetworkManager asks for. Opened only by a click.
    function signIn(): void {
        Quickshell.execDetached(["xdg-open", "http://ping.archlinux.org/nm-check.txt"])
    }

    onPortalChanged: {
        if (!root.portal) {
            NoticeService.retract("portal")
            return
        }
        NoticeService.say("portal", {
            summary: Tr.t("This network asks you to sign in"),
            body: root.connectionName,
            icon: "network-wireless",
            actions: [{ id: "default", label: Tr.t("Sign in"), run: () => root.signIn() },
                      { id: "signin", label: Tr.t("Sign in"), run: () => root.signIn() }]
        })
    }

    // The name of whatever is actually carrying traffic. A cable outranks
    // wifi, which is the order NetworkManager routes them in anyway.
    readonly property string connectionName: {
        if (root.wiredConnected)
            return Tr.t("Wired")
        if (root.wifiConnected && root.wifiDevice.networks) {
            const active = root.wifiDevice.networks.values.find(network => network.connected)
            if (active)
                return active.name
        }
        if (!root.radioOn)
            return Tr.t("Off")
        return root.wifiDevice ? Tr.t("Not connected") : Tr.t("Unavailable")
    }

    // Signal of the connected Wi-Fi network, 0–1. Zero on a cable or offline.
    readonly property real strength: {
        if (!root.wifiConnected || !root.wifiDevice.networks)
            return 0
        const active = root.wifiDevice.networks.values.find(network => network.connected)
        if (!active)
            return 0
        const raw = active.signalStrength ?? 0
        return raw > 1 ? raw / 100 : raw
    }

    // Link type and state, shown under `connectionName`, so it never repeats
    // it. Shared by the bar detail and the desktop widget.
    readonly property string stateLine: {
        if (root.portal)
            return Tr.t("Sign in to reach the internet")
        if (root.wiredConnected)
            return root.online ? Tr.t("Ethernet · online") : Tr.t("Ethernet · no internet")
        if (root.wifiConnected)
            return root.online ? Tr.t("Wi-Fi · online") : Tr.t("Wi-Fi · no internet")
        if (!root.wifiEnabled)
            return Tr.t("Wi-Fi radio off")
        return root.online ? Tr.t("Online") : Tr.t("Nothing reaches the internet")
    }

    readonly property string icon: {
        if (root.wiredConnected)
            return "󰈁"
        if (!root.radioOn)
            return "󰤮"
        return root.wifiConnected ? "󰤨" : "󰤯"
    }

    // NetworkManager's own switch, followed whoever flips it.
    readonly property bool radioOn: Networking.wifiEnabled

    // Rescan whenever the radio comes up, whoever turned it on. The card has
    // nothing to report for a moment after that.
    onRadioOnChanged: {
        if (root.radioOn)
            root.settleTimer.restart()
        else
            root.networks = []
    }

    readonly property Timer settleTimer: Timer {
        interval: 1200
        onTriggered: root.scan(false)
    }

    function toggleWifi(): void {
        root.setWifi(!root.radioOn)
    }

    // ── SCANNING AND CONNECTING ─────────────────────────────────────────────

    property var networks: []
    property bool scanning: false
    property string busySsid: ""
    // The last connection that failed, and whether its password was why.
    property string failedSsid: ""
    property bool refused: false

    readonly property string script: Quickshell.shellPath("scripts/network.py")

    readonly property Process listProcess: Process {
        onExited: root.scanning = false
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || text.trim() === "")
                    return
                try {
                    root.networks = JSON.parse(text)
                } catch (error) {
                    console.warn("Cannot parse the network list:", error)
                }
            }
        }
    }

    property string secret: ""

    readonly property Process connectProcess: Process {
        // The password goes over stdin: anybody can read the arguments.
        stdinEnabled: true
        onStarted: {
            write(root.secret + "\n")
            root.secret = ""
        }
        onExited: exitCode => {
            if (command[1] === "connect" && exitCode !== 0) {
                root.refused = exitCode === 2
                root.failedSsid = root.busySsid
            }
            root.busySsid = ""
            root.scan(false)
        }
    }

    // `rescan` makes the card sweep the band (seconds); `list` returns what it
    // already knows.
    function scan(rescan = false): void {
        // With the radio off nmcli just returns an empty list.
        root.scanning = true
        root.listProcess.command = [root.script, rescan ? "rescan" : "list"]
        root.listProcess.running = true
    }

    // False while another action runs: a running Process cannot be started
    // again, so this one would be lost.
    function act(action: string, ssid: string, password = ""): bool {
        if (root.connectProcess.running)
            return false
        root.busySsid = ssid
        root.failedSsid = ""
        root.secret = password
        root.connectProcess.command = [root.script, action, ssid]
        root.connectProcess.running = true
        return true
    }

    function connect(ssid: string, password = ""): bool {
        return root.act("connect", ssid, password)
    }

    function disconnect(ssid: string): void {
        root.act("disconnect", ssid)
    }

    function forget(ssid: string): void {
        root.act("forget", ssid)
    }

    function setWifi(on: bool): void {
        Networking.wifiEnabled = on
    }
}
