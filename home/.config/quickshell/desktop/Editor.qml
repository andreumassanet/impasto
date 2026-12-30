// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   E D I T O R                                                            │
// │   a widget grown into its own settings                                   │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Widgets

import "../theme"
import "../services"
import "../components"

// The card starts as the widget, on its squares and with its face on, and
// grows into the editor from the corner nearest the screen's middle outwards,
// so it never leaves the board; closed, it shrinks back into the widget. The
// widget itself stands aside meanwhile (`DesktopService.grown`). What lives on
// an edge, a deck of notes or a spectrum, is not a card to grow: its editor
// comes out beside it and the strip stays in sight.
//
// One per key, from `Desktop.qml`, which drops it on `gone`. Fills the board.
Item {
    id: root

    required property string modelData
    required property Item board

    signal gone(string key)

    readonly property string key: root.modelData
    readonly property var row: DesktopService.entryOf(root.key)
    readonly property bool edged: DesktopService.isEdge(root.row)
    readonly property bool picking: DesktopService.picking === root.key
    readonly property bool open: DesktopService.selected === root.key && root.row !== null
    readonly property var box: DesktopService.geometry(root.row ?? ({}), root.board.width, root.board.height)

    // False for the first frame, so the card is seen growing.
    property bool shown: false
    // Where the widget was when it opened: a change of size moves the widget
    // and not the control that was just pressed.
    property var from: null

    anchors.fill: parent

    Component.onCompleted: {
        root.from = root.box
        if (!root.edged)
            DesktopService.grown = DesktopService.grown.concat([root.key])
        Qt.callLater(() => root.shown = Qt.binding(() => root.open))
    }

    Component.onDestruction: {
        DesktopService.typing = false
        DesktopService.grown = DesktopService.grown.filter(key => key !== root.key)
    }

    onShownChanged: root.shown ? leaving.stop() : leaving.restart()

    Timer {
        id: leaving
        interval: root.row === null ? 0 : Theme.durationMorph
        onTriggered: root.gone(root.key)
    }

    ClippingRectangle {
        id: card

        readonly property int margin: Theme.desktopGutter
        readonly property var from: root.from ?? root.box
        readonly property string edge: root.edged ? root.row?.edge ?? "" : ""
        readonly property real wide: Math.min(root.picking ? Theme.pickerWidth : Theme.editorWidth,
            root.board.width - 2 * card.margin)
        readonly property real tall: Math.min(root.picking ? 560 : editor.wanted,
            root.board.height - 2 * card.margin)

        // The side of the board the widget is on is the side that stays put.
        readonly property bool fromRight: card.from.x + card.from.width / 2 > root.board.width / 2
        readonly property bool fromBottom: card.from.y + card.from.height / 2 > root.board.height / 2

        readonly property real restX: card.edge === "left" ? card.from.x + card.from.width + card.margin
            : card.edge === "right" ? card.from.x - card.wide - card.margin
            : card.edge === "bottom" ? card.from.x + (card.from.width - card.wide) / 2
            : card.fromRight ? card.from.x + card.from.width - card.wide : card.from.x
        readonly property real restY: card.edge === "bottom" ? root.box.y - card.tall - card.margin
            : card.edge !== "" ? card.from.y + (card.from.height - card.tall) / 2
            : card.fromBottom ? card.from.y + card.from.height - card.tall : card.from.y

        readonly property real openX: Math.max(card.margin,
            Math.min(root.board.width - card.margin - card.wide, card.restX))
        readonly property real openY: Math.max(card.margin,
            Math.min(root.board.height - card.margin - card.tall, card.restY))

        readonly property bool grown: root.shown || root.edged
        readonly property bool bare: DesktopService.bare(root.row)

        x: card.grown ? card.openX : root.box.x
        y: card.grown ? card.openY : root.box.y
        width: card.grown ? card.wide : root.box.width
        height: card.grown ? card.tall : root.box.height
        radius: card.grown ? Theme.radiusLarge : Theme.widgetRadius
        color: card.grown ? Theme.island : card.bare ? Qt.alpha(Theme.island, 0)
            : Theme.deskSolid ? Qt.alpha(Theme.island, DesktopService.opacityOf(root.row) / 100)
            : Theme.groundAt(Theme.deskStyle, DesktopService.opacityOf(root.row) / 100)

        // Beside an edge it fades and settles instead.
        opacity: !root.edged || root.shown ? 1 : 0
        scale: !root.edged || root.shown ? 1 : 0.94
        transformOrigin: card.edge === "left" ? Item.Left : card.edge === "right" ? Item.Right : Item.Bottom

        Behavior on x { Move {} }
        Behavior on y { Move {} }
        Behavior on width { Move {} }
        Behavior on height { Move {} }
        Behavior on radius { Move {} }
        Behavior on scale { Move {} }
        Behavior on opacity { Fade { duration: Theme.durationFast } }
        Behavior on color { ColorAnimation { duration: root.shown ? Theme.durationFast : Theme.durationMorph } }

        // Nothing under the card hears the pointer.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            hoverEnabled: true
            onWheel: event => event.accepted = true
        }

        Loader {
            width: root.box.width
            height: root.box.height
            active: !root.edged && opacity > 0
            opacity: root.shown ? 0 : 1
            enabled: false

            Behavior on opacity { Fade { duration: Theme.durationFast } }

            sourceComponent: Face {
                moduleId: root.row?.id ?? ""
                family: DesktopService.familyOf(root.row)
                variant: DesktopService.variantOf(root.row)
                ink: DesktopService.inkFor(root.row)
                row: root.row
            }
        }

        EditorPage {
            id: editor

            width: card.wide
            height: card.height
            key: root.key
            row: root.row
            shown: root.shown && !root.picking
            opacity: editor.shown ? 1 : 0
            visible: opacity > 0

            Behavior on opacity { Fade { duration: Theme.durationFast } }
        }

        Loader {
            width: card.wide
            height: card.tall
            active: root.picking || opacity > 0 && item !== null
            opacity: root.picking && root.shown ? 1 : 0

            Behavior on opacity { Fade { duration: Theme.durationFast } }

            sourceComponent: Picker { key: root.key; row: root.row }
        }
    }
}
