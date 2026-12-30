// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D E T A I L   F A C E                                                  │
// │   a module's expanded view · its card or its menu                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../services"
import "../modules"

// A module opened from the bar: its detail or, where the control centre has a
// page for it, that page at its own size (`DynamicIsland.moduleSize`).
Item {
    id: root

    property string moduleId: ""

    signal closed()

    Loader {
        anchors.fill: parent
        sourceComponent: root.moduleId === "network" ? wifi
            : root.moduleId === "bluetooth" ? bluetooth
            : root.moduleId === "volume" ? sound
            : root.moduleId === "brightness" ? brightness
            : card
    }

    Component {
        id: wifi

        NetworkDetail {
            backable: false
            onPageRequested: panel => ModuleService.requestPanel(panel)
        }
    }

    Component {
        id: bluetooth

        BluetoothDetail {
            backable: false
            onPageRequested: panel => ModuleService.requestPanel(panel)
        }
    }

    Component {
        id: sound

        SoundDetail { backable: false }
    }

    Component {
        id: brightness

        BrightnessDetail { backable: false }
    }

    Component {
        id: card

        Module {
            moduleId: root.moduleId
            compact: false
        }
    }
}
