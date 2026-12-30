// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P H O T O   F A C E                                                    │
// │   a picture of your own · to the edge, or as a print                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell.Widgets

import "../../theme"
import "../../services"
import "../../components"

// The widget draws no capsule for it (`DesktopService.bare`): the picture, or
// the paper it is printed on, is the widget. Its caption is written on the
// print's border, or over the foot of the picture.
//
// The picture is chosen in the widget's editor; at rest a click opens it in
// imv.
WidgetFace {
    id: root

    readonly property string source: DesktopService.pictureOf(root.row)
    readonly property string caption: typeof root.row?.caption === "string" ? root.row.caption.trim() : ""
    readonly property bool lost: picture.status === Image.Error
    readonly property bool empty: root.source === "" || root.lost
    readonly property bool framed: root.variant === "print"
    readonly property int border: root.framed ? 12 : 0
    readonly property int chin: root.framed ? Math.round(root.side * 0.2) : 0

    // Decoded at the family's size rather than the animated one, so a resize
    // does not load the file again on every frame.
    readonly property var still: DesktopService.sizeFor(root.family)

    Rectangle {
        anchors.fill: parent
        visible: root.framed && !root.empty
        radius: Theme.widgetRadius
        color: Theme.photoPaper
    }

    ClippingRectangle {
        x: root.border
        y: root.border
        width: parent.width - 2 * root.border
        height: parent.height - root.border - Math.max(root.border, root.chin)
        visible: !root.empty
        radius: Theme.widgetRadius - root.border
        color: root.ink.raised

        Image {
            id: picture

            anchors.fill: parent
            source: root.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: root.still.width * 2
            sourceSize.height: root.still.height * 2
        }

        Rectangle {
            visible: !root.framed && root.caption !== ""
            anchors.bottom: parent.bottom
            width: parent.width
            height: root.side * 0.45
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(Theme.island, 0) }
                GradientStop { position: 1; color: Qt.alpha(Theme.island, 0.75) }
            }
        }
    }

    Text {
        x: root.pad + (root.framed ? 4 : 2)
        y: root.framed ? parent.height - root.chin : parent.height - height - 12
        width: parent.width - 2 * x
        height: root.framed ? root.chin : implicitHeight
        visible: !root.empty && root.caption !== ""
        horizontalAlignment: root.framed ? Text.AlignHCenter : Text.AlignLeft
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        text: root.caption
        textFormat: Text.PlainText
        font.family: Theme.fontSignature
        font.pixelSize: root.scaled(root.framed ? 25 : 28)
        color: root.framed ? Theme.paperInk : Theme.scrimText
    }

    // The capsule the other widgets are drawn on, at the desktop's opacity.
    Rectangle {
        anchors.fill: parent
        visible: root.empty
        radius: Theme.widgetRadius
        color: Qt.alpha(root.ink.ground, DesktopService.opacityOf(root.row) / 100)

        Empty {
            ink: root.ink
            icon: "image"
            title: root.lost ? Tr.t("Picture not found") : Tr.t("No picture")
            action: root.row !== null ? Tr.t("Choose…") : ""
            onChosen: {
                DesktopService.edit(true, DesktopService.nameOf(root.row))
                DesktopService.selected = root.row.key
            }
        }
    }

    // Disabled while arranging, with the rest of the face.
    HoverHandler {
        enabled: root.row !== null && !root.empty
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        enabled: root.row !== null && !root.empty
        acceptedButtons: Qt.LeftButton
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: DesktopService.openPicture(root.row)
    }
}
