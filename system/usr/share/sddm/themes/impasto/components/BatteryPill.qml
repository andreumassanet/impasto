// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B A T T E R Y   P I L L                                                │
// │   the charge, read from sysfs                                            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "."

// The lock screen's battery pill, reading /sys/class/power_supply directly
// since the greeter has no UPower. QML cannot glob, so BAT0–BAT2 are tried in
// order; with no battery the pill stays hidden.
//
// Needs QML_XHR_ALLOW_FILE_READ (set in /etc/sddm.conf.d/10-impasto.conf);
// without it every read fails silently.
Rectangle {
    id: root

    property int percent: 0
    property string state: ""
    property bool available: false

    readonly property bool charging: root.state === "Charging"
    readonly property bool full: root.state === "Full"

    // Fixed status hues, stepped by level.
    readonly property color tint: {
        if (!root.available)
            return Theme.textMuted
        if (root.charging || root.full)
            return Theme.indicatorGood
        if (root.percent <= 15)
            return Theme.indicatorBad
        if (root.percent <= 35)
            return Theme.indicatorWarn
        return Theme.indicatorGood
    }

    implicitWidth: row.implicitWidth + 24
    implicitHeight: Theme.capsuleHeight
    radius: height / 2
    color: Theme.island
    visible: root.available

    // ── SYSFS ───────────────────────────────────────────────────────────────

    property string battery: ""

    function read(name: string, file: string, done: var): void {
        const request = new XMLHttpRequest()
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE)
                return
            done(request.status === 200 ? String(request.responseText).trim() : "")
        }
        request.open("GET", `file:///sys/class/power_supply/${name}/${file}`)
        request.send()
    }

    function refresh(): void {
        if (root.battery === "") {
            for (const name of ["BAT0", "BAT1", "BAT2"]) {
                root.read(name, "capacity", function (value) {
                    if (value === "" || root.battery !== "")
                        return
                    root.battery = name
                    root.percent = parseInt(value, 10)
                    root.available = true
                    root.read(name, "status", v => root.state = v)
                })
            }
            return
        }

        root.read(root.battery, "capacity", function (value) {
            if (value === "")
                return
            root.percent = parseInt(value, 10)
        })
        root.read(root.battery, "status", v => root.state = v)
    }

    Component.onCompleted: root.refresh()

    // Charge changes slowly.
    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    // ── CHARGE ──────────────────────────────────────────────────────────────

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 8

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: "battery"
            size: Theme.iconBar
            level: root.percent / 100
            charging: root.charging
            color: root.tint
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: `${root.percent}%`
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            color: Theme.text
        }
    }
}
