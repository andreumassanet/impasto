// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   A V A T A R                                                            │
// │   a face, or the letters that stand in for one                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Widgets

import "../theme"
import "../services"

// A round picture, or initials when there is none (the common case: most
// machines have no `~/.face`).
Item {
    id: root

    property string source: ""
    property string initials: "?"
    // A ring round it, for a surface that wants one.
    property color ring: "transparent"

    implicitWidth: 86
    implicitHeight: 86

    ClippingRectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.surfaceHoverIn(QsWindow.window)
        border.color: root.ring
        border.width: root.ring.a > 0 ? 2 : 0
        contentUnderBorder: true

        Image {
            id: picture

            anchors.fill: parent
            // The revision is a fragment: a new key for the image cache, and
            // the same file read, so a picture replaced in place shows.
            source: root.source !== "" ? `file://${root.source}#${AccountService.revision}` : ""
            visible: root.source !== "" && picture.status === Image.Ready
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: Math.round(root.width * 2)
            sourceSize.height: Math.round(root.height * 2)
        }

        Text {
            anchors.centerIn: parent
            visible: !picture.visible
            textFormat: Text.PlainText
            text: root.initials
            font.family: Theme.fontFamily
            font.pixelSize: Math.round(root.height * 0.36)
            font.weight: Font.DemiBold
            color: Theme.text
        }
    }
}
