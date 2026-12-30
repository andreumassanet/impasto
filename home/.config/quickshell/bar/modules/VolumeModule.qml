// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   V O L U M E   M O D U L E                                              │
// │   volume · the output's level as a ring                                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// The ring is the level and the icon the output device; it opens the sound's
// page (`SoundDetail`). The ring stays white: volume is a choice, not a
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
                progress: AudioService.muted ? 0 : AudioService.volume / 100
                trackColor: Theme.indicatorDim
                fillColor: Theme.indicator

                Icon {
                    anchors.centerIn: parent
                    name: AudioService.icon
                    size: Math.round(Theme.capsuleHeight * 0.5)
                    color: AudioService.muted ? Theme.textMuted : Theme.indicator
                }
            }
        }
    }
}
