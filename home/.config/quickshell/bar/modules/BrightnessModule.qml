// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B R I G H T N E S S   M O D U L E                                      │
// │   brightness · the focused screen's level as a ring                      │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Hidden when no screen can be dimmed. It opens the brightness page
// (`BrightnessDetail`). The ring is white: brightness is a choice, not a
// warning.
Item {
    id: root

    property bool compact: false

    implicitWidth: holder.implicitWidth
    implicitHeight: holder.implicitHeight

    Loader {
        id: holder
        anchors.fill: parent
        sourceComponent: root.compact ? chip : null
    }

    Component {
        id: chip

        Item {
            RingIndicator {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.capsuleHeight
                height: Theme.capsuleHeight
                thickness: 2.5
                progress: BrightnessService.slider / 100
                trackColor: Theme.indicatorDim
                fillColor: Theme.indicator

                Icon {
                    anchors.centerIn: parent
                    name: "sun"
                    size: Math.round(Theme.capsuleHeight * 0.5)
                    level: BrightnessService.slider / 100
                    active: true
                    color: Theme.indicator
                }
            }
        }
    }
}
