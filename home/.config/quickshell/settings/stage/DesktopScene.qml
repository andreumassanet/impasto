// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D E S K T O P   S C E N E                                              │
// │   the whole desk, with its widgets where they are                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// Every widget on this screen's grid, at its size and on its ground, drawn by
// the desktop's own faces and shrunk with the screen. With nothing on the
// wallpaper yet, three stand in for them.
Item {
    id: root

    readonly property string screenName: MonitorService.effectivePrimaryName
    readonly property var board: DesktopService.boardOn(root.screenName)
    readonly property real wide: root.board && root.board.width > 0 ? root.board.width : 1920
    readonly property real tall: root.board && root.board.height > 0 ? root.board.height : 1080
    readonly property var placed: DesktopService.widgetsOn(root.screenName)
        .filter(row => !DesktopService.isEdge(row))
    readonly property bool empty: root.placed.length === 0

    // The width of the stage, and the strip of the screen that has most in it.
    readonly property real zoom: Math.max(0.36, root.width / root.wide)
    readonly property var boxes: root.empty
        ? [{ x: 60, y: 90, width: 420, height: 200, id: "weather" },
           { x: 500, y: 90, width: 200, height: 200, id: "clock" },
           { x: 720, y: 90, width: 420, height: 200, id: "media" }]
        : root.placed.map(row => Object.assign({ id: row.id, row: row },
            DesktopService.geometry(row, root.wide, root.tall)))
    readonly property real shownHeight: root.height / root.zoom
    readonly property real from: {
        let best = 0, most = -1
        for (const box of root.boxes) {
            const start = Math.max(0, Math.min(box.y - 24, root.tall - root.shownHeight))
            const inside = root.boxes.reduce((sum, other) => sum + Math.max(0,
                Math.min(other.y + other.height, start + root.shownHeight) - Math.max(other.y, start)) * other.width, 0)
            if (inside > most) {
                most = inside
                best = start
            }
        }
        return best
    }
    readonly property real side: Math.max(0, (root.wide * root.zoom - root.width) / 2)

    Wallpaper {
        x: -root.side
        y: -root.from * root.zoom
        width: root.wide * root.zoom
        height: root.tall * root.zoom
    }

    Item {
        x: -root.side
        y: -root.from * root.zoom
        width: root.wide
        height: root.tall
        scale: root.zoom
        transformOrigin: Item.TopLeft
        enabled: false

        Repeater {
            model: root.boxes

            Item {
                id: widget

                required property var modelData

                readonly property var row: widget.modelData.row ?? null
                readonly property real solidity: (widget.row
                    ? DesktopService.opacityOf(widget.row) : SettingsService.desktopOpacity) / 100
                readonly property bool bare: widget.row !== null && DesktopService.bare(widget.row)

                x: widget.modelData.x
                y: widget.modelData.y
                width: widget.modelData.width
                height: widget.modelData.height

                SoftShadow {
                    anchors.fill: parent
                    radius: Theme.widgetRadius
                    visible: Theme.widgetShadowShown && !widget.bare && widget.solidity > 0.3
                }

                Rectangle {
                    id: ground

                    anchors.fill: parent
                    visible: !widget.bare
                    radius: Theme.widgetRadius
                    color: Theme.groundAt(Theme.deskStyle, widget.solidity)
                    border.color: Theme.rimOf(Theme.deskStyle)
                    border.width: Theme.deskGlass ? 1 : 0

                    GlassSheen {
                        shape: ground
                        style: Theme.deskStyle
                        visible: Theme.deskGlass
                    }
                }

                // By its file, so a face that will not load leaves its card
                // and its name behind and not an empty page.
                Loader {
                    id: face

                    anchors.fill: parent
                    Component.onCompleted: face.setSource("../../desktop/Face.qml", widget.row
                        ? { moduleId: widget.modelData.id, family: DesktopService.familyOf(widget.row),
                            variant: DesktopService.variantOf(widget.row), ink: DesktopService.inkFor(widget.row), row: widget.row }
                        : { moduleId: widget.modelData.id,
                            family: widget.width > widget.height ? "4x2" : "2x2" })
                }

                Text {
                    anchors.centerIn: parent
                    visible: face.status !== Loader.Ready
                    textFormat: Text.PlainText
                    text: Tr.t(ModuleService.entry(widget.modelData.id)?.name ?? "")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                }
            }
        }
    }
}
