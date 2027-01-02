// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   E D G E   L E V E L                                                    │
// │   the volume and the brightness on the side of the screen                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell
import Quickshell.Wayland

import "../theme"
import "../services"
import "../components"

// What changed, on the side of the screen, for the ones set to "edge"
// (`OsdService.styleFor`): the island's own shape, joined to the edge when the
// island is, narrow and upright round a level, a small card with the icon over
// its words for the rest. On the right, or across from a dock that is there.
// It takes no clicks, and is not a surface at all while nothing shows.
PanelWindow {
    id: root

    required property bool live

    readonly property bool onLeft: SettingsService.dockEnabled && DockService.edge === "right"
    readonly property bool joined: SettingsService.notched
    readonly property int gap: root.joined ? 0 : Theme.barTopMargin

    property string icon: ""
    property string label: ""
    property real progress: 0
    property bool shown: false
    readonly property bool level: OsdService.isLevel(root.label, root.progress)

    // 1 in place, 0 past the edge.
    property real slide: root.shown ? 1 : 0

    Behavior on slide { Move { duration: Theme.durationMedium } }

    anchors.right: !root.onLeft
    anchors.left: root.onLeft
    // Room for either, so the surface never resizes.
    implicitWidth: Theme.edgeNoticeWidth + root.gap
    implicitHeight: Theme.edgeLevelHeight + 2 * fillet.height
    visible: root.live && (root.shown || root.slide > 0.001)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "impasto-level"
    mask: Region {}

    onLiveChanged: root.shown = false

    Connections {
        target: OsdService
        enabled: root.live

        function onRequested(icon: string, label: string, progress: real): void {
            if (OsdService.styleFor(label, progress) !== "edge")
                return
            root.icon = icon
            root.label = label
            root.progress = progress
            root.shown = true
            expiry.restart()
        }
    }

    Timer {
        id: expiry

        interval: 1600
        onTriggered: root.shown = false
    }

    Item {
        width: parent.width
        height: parent.height
        x: (root.onLeft ? -1 : 1) * (1 - root.slide) * (body.width + root.gap)

        NotchFillet {
            id: fillet

            visible: root.joined
            x: root.onLeft ? 0 : parent.width - width
            y: body.y - height
            rotation: 180
            mirrored: root.onLeft
        }

        NotchFillet {
            visible: root.joined
            x: root.onLeft ? 0 : parent.width - width
            y: body.y + body.height
            mirrored: !root.onLeft
        }

        Rectangle {
            id: body

            x: root.onLeft ? root.gap : parent.width - width - root.gap
            y: (parent.height - height) / 2
            width: root.level ? Theme.edgeLevelWidth : Theme.edgeNoticeWidth
            height: root.level ? Theme.edgeLevelHeight : notice.implicitHeight + 2 * 18
            radius: Theme.radiusMedium
            topLeftRadius: root.joined && root.onLeft ? 0 : radius
            bottomLeftRadius: topLeftRadius
            topRightRadius: root.joined && !root.onLeft ? 0 : radius
            bottomRightRadius: topRightRadius
            color: Theme.islandGround
            clip: true

            // From one shape to the other, only when it is already out.
            Behavior on width { enabled: root.slide === 1; Move {} }
            Behavior on height { enabled: root.slide === 1; Move {} }

            Column {
                id: notice

                visible: !root.level
                anchors.centerIn: parent
                width: Theme.edgeNoticeWidth - 2 * 10
                spacing: 10

                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: root.icon
                    size: Theme.iconHuge
                    active: true
                    color: Theme.indicator
                }

                Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    text: root.level ? "" : root.label
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.indicator
                }
            }

            Text {
                id: reading

                visible: root.level
                anchors.horizontalCenter: parent.horizontalCenter
                y: 14
                // The sign does not fit upright.
                textFormat: Text.PlainText
                text: root.label.replace("%", "")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
                color: Theme.indicator
            }

            Rectangle {
                id: track

                visible: root.level
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: reading.bottom
                anchors.topMargin: 10
                anchors.bottom: mark.top
                anchors.bottomMargin: 10
                width: 10
                radius: width / 2
                color: Theme.surfaceRaisedIn(QsWindow.window)

                Rectangle {
                    property real share: Math.max(0, Math.min(1, root.progress))

                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(width, parent.height * share)
                    radius: width / 2
                    color: Theme.indicator

                    Behavior on share { Move { duration: Theme.durationFast } }
                }
            }

            Icon {
                id: mark

                visible: root.level
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                name: root.icon
                size: Theme.iconLarge
                active: true
                color: Theme.indicator
                level: Math.max(0, Math.min(1, root.progress))
            }
        }
    }
}
