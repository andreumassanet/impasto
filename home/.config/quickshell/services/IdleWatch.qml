// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I D L E   W A T C H                                                    │
// │   one idle timeout · a monitor built anew for each value                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Wayland

// An `IdleMonitor` whose timeout changes after it exists stops reporting
// (Quickshell 0.3.2 asks the compositor again but listens to the old request),
// and every timeout changes once at startup, when the settings are read.
Variants {
    id: root

    property int minutes: 0
    property bool held: false
    readonly property bool isIdle: root.instances[0]?.isIdle ?? false

    model: root.minutes > 0 && !root.held ? [root.minutes * 60] : []

    IdleMonitor {
        required property int modelData

        timeout: modelData
        respectInhibitors: true
    }
}
