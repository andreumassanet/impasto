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

    readonly property NetworkDevice wifiDevice:
        root.devices.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property NetworkDevice wiredDevice:
        root.devices.find(device => device.type === DeviceType.Wired) ?? null

    readonly property bool wifiEnabled: root.radioOn
    readonly property bool wifiConnected: root.wifiDevice !== null && root.wifiDevice.connected
    readonly property bool wiredConnected: root.wiredDevice !== null && root.wiredDevice.connected

    readonly property bool online: Networking.connectivity === NetworkConnectivity.Full

    // Connected to something that does not reach the internet: a login page in
    // the way (hotels, trains), or nothing behind the router. Unknown, where
    // NetworkManager does not check, is no fault.
    readonly property bool linked: root.wiredConnected || root.wifiConnected
    readonly property bool portal: root.linked && Networking.connectivity === NetworkConnectivity.Portal
    readonly property bool offline: root.linked && !root.portal
        && (Networking.connectivity === NetworkConnectivity.None
            || Networking.connectivity === NetworkConnectivity.Limited)

    // Any page over plain HTTP brings the login page up in its place; this one
    // is a line of text once signed in. Opened by a click alone.
    readonly property string portalPage: "http://ping.archlinux.org/nm-check.txt"

    function signIn(): void {
        Quickshell.execDetached(["xdg-open", root.portalPage])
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
                      { id: "sign-in", label: Tr.t("Sign in"), run: () => root.signIn() }]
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
        if (root.wifiConnected)
            return root.portal || root.offline ? "󰤩" : root.strengthIcon(root.strength * 100)
        return root.radioOn ? "󰤯" : "󰤮"
    }

    // NetworkManager's own switch, followed whoever flips it.
    readonly property bool radioOn: Networking.wifiEnabled

    // Rescan whenever the radio comes up, whoever turned it on.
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
    // The last connect that failed, and the status `network.py` exited with.
    property string failedSsid: ""
    property int failure: 0

    readonly property string script: Quickshell.shellPath("scripts/network.py")

    function strengthIcon(signal: int): string {
        if (signal >= 75) return "󰤨"
        if (signal >= 50) return "󰤥"
        if (signal >= 25) return "󰤢"
        return "󰤟"
    }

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
        // The password goes over stdin, never in the arguments.
        stdinEnabled: true
        onStarted: {
            write(root.secret + "\n")
            root.secret = ""
        }
        onExited: exitCode => {
            if (command[1] === "connect" && exitCode !== 0) {
                root.failure = exitCode
                root.failedSsid = root.busySsid
            }
            root.busySsid = ""
            root.scan(false)
        }
    }

    // `rescan` makes the card sweep the band (seconds); `list` returns what it
    // already knows.
    function scan(rescan = false): void {
        // Not gated on radioOn, which may not have been read yet. With the
        // radio off nmcli just returns an empty list.
        root.scanning = true
        root.listProcess.command = [root.script, rescan ? "rescan" : "list"]
        root.listProcess.running = true
    }

    // False when another action is still running: a running Process cannot be
    // started again, so this one would be lost.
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
