// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C   A   L   E   N   D   A   R       M   O   D   U   L   E              │
// │   date · the month when open                                             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../services"
import "../island/controls"

// The date on the chip, and the control centre's month as the detail rather
// than a second one. Bare: the island is the card.
Item {
    id: root

    CalendarCard {
        anchors.fill: parent
        bare: true
        roomy: true
        padding: 0
        onPanelRequested: panel => ModuleService.requestPanel(panel)
    }
}
