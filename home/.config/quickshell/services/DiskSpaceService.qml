// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D I S K   S P A C E   S E R V I C E                                    │
// │   a word before a disk is full                                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../theme"

// Looks once an hour at the local file systems and says so when one is nearly
// full: at 90 % with little left, and critically at 97 %, where programs start
// failing to save. Each is told once, until the disk is back under 85 %.
Singleton {
    id: root

    readonly property real full: 0.9
    readonly property real critical: 0.97
    readonly property real fine: 0.85
    // A large disk at 90 % still has room.
    readonly property real roomy: 30 * 1024 * 1024 * 1024

    // mount → the level told, 1 or 2.
    property var told: ({})

    function levelOf(used: real, available: real): int {
        const share = used / (used + available)
        return available > root.roomy || share < root.full ? 0 : share < root.critical ? 1 : 2
    }

    function judge(mount: string, used: real, available: real): void {
        const level = root.levelOf(used, available)
        if (used / (used + available) < root.fine) {
            delete root.told[mount]
            NoticeService.retract(`disk:${mount}`)
            return
        }
        if (level <= (root.told[mount] ?? 0))
            return
        root.told[mount] = level
        NoticeService.say(`disk:${mount}`, {
            summary: Tr.t(level === 2 ? "%1 is full" : "%1 is almost full").arg(mount),
            body: Tr.t("%1 left").arg(StatsService.bytes(available)),
            icon: "drive-harddisk",
            critical: level === 2
        })
    }

    function look(): void {
        root.reader.running = true
    }

    readonly property Timer hourly: Timer {
        interval: 3600000
        repeat: true
        running: true
        onTriggered: root.look()
    }

    // `-l` leaves out network mounts, where df can wait forever. The mount
    // comes last, since it may hold spaces.
    readonly property Process reader: Process {
        command: ["df", "-l", "-B1", "--output=used,avail,target",
            "-x", "tmpfs", "-x", "devtmpfs", "-x", "squashfs", "-x", "overlay", "-x", "efivarfs", "-x", "iso9660"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const found = /^\s*(\d+)\s+(\d+)\s+(\/.*)$/.exec(line)
                // An AppImage mounts itself, always full.
                if (found && Number(found[1]) > 0 && !found[3].startsWith("/tmp/.mount_"))
                    root.judge(found[3], Number(found[1]), Number(found[2]))
            }
        }
    }
}
