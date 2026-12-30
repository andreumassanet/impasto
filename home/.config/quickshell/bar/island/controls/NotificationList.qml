// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N O T I F I C A T I O N   L I S T                                      │
// │   notification history                                                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Widgets

import "../../../theme"
import "../../../services"
import "../../../components"

// The history kept by the shell's notification server: a heading with the way
// to clear it, and the notifications as joined rows on the island itself.
Item {
    id: root

    readonly property int kept: NotificationService.history.length

    CardHeading {
        id: heading

        // Clear of the badge that takes the block off.
        leftPadding: ControlsService.editing ? 22 : 6
        text: root.kept > 0 ? `${Tr.t("Notifications")} · ${root.kept}` : Tr.t("Notifications")
        action: root.kept > 0 ? Tr.t("Clear") : ""
        onActed: NotificationService.clearHistory()
    }

    // Said rather than left blank.
    Card {
        anchors.fill: list
        visible: root.kept === 0

        Column {
            anchors.centerIn: parent
            spacing: 8

            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: "bell"
                size: Theme.iconHuge
                color: Theme.textFaint
            }

            Text {
                text: Tr.t("Nothing new")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textMuted
            }
        }
    }

    // Cut with the list's own corners, so a row scrolled half under the edge
    // still ends it.
    ClippingRectangle {
        id: list

        anchors.fill: parent
        anchors.topMargin: Theme.cardTitled
        visible: root.kept > 0
        color: "transparent"
        radius: Theme.radiusMedium

        ListView {
            anchors.fill: parent
            spacing: Theme.joinGap
            model: ScriptModel {
                values: NotificationService.history
            }

            delegate: NotificationRow {
                required property var modelData
                required property int index

                width: ListView.view.width
                entry: modelData
                first: index === 0
                last: index === root.kept - 1
            }
        }
    }
}
