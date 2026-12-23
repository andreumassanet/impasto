// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   O S D   C A R D                                                        │
// │   a change of state, low on the screen · an icon, a level                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Wayland

import "../theme"
import "../services"

// What a key just did, on a surface of its own (`osdStyle: card`), so the
// island keeps its shape and its clock. A switch is one large icon: filled is
// on, plain is off, red is muted. A level is its icon, a bar and the figure.
// Only a message with no such meaning (a device's name) has words.
//
// Over everything, full-screen windows too: it is mapped when it shows, on
// the overlay layer, and gone after. It takes neither clicks nor keys.
PanelWindow {
    id: root

    required property bool live

    // The last event, kept while the card fades: { icon, label, progress, tone }.
    property var event: ({ icon: "", label: "", progress: -1, tone: "" })
    property bool shown: false

    readonly property bool level: root.event.progress >= 0
    readonly property bool words: !root.level && root.event.label !== ""

    readonly property int cardHeight: 72
    readonly property int duration: 1400

    WlrLayershell.namespace: "impasto-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}

    anchors.bottom: true
    margins.bottom: Math.round((root.screen?.height ?? 0) * 0.1)
    // The card's widest, so the surface never changes size under it.
    implicitWidth: 420
    implicitHeight: root.cardHeight

    visible: root.shown || card.opacity > 0

    Connections {
        target: OsdService
        enabled: root.live

        function onCarded(event): void {
            root.event = event
            root.shown = true
            leave.restart()
        }
    }

    // The work moved to another screen: the next event shows there.
    onLiveChanged: if (!root.live) root.shown = false

    Timer {
        id: leave

        interval: root.duration
        onTriggered: root.shown = false
    }

    Rectangle {
        id: card

        anchors.centerIn: parent
        width: Math.min(root.width, row.width + (root.level || root.words ? 40 : 2 * row.y))
        height: root.cardHeight
        radius: root.level || root.words ? height / 2 : Theme.radiusLarge
        color: Theme.islandGround
        border.color: Theme.borderIn(root)
        border.width: 1
        opacity: root.shown ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }

        Row {
            id: row

            anchors.horizontalCenter: parent.horizontalCenter
            y: (parent.height - height) / 2
            spacing: 14

            // The icon in a disc, as the control centre's switches are.
            Rectangle {
                width: 48
                height: 48
                radius: height / 2
                color: root.event.tone === "on" ? Theme.accent
                    : root.event.tone === "bad" ? Theme.indicatorBad
                    : root.event.tone === "off" ? Theme.surfaceHoverIn(root) : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: root.event.icon
                    font.family: Theme.fontMono
                    font.pixelSize: 26
                    color: root.event.tone === "on" ? Theme.accentText
                        : root.event.tone === "off" ? Theme.textMuted : Theme.indicator
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.level
                width: 190
                height: 8
                radius: height / 2
                color: Theme.surfaceHoverIn(root)

                Rectangle {
                    width: Math.max(parent.height, parent.width * Math.min(1, root.event.progress))
                    height: parent.height
                    radius: height / 2
                    color: root.event.tone === "bad" ? Theme.indicatorDim : Theme.accent
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.level || root.words
                // As wide as three digits, so the bar holds still.
                width: root.level ? 48 : Math.min(implicitWidth, 300)
                horizontalAlignment: root.level ? Text.AlignRight : Text.AlignLeft
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: root.level ? `${Math.round(root.event.progress * 100)}%` : root.event.label
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                color: Theme.text
            }
        }
    }
}
