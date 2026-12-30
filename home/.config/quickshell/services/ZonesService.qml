// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   Z O N E S   S E R V I C E                                              │
// │   the time in other cities · offsets read from the system's zones        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The engine's dates know only the local zone, so each city's distance from
// UTC is asked of `date` and added by hand. Read again every hour while a
// world clock is up, which is when a change of season is noticed.
Singleton {
    id: root

    // The cities a world clock offers, by zone.
    readonly property var cities: [
        { zone: "America/Los_Angeles", name: "Los Angeles" },
        { zone: "America/Denver", name: "Denver" },
        { zone: "America/Mexico_City", name: "Mexico City" },
        { zone: "America/Chicago", name: "Chicago" },
        { zone: "America/New_York", name: "New York" },
        { zone: "America/Bogota", name: "Bogotá" },
        { zone: "America/Argentina/Buenos_Aires", name: "Buenos Aires" },
        { zone: "America/Sao_Paulo", name: "São Paulo" },
        { zone: "Europe/London", name: "London" },
        { zone: "Europe/Madrid", name: "Madrid" },
        { zone: "Europe/Paris", name: "Paris" },
        { zone: "Europe/Berlin", name: "Berlin" },
        { zone: "Africa/Lagos", name: "Lagos" },
        { zone: "Africa/Cairo", name: "Cairo" },
        { zone: "Europe/Istanbul", name: "Istanbul" },
        { zone: "Asia/Dubai", name: "Dubai" },
        { zone: "Asia/Kolkata", name: "Mumbai" },
        { zone: "Asia/Bangkok", name: "Bangkok" },
        { zone: "Asia/Shanghai", name: "Shanghai" },
        { zone: "Asia/Singapore", name: "Singapore" },
        { zone: "Asia/Tokyo", name: "Tokyo" },
        { zone: "Asia/Seoul", name: "Seoul" },
        { zone: "Australia/Sydney", name: "Sydney" },
        { zone: "Pacific/Auckland", name: "Auckland" }
    ]

    readonly property var fallback: ["America/New_York", "Asia/Tokyo"]

    function nameOf(zone: string): string {
        return root.cities.find(city => city.zone === zone)?.name
            ?? (zone.split("/").pop() ?? "").replace(/_/g, " ")
    }

    // Minutes east of UTC, by zone. A zone not read yet is the local one.
    property var offsets: ({})
    // The machine's own zone, "Europe/Madrid".
    property string local: ""

    // `date` as the wall clock of `zone` reads it.
    function at(date: var, zone: string): date {
        const minutes = root.offsets[zone]
        if (minutes === undefined)
            return date
        return new Date(date.getTime() + (minutes + date.getTimezoneOffset()) * 60000)
    }

    // How far ahead of here it is: "+9 h", "−6 h", "+5:30 h", "" when level.
    function aheadOf(date: var, zone: string): string {
        const minutes = root.offsets[zone]
        const gap = minutes === undefined ? 0 : minutes + date.getTimezoneOffset()
        if (gap === 0)
            return ""
        const whole = Math.floor(Math.abs(gap) / 60)
        const rest = Math.abs(gap) % 60
        return `${gap > 0 ? "+" : "−"}${whole}${rest > 0 ? `:${String(rest).padStart(2, "0")}` : ""} h`
    }

    property int watchers: 0

    function subscribe(): void {
        root.watchers += 1
    }

    function release(): void {
        root.watchers = Math.max(0, root.watchers - 1)
    }

    readonly property Timer hourly: Timer {
        interval: 3600000
        repeat: true
        triggeredOnStart: true
        running: root.watchers > 0
        onTriggered: root.reader.running = true
    }

    readonly property Process reader: Process {
        command: ["sh", "-c",
            'readlink -f /etc/localtime; for zone; do echo "$zone $(TZ=$zone date +%z)"; done', "sh"]
            .concat(root.cities.map(city => city.zone))
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                root.local = (lines.shift() ?? "").split("/zoneinfo/")[1] ?? ""
                const next = ({})
                for (const line of lines) {
                    const found = line.match(/^(\S+) ([+-])(\d\d)(\d\d)$/)
                    if (found)
                        next[found[1]] = (found[2] === "-" ? -1 : 1) * (Number(found[3]) * 60 + Number(found[4]))
                }
                root.offsets = next
            }
        }
    }
}
