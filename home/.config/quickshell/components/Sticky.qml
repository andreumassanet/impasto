// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S T I C K Y                                                            │
// │   one note as paper · the title, the body in handwriting, the colour     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"
import "../services"

// A sticky note: pastel paper, a title and a handwritten body, used wherever
// a note appears (deck cards, desktop widget, edge tab, tray). The ink is a
// fixed dark (`Theme.paper*`), not the palette's text colour.
Item {
    id: root

    property var note: null

    // What an empty deck says, on plain paper.
    property string placeholder: ""

    property int padding: 14
    property int radius: Theme.radiusMedium
    property int titleSize: Theme.fontSizeSmall
    property int bodySize: 16
    property bool showAge: true

    readonly property color paper: NotesService.paperOf(root.note ? root.note.tint : "yellow")
    readonly property bool titled: root.note && (root.note.title ?? "").trim() !== ""
    readonly property string title: root.note ? NotesService.titleOf(root.note) : ""
    readonly property var pieces: NotesService.pieces(root.note ? root.note.text : root.placeholder)
    readonly property color ink: root.note ? Theme.paperInk : Theme.paperInkMuted

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.paper
    }

    Item {
        id: head

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        anchors.topMargin: root.padding - 4
        height: root.titleSize + 8

        Text {
            anchors.left: parent.left
            anchors.right: age.visible ? age.left : parent.right
            anchors.rightMargin: age.visible ? 8 : 0
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: root.title
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: root.titleSize
            font.weight: Font.DemiBold
            color: root.titled ? Theme.paperInk : Theme.paperInkMuted
        }

        Text {
            id: age

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showAge && root.note !== null
            textFormat: Text.PlainText
            text: root.note ? NotesService.ageOf(root.note.edited) : ""
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLabel
            font.features: ({ "tnum": 1 })
            color: Theme.paperInkMuted
        }
    }

    // Each piece takes the room the ones above it left, and the one that runs
    // out of it is cut with an ellipsis.
    Item {
        id: room

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: head.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        anchors.topMargin: 4
        anchors.bottomMargin: root.padding - 2

        Column {
            width: parent.width

            Repeater {
                model: root.pieces

                Item {
                    id: piece

                    required property var modelData

                    readonly property real remaining: room.height - piece.y
                    readonly property int inset: piece.modelData.box === "" ? 0 : root.bodySize + 6

                    width: parent.width
                    height: words.height
                    opacity: piece.remaining < words.lineRise ? 0 : 1

                    Icon {
                        visible: piece.inset > 0
                        y: Math.round((words.lineRise - height) / 2)
                        name: piece.modelData.box === "done" ? "tasks" : "square"
                        size: root.bodySize
                        active: piece.modelData.box === "done"
                        color: root.ink
                    }

                    Text {
                        id: words

                        // One line's height, which the box is centred on.
                        readonly property real lineRise: root.bodySize * 1.3

                        x: piece.inset
                        width: parent.width - x
                        text: piece.modelData.text
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: Math.max(1, Math.floor(piece.remaining / words.lineRise))
                        elide: Text.ElideRight
                        font.family: Theme.fontHand
                        font.pixelSize: root.bodySize
                        lineHeight: 1.1
                        color: root.ink
                    }
                }
            }
        }
    }
}
