// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N O T I F I C A T I O N   L A Y E R                                    │
// │   an arriving notification · picture, text and actions                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell


import "../../theme"
import "../../services"
import "../../components"

// The island while a notification is shown, in one row as an incoming call is
// on a phone: the sender's picture with the app's mark on its corner, the
// title with the app and the time at its far end, up to two lines of body,
// and up to two short buttons at the end, the first in the accent. More or
// longer buttons share the width in a row underneath
// (`NotificationService.inlineButtons`). Under the pointer, a cross on the
// picture's corner closes it; a click anywhere else is the default action, or
// closes it when it has none, and a right click always closes it.
Item {
    id: root

    readonly property var notification: NotificationService.current
    readonly property bool critical: NotificationService.critical
    readonly property var defaultAction: NotificationService.defaultAction(root.notification)
    readonly property var buttons: NotificationService.buttonsOf(root.notification)
    readonly property bool inline: NotificationService.inlineButtons(root.notification)

    HoverHandler {
        id: hover

        // The whole island: the cross stands out past the row.
        margin: NotificationService.toastPadding

        // A pointer that was already there when it arrived is not somebody
        // reaching for it, so only one that moves holds it.
        property point first
        readonly property point at: point.scenePosition

        onHoveredChanged: {
            hover.first = hover.at
            if (!hover.hovered)
                NotificationService.watched = false
        }
        onAtChanged: {
            if (hover.hovered && Math.hypot(hover.at.x - hover.first.x, hover.at.y - hover.first.y) > 4)
                NotificationService.watched = true
        }
    }

    Component.onDestruction: NotificationService.watched = false

    // ── THE ROW ─────────────────────────────────────────────────────────────

    Item {
        id: row

        width: parent.width
        height: NotificationService.toastRow

        // Under the row's controls, so the buttons keep their own clicks.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: event => {
                if (event.button === Qt.LeftButton && root.defaultAction !== null)
                    NotificationService.invoke(root.defaultAction)
                else
                    NotificationService.close()
            }
        }

        NotificationFace {
            id: face

            width: NotificationService.toastPicture
            height: width
            anchors.verticalCenter: parent.verticalCenter
            icon: root.notification ? (root.notification.appIcon || root.notification.desktopEntry || "") : ""
            appName: root.notification?.appName ?? ""
            body: root.notification?.body ?? ""
            image: root.notification?.image ?? ""
            critical: root.critical

            // The cross, ringed in the island's own black to stand off the
            // picture. Larger to press than to look at.
            Rectangle {
                id: cross

                x: -8
                y: -8
                width: 24
                height: 24
                radius: width / 2
                color: Theme.island
                opacity: hover.hovered ? 1 : 0
                visible: opacity > 0
                scale: hover.hovered ? 1 : 0.6

                Behavior on opacity { Fade {} }
                Behavior on scale { Move { duration: Theme.durationMedium } }

                Rectangle {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    radius: width / 2
                    color: press.containsMouse ? Theme.text : Theme.surfaceRaisedIn(QsWindow.window)

                    Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                    Icon {
                        anchors.centerIn: parent
                        name: "close"
                        size: 12
                        color: press.containsMouse ? Theme.island : Theme.text
                    }
                }

                MouseArea {
                    id: press

                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: NotificationService.close()
                }
            }
        }

        Column {
            anchors.left: face.right
            anchors.leftMargin: NotificationService.textGap
            anchors.right: actions.visible ? actions.left : parent.right
            anchors.rightMargin: actions.visible ? NotificationService.textGap : 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Item {
                width: parent.width
                height: title.implicitHeight

                Text {
                    id: title

                    width: parent.width - (meta.visible ? meta.implicitWidth + 10 : 0)
                    textFormat: Text.PlainText
                    text: root.notification ? root.notification.summary : ""
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.DemiBold
                    color: root.critical ? Theme.indicatorBad : Theme.text
                }

                // Which app, and that it is now. Not beside buttons, which
                // already fill the end of the row.
                Text {
                    id: meta

                    anchors.right: parent.right
                    anchors.baseline: title.baseline
                    visible: !actions.visible
                    textFormat: Text.PlainText
                    text: [NotificationService.senderOf(root.notification?.appName ?? ""), Tr.t("now")]
                        .filter(part => part !== "").join(" · ")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textMuted
                }
            }

            Text {
                width: parent.width
                visible: text !== ""
                text: NotificationService.withoutImages(root.notification?.body)
                // Applications send Pango markup and the server advertises
                // support for it, so it is rendered rather than shown as tags.
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                elide: Text.ElideRight
                maximumLineCount: 2
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                color: Theme.textMuted
            }
        }

        Row {
            id: actions

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.inline && root.buttons.length > 0
            spacing: NotificationService.buttonGap

            Repeater {
                model: actions.visible ? root.buttons : []

                PillButton {
                    required property var modelData
                    required property int index

                    height: NotificationService.buttonHeight
                    horizontalPadding: NotificationService.buttonPad / 2
                    text: modelData.text
                    active: index === 0
                    onClicked: NotificationService.invoke(modelData)
                }
            }
        }
    }

    // ── MORE BUTTONS ────────────────────────────────────────────────────────

    // Under the row, sharing the width.
    Row {
        id: stacked

        y: row.height + NotificationService.stackedRow - height
        width: parent.width
        height: Theme.controlHeight
        visible: !root.inline
        spacing: NotificationService.buttonGap

        Repeater {
            model: root.inline ? [] : root.buttons

            PillButton {
                required property var modelData
                required property int index

                width: (stacked.width - (root.buttons.length - 1) * stacked.spacing) / root.buttons.length
                height: stacked.height
                clip: true
                text: modelData.text
                active: index === 0
                onClicked: NotificationService.invoke(modelData)
            }
        }
    }
}
