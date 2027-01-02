// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N O T I F I C A T I O N   R O W                                        │
// │   one kept notification · who sent it, what it says, when                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

import "../theme"
import "../services"

// An entry of `NotificationService.history`. A click is the notification's
// default action while it is open, else brings up the application that sent it;
// the island gets out of the way of the window that comes up. Under the
// pointer the application's name gives way to the button that drops it.
JoinedRow {
    id: root

    property var entry: null

    // Two columns of the control centre: no room for who and when.
    readonly property bool narrow: root.width < 320
    readonly property string sender: NotificationService.senderOf(root.entry?.appName ?? "")
    readonly property bool critical: root.entry?.urgency === NotificationUrgency.Critical
    readonly property bool opens: root.entry !== null && NotificationService.opens(root.entry)
    // One line, whatever was sent: the markup stays, the breaks do not.
    readonly property string body: String(root.entry?.body ?? "").replace(/(<br\s*\/?>|\s)+/g, " ").trim()

    implicitHeight: Theme.rowTall
    padding: 13
    interactive: root.opens
    title: ""
    onClicked: {
        if (NotificationService.open(root.entry) && ModuleService.shownPanel !== "")
            ModuleService.togglePanel(ModuleService.shownPanel)
    }

    readonly property string ago: {
        const minutes = Math.floor((clock.date.getTime() - (root.entry?.time ?? 0)) / 60000)
        if (!root.entry?.time || minutes < 1)
            return Tr.t("now")
        return minutes < 60 ? `${minutes} min`
            : minutes < 24 * 60 ? `${Math.floor(minutes / 60)} h` : `${Math.floor(minutes / 1440)} d`
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    HoverHandler { id: hover }

    media: Item {
        width: root.width - 2 * root.padding
        height: 36

        NotificationFace {
            id: face

            anchors.verticalCenter: parent.verticalCenter
            width: 34
            height: 34
            icon: root.entry?.icon ?? ""
            appName: root.entry?.appName ?? ""
            body: root.entry?.body ?? ""
            image: root.entry?.image ?? ""
            critical: root.critical
        }

        Column {
            anchors.left: face.right
            anchors.leftMargin: Theme.rowGap
            anchors.right: end.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                textFormat: Text.PlainText
                text: root.entry?.summary ?? ""
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                font.weight: Font.Medium
                color: root.critical ? Theme.indicatorBad : Theme.text
            }

            Text {
                width: parent.width
                visible: text !== ""
                text: root.body
                textFormat: Text.StyledText
                elide: Text.ElideRight
                maximumLineCount: 1
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textMuted
            }
        }

        Item {
            id: end

            anchors.right: parent.right
            width: Math.max(hover.hovered ? drop.width : 0, root.narrow ? 0 : sender.width)
            height: parent.height

            Row {
                id: sender

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.narrow
                opacity: hover.hovered ? 0 : 1

                Text {
                    width: Math.min(implicitWidth, 90)
                    textFormat: Text.PlainText
                    text: root.sender
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textFaint
                }

                Text {
                    textFormat: Text.PlainText
                    text: (root.sender !== "" ? " · " : "") + root.ago
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.features: ({ "tnum": 1 })
                    color: Theme.textFaint
                }
            }

            IconButton {
                id: drop

                anchors.right: parent.right
                anchors.rightMargin: -6
                anchors.verticalCenter: parent.verticalCenter
                visible: hover.hovered
                icon: "close"
                onClicked: NotificationService.remove(root.entry)
            }
        }
    }
}
