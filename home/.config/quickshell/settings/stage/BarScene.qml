// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B A R   S C E N E                                                      │
// │   the desk's top edge, with the bar as it is set now                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"
import "../../bar/widgets"
import "../../bar/modules"

// The bar's own sides (`BarZone`) and a clock where the island rests, placed
// as `Bar.qml` places them, over the windows the bar pushes down.
Item {
    id: root

    readonly property string style: SettingsService.barStyle
    readonly property bool bezel: root.style === "bezel"
    readonly property bool unified: root.style === "island" || root.bezel
    readonly property bool bare: !root.unified && SettingsService.barSides === "bare"
    readonly property real laneY: SettingsService.notched ? Theme.barTopMargin / 2 : Theme.barTopMargin
    readonly property int inset: 12
    readonly property real clockWidth: ModuleService.clockCore
    readonly property real slot: root.inset + Math.max(left.width, right.width) + 2 * Theme.capsuleSpacing
    // The whole bar shrinks rather than losing its ends to the stage's.
    readonly property real needed: 2 * (Math.max(left.width, right.width) + 24) + root.clockWidth + 40
    readonly property real zoom: Math.min(0.78, root.width / Math.max(1, root.needed))

    // Off the edge and back, once, when hiding is switched on.
    property real tucked: 0
    readonly property bool hides: SettingsService.barAutohide
    onHidesChanged: if (root.hides) peek.restart()

    SequentialAnimation {
        id: peek

        Move { target: root; property: "tucked"; to: 1 }
        PauseAnimation { duration: 700 }
        Move { target: root; property: "tucked"; to: 0 }
    }

    Item {
        id: desk

        width: root.width / root.zoom
        height: root.height / root.zoom
        scale: root.zoom
        transformOrigin: Item.TopLeft
        enabled: false

        // Taller than the stage, so the windows run off its foot.
        WindowsPreview {
            width: parent.width
            height: parent.height + 60
            reserve: Theme.barReserve
        }

        Item {
            id: bar

            width: parent.width
            height: Theme.barReserve
            y: -root.tucked * (Theme.barReserve + 8)

            // The one capsule, or the band along the edge.
            Rectangle {
                id: band

                visible: root.unified
                anchors.horizontalCenter: parent.horizontalCenter
                y: SettingsService.notched ? 0 : Theme.barTopMargin
                width: root.bezel ? parent.width : root.clockWidth + 2 * root.slot
                height: Theme.capsuleHeight + (SettingsService.notched ? Theme.barTopMargin : 0)
                radius: root.bezel ? 0 : Theme.capsuleHeight / 2
                topLeftRadius: SettingsService.notched ? 0 : radius
                topRightRadius: SettingsService.notched ? 0 : radius
                color: Theme.islandGround

                Behavior on width { Move {} }

                GlassSheen {
                    shape: band
                    visible: Theme.glass
                    edges: !SettingsService.notched
                }
            }

            NotchFillet {
                visible: root.style === "island" && SettingsService.notched
                x: band.x - width
                mirrored: true
            }

            NotchFillet {
                visible: root.style === "island" && SettingsService.notched
                x: band.x + band.width
            }

            BarZone {
                id: left

                entries: SettingsService.barItems("left")
                chromeless: root.unified || root.bare
                overWallpaper: root.bare
                y: root.laneY
                x: root.bezel ? SettingsService.barSideMargin + root.inset
                    : root.unified ? band.x + root.inset
                    : root.style === "spread" ? SettingsService.barSideMargin
                    : island.x - Theme.capsuleSpacing - left.width

                Behavior on x { Move {} }
                Behavior on y { Move {} }
            }

            BarZone {
                id: right

                entries: SettingsService.barItems("right")
                chromeless: root.unified || root.bare
                overWallpaper: root.bare
                y: root.laneY
                x: root.bezel ? bar.width - SettingsService.barSideMargin - root.inset - right.width
                    : root.unified ? band.x + band.width - root.inset - right.width
                    : root.style === "spread" ? bar.width - SettingsService.barSideMargin - right.width
                    : island.x + island.width + Theme.capsuleSpacing

                Behavior on x { Move {} }
                Behavior on y { Move {} }
            }

            StageIsland {
                id: island

                restWidth: root.clockWidth
                bare: root.unified

                ClockModule { anchors.fill: parent }
            }
        }

        Repeater {
            model: SettingsService.screenCorners ? [0, 90] : []

            ScreenCorner {
                required property int modelData

                x: modelData === 0 ? 0 : desk.width - width
                y: root.bezel ? band.height + bar.y : 0
                turn: modelData
                color: root.bezel ? Theme.islandGround : Theme.island
            }
        }
    }
}
