// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B A R   C H I P                                                        │
// │   one bar item, placed by the layout                                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import Quickshell
import "../../theme"
import "../../services"
import "../../components"
import "../modules"

// One item on the bar. A module is drawn by `ChipFace` (symbol or ring, with
// its figure never, always or on hover), and a click asks the bar to open its
// detail in the island (`Bar.qml`). A button opens or closes its panel.
//
// Sharing a capsule, the chip is drawn inside it, the ring at 0.85 so it does
// not touch the capsule's outline. Alone, the chip is the capsule: a full-size
// ring, a circular button, or a pill just wide enough for symbol and figure.
//
// `reveal` is animated here and the Row reads the resulting width each frame,
// so each chip has exactly one clock.
Item {
    id: root

    property string moduleId: ""

    property bool alone: false

    // The piece's own look, "" for the bar's (`SettingsService.barItems`).
    property string ownShape: ""
    property string ownFigure: ""
    property string ownWhen: ""
    // A connected device (`DeviceService`) under the "devices" piece.
    property var device: null
    readonly property string figure: ModuleService.figureOf(root.ownFigure)
    // The figure waits for the pointer in a card under the piece, not beside it.
    readonly property bool cardHover: root.figure === "hover" && SettingsService.chipHover === "card"

    readonly property bool button: ModuleService.isButton(root.moduleId)
    readonly property var door: ModuleService.buttons[root.moduleId] ?? null

    Component.onCompleted: ModuleService.watch(root.moduleId, true)
    Component.onDestruction: {
        ModuleService.watch(root.moduleId, false)
        ModuleService.hidePeek(root)
    }

    // The media piece opens a panel rather than a module (`Bar.activate`).
    readonly property bool open: root.button
        ? ModuleService.shownPanel === root.door.panel
        : root.moduleId === "media" ? ModuleService.shownPanel === "player"
        : ModuleService.openId === root.moduleId

    // Out always, never, or while the pointer is on it (not with the hover card).
    property real reveal: {
        if (root.figure === "on")
            return 1
        if (root.figure === "hover" && mouse.containsMouse && !root.cardHover)
            return 1
        return 0
    }

    readonly property string peekLabel: {
        if (root.button)
            return ""
        const name = Tr.t(ModuleService.entry(root.moduleId)?.name ?? "")
        return face.value !== "" ? `${name} · ${face.value}` : name
    }

    onPeekLabelChanged: {
        if (ModuleService.peekSource === root)
            ModuleService.peekText = root.peekLabel
    }

    // A moment's rest before the card, so passing over pieces shows nothing.
    Timer {
        id: peekIntent

        interval: 280
        onTriggered: ModuleService.showPeek(root, root.peekLabel)
    }

    // Fast, on a curve that starts quickly, so it answers the pointer at once.
    Behavior on reveal { Move { duration: Theme.durationMedium } }

    // Hidden when the machine lacks the module, or when it is set to show only
    // while running and is not; the Row closes up.
    visible: ModuleService.shows(root.moduleId, root.ownWhen)
    implicitWidth: root.button ? Theme.capsuleHeight : face.implicitWidth
    implicitHeight: Theme.capsuleHeight
    width: root.implicitWidth
    height: root.implicitHeight

    // Highlight on hover and while its detail or panel is open. Alone, it
    // fills the capsule.
    Rectangle {
        anchors.centerIn: parent
        width: parent.width - (root.alone ? 0 : 2)
        height: Theme.capsuleHeight - (root.alone ? 0 : 6)
        radius: height / 2
        color: Theme.surfaceHoverIn(QsWindow.window)
        opacity: mouse.containsMouse || root.open ? 1 : 0

        Behavior on opacity { Fade { duration: Theme.durationFast } }
    }

    // Painted in while its panel is open.
    Icon {
        anchors.centerIn: parent
        visible: root.button
        name: root.door ? root.door.glyph : ""
        size: Theme.barMark
        active: root.open
    }

    ChipFace {
        id: face

        visible: !root.button
        moduleId: root.button || !ModuleService.shows(root.moduleId, root.ownWhen) ? "" : root.moduleId
        device: root.device
        shape: ModuleService.shapeOf(root.moduleId, root.ownShape)
        alone: root.alone
        reveal: root.reveal
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: {
            if (mouse.containsMouse && root.cardHover && root.peekLabel !== "") {
                peekIntent.restart()
            } else {
                peekIntent.stop()
                ModuleService.hidePeek(root)
            }
        }
        onClicked: {
            peekIntent.stop()
            ModuleService.hidePeek(root)
            if (root.button && root.door.panel)
                ModuleService.togglePanel(root.door.panel)
            else if (root.button)
                root.door.action()
            // The player with no player open has nothing to open onto.
            else if (ModuleService.has(root.moduleId))
                ModuleService.activate(root.moduleId)
        }
    }
}
