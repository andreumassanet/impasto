// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N O T I F I C A T I O N   F A C E                                      │
// │   who a notification is from · a picture, an application or a symbol     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Widgets

import "../theme"
import "../services"

// The square a notification starts with, on the island and in every list: the
// picture that was sent, with the application on its corner; else the
// application's icon; else one of this shell's own, on the accent, or on red
// for a critical one (`NotificationService.faceOf`).
Item {
    id: root

    property string icon: ""
    property string appName: ""
    property string body: ""
    property string image: ""
    property bool critical: false

    readonly property var face: NotificationService.faceOf(root.icon, root.appName, root.image, root.critical)

    ClippingRectangle {
        anchors.fill: parent
        radius: width * Theme.pictureCorner
        // None behind a picture or an icon, which bring their own.
        color: photo.visible || mark.visible ? "transparent"
            : root.critical ? Theme.redFill : Theme.accentFill

        Image {
            id: photo

            anchors.fill: parent
            source: root.face.picture
            visible: root.face.picture !== "" && status === Image.Ready
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(2 * root.width, 2 * root.height)
        }

        Image {
            id: mark

            anchors.fill: parent
            source: photo.visible ? "" : root.face.app
            visible: !photo.visible && root.face.app !== "" && status === Image.Ready
            asynchronous: true
            sourceSize: Qt.size(2 * root.width, 2 * root.height)
        }

        Icon {
            anchors.centerIn: parent
            // Not while a picture is still being read, which would flash it.
            visible: !photo.visible && !mark.visible
                && photo.status !== Image.Loading && mark.status !== Image.Loading
            name: root.face.symbol.name
            level: root.face.symbol.level ?? 1
            off: root.face.symbol.off ?? false
            charging: root.face.symbol.charging ?? false
            size: Math.round(root.width * 0.58)
            active: true
            color: Theme.accentOn
        }
    }

    NotificationBadge {
        shown: photo.visible
        x: -4
        y: parent.height - height + 4
        size: Math.round(Math.max(16, root.width * 0.38))
        icon: root.icon
        appName: root.appName
        body: root.body
    }
}
