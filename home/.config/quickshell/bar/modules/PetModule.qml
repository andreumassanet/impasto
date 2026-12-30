// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   M O D U L E                                                    │
// │   pet · the active pet, the shelf when open                              │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"
import "../island"

// The module around `PetFace`: the chip, and the pet's panel for its detail,
// so it looks the same wherever it is opened. The ring is progress to the next
// level, white because it warns about nothing.
Item {
    id: root

    property bool compact: false

    implicitWidth: holder.implicitWidth
    implicitHeight: holder.implicitHeight

    Component.onCompleted: PetService.subscribe()
    Component.onDestruction: PetService.release()

    Loader {
        id: holder
        anchors.fill: parent
        sourceComponent: root.compact ? chip : detail
    }

    Component {
        id: chip

        Item {
            Item {
                id: mark

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.capsuleHeight
                height: Theme.capsuleHeight

                RingIndicator {
                    anchors.fill: parent
                    thickness: 2.5
                    progress: PetService.progress
                    trackColor: Theme.indicatorDim
                    fillColor: Theme.indicator

                    PetFace {
                        anchors.centerIn: parent
                        size: Math.round(Theme.capsuleHeight * 0.56)
                        lively: true
                    }
                }
            }
        }
    }

    Component {
        id: detail

        PetPanel {}
    }
}
