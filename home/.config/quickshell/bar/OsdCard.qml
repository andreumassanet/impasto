// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   O S D   C A R D                                                        │
// │   a switch thrown, low on the screen · an icon alone                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Wayland

import "../theme"
import "../services"

// What a switch is now, on a surface of its own (`osdStyle: card`), so the
// island keeps its shape and its clock: one large icon, filled for on, plain
// for off, red for muted. Levels and messages stay on the island.
//
// Over everything, full-screen windows too: it is mapped when it shows, on
// the overlay layer, and gone after. It takes neither clicks nor keys.
PanelWindow {
    id: root

    required property bool live

    // The last switch, kept while the card fades.
    property string icon: ""
    property string tone: "off"
    property bool shown: false

    readonly property int duration: 1400

    WlrLayershell.namespace: "impasto-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}

    anchors.bottom: true
    margins.bottom: Math.round((root.screen?.height ?? 0) * 0.1)
    implicitWidth: 72
    implicitHeight: 72

    visible: root.shown || card.opacity > 0

    Connections {
        target: OsdService
        enabled: root.live

        function onFlipped(icon: string, tone: string): void {
            root.icon = icon
            root.tone = tone
            root.shown = true
            leave.restart()
        }
    }

    // The work moved to another screen: the next one shows there.
    onLiveChanged: if (!root.live) root.shown = false

    Timer {
        id: leave

        interval: root.duration
        onTriggered: root.shown = false
    }

    Rectangle {
        id: card

        anchors.fill: parent
        radius: Theme.radiusLarge
        color: Theme.islandGround
        border.color: Theme.borderIn(root)
        border.width: 1
        opacity: root.shown ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }

        // The icon in a disc, as the control centre's switches are.
        Rectangle {
            anchors.centerIn: parent
            width: 48
            height: 48
            radius: height / 2
            color: root.tone === "on" ? Theme.accent
                : root.tone === "bad" ? Theme.indicatorBad : Theme.surfaceHoverIn(root)

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: Theme.fontMono
                font.pixelSize: 26
                color: root.tone === "on" ? Theme.accentText
                    : root.tone === "bad" ? Theme.indicator : Theme.textMuted
            }
        }
    }
}
