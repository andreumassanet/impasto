// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B A R                                                                  │
// │   a level as a thin bar                                                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../services"
import "../../components"

UsageBar {
    property var ink: DesktopService.inkFor(null)

    implicitHeight: 6
    trackColor: ink.raised
    fillColor: ink.accent
}
