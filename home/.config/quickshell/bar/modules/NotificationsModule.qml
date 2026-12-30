// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N O T I F I C A T I O N S   M O D U L E                                │
// │   notifications · unread count, history when open                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// A bell (crossed out in Do Not Disturb) with the pending count. The detail is
// the kept history, with Do Not Disturb and Clear.
Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    ModuleCard {
        id: card

        readonly property int kept: NotificationService.history.length
        // Rows shown before the list scrolls.
        readonly property int shown: Math.min(6, card.kept)

        reading: false
        title: card.kept === 0 ? "" : card.kept === 1 ? Tr.t("1 notification")
            : Tr.t("%1 notifications").arg(card.kept)
        subtitle: NotificationService.doNotDisturb ? Tr.t("Do Not Disturb") : ""

        actions: [
            RoundButton {
                icon: "bell"
                off: NotificationService.doNotDisturb
                active: NotificationService.doNotDisturb
                onClicked: NotificationService.toggleDoNotDisturb()
            },
            RoundButton {
                icon: "trash"
                available: card.kept > 0
                onClicked: NotificationService.clearHistory()
            }
        ]

        Rise {
            order: 1
            width: parent.width
            height: card.kept > 0 ? Theme.listHeight(card.shown, Theme.rowTall) : Theme.rowTall

            // Said rather than left blank.
            JoinedRow {
                visible: card.kept === 0
                width: parent.width
                implicitHeight: Theme.rowTall
                interactive: false
                icon: "bell"
                title: Tr.t("Nothing new")
            }

            ListView {
                width: parent.width
                height: parent.height
                visible: card.kept > 0
                clip: true
                spacing: Theme.joinGap
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel {
                    values: NotificationService.history
                }

                delegate: NotificationRow {
                    required property var modelData
                    required property int index

                    width: ListView.view.width
                    entry: modelData
                    first: index === 0
                    last: index === card.kept - 1
                }
            }
        }
    }
}
