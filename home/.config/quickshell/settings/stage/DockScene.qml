// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D O C K   S C E N E                                                    │
// │   the dock on its edge, with the applications kept on it                 │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell.Widgets

import "../../theme"
import "../../services"
import "../../components"

// The dock at its size, on the edge and at the end it is set to. Magnifying,
// the icons swell under the pointer here as they do there; hiding, it goes
// and comes back once when that is switched on.
Item {
    id: root

    readonly property string edge: SettingsService.dockEdge
    readonly property string alignment: SettingsService.dockAlignment
    readonly property bool vertical: root.edge !== "bottom"
    readonly property bool shown: SettingsService.dockEnabled

    // Real ones, and the launcher's first where nothing is kept yet; the last
    // two stand for what is open without being kept.
    readonly property var icons: {
        const kept = Array.from(DockService.pinned).map(id => DockService.entryOf(id)).filter(app => app !== null)
        const others = LauncherService.applications.filter(app => kept.indexOf(app) < 0)
        const first = kept.length > 0 ? kept.slice(0, 6) : others.slice(0, 5)
        const running = SettingsService.dockRunning
            ? others.filter(app => first.indexOf(app) < 0).slice(0, 2) : []
        return first.map(app => ({ icon: app.icon, running: false }))
            .concat(running.map(app => ({ icon: app.icon, running: true })))
    }

    readonly property real length: strip.width + 2 * Theme.dockPadding
    // At a side the whole dock has to fit the stage's height.
    readonly property real zoom: root.vertical
        ? Math.min(0.72, (root.height - 8) / (root.length + 2 * Theme.dockMargin))
        : Math.min(0.72, root.width / (root.length + 60))

    property real tucked: 0
    readonly property bool hides: SettingsService.dockAutohide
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

        // Windows pass under the dock; hiding only over them, there are none.
        WindowsPreview {
            anchors.fill: parent
            empty: !SettingsService.dockAutohide || SettingsService.dockAutohideWindows
        }

        Item {
            id: shelf

            readonly property real away: Theme.dockMargin + Theme.dockThickness + 8
            readonly property real retreat: (root.shown ? root.tucked : 1) * shelf.away

            readonly property real along: root.alignment === "start" ? Theme.dockMargin
                : root.alignment === "end"
                ? (root.vertical ? desk.height : desk.width) - root.length - Theme.dockMargin
                : ((root.vertical ? desk.height : desk.width) - root.length) / 2

            width: root.vertical ? Theme.dockThickness : root.length
            height: root.vertical ? root.length : Theme.dockThickness
            x: root.edge === "left" ? Theme.dockMargin - shelf.retreat
                : root.edge === "right" ? desk.width - Theme.dockMargin - width + shelf.retreat
                : shelf.along
            y: root.vertical ? shelf.along : desk.height - Theme.dockMargin - height + shelf.retreat

            Behavior on x { Move {} }
            Behavior on y { Move {} }
            Behavior on width { Move {} }
            Behavior on height { Move {} }

            SoftShadow { anchors.fill: parent; radius: Theme.dockRadius; visible: Theme.dockShadowShown }

            Rectangle {
                id: ground

                anchors.fill: parent
                radius: Theme.dockRadius
                color: Theme.groundAt(Theme.dockStyle, SettingsService.dockOpacity / 100)
                border.color: Theme.rimOf(Theme.dockStyle)
                border.width: Theme.dockGlass ? 1 : 0

                GlassSheen {
                    shape: ground
                    style: Theme.dockStyle
                    visible: Theme.dockGlass
                }
            }

            HoverHandler { id: hover }

            Item {
                id: strip

                readonly property int step: Theme.dockIcon + Theme.dockGap
                readonly property int lead: SettingsService.dockLauncher ? strip.step + 9 : 0
                readonly property int kept: root.icons.filter(entry => !entry.running).length

                // Its length, whichever way it lies.
                width: strip.lead + root.icons.length * strip.step - Theme.dockGap
                    + (strip.kept < root.icons.length ? Theme.dockGap : 0)

                function spot(index: int): real {
                    return Theme.dockPadding + strip.lead + index * strip.step
                        + (index >= strip.kept ? Theme.dockGap : 0)
                }

                Icon {
                    visible: SettingsService.dockLauncher
                    readonly property real slot: Theme.dockPadding + (Theme.dockIcon - width) / 2
                    x: root.vertical ? (shelf.width - width) / 2 : slot
                    y: root.vertical ? slot : (shelf.height - height) / 2
                    name: "grid"
                    size: Math.round(Theme.dockIcon * 0.52)
                }

                Seam { visible: SettingsService.dockLauncher; at: Theme.dockPadding + strip.step + 1 }
                Seam {
                    visible: strip.kept < root.icons.length
                    at: strip.spot(strip.kept) - Theme.dockGap
                }

                Repeater {
                    model: root.icons

                    IconImage {
                        id: app

                        required property var modelData
                        required property int index

                        readonly property real slot: strip.spot(app.index)
                        readonly property real reach: {
                            if (!SettingsService.dockMagnify || !hover.hovered)
                                return 0
                            const at = root.vertical ? hover.point.position.y : hover.point.position.x
                            return Math.max(0, 1 - Math.abs(at - app.slot - Theme.dockIcon / 2) / (strip.step * 2.2))
                        }

                        x: root.vertical ? Theme.dockPadding : app.slot
                        y: root.vertical ? app.slot : Theme.dockPadding
                        implicitSize: Theme.dockIcon
                        source: Theme.appIcon(app.modelData.icon)
                        scale: 1 + 0.45 * app.reach
                        transformOrigin: root.edge === "left" ? Item.Left
                            : root.edge === "right" ? Item.Right : Item.Bottom

                        Behavior on scale { Fade { duration: Theme.durationFast } }
                    }
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: !root.shown
        text: Tr.t("The dock is off")
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeRegular
        font.weight: Font.DemiBold
        color: Theme.scrimText
        style: Text.Raised
        styleColor: Theme.scrim
    }

    component Seam: Rectangle {
        property real at: 0

        width: root.vertical ? Theme.dockIcon * 0.5 : 1
        height: root.vertical ? 1 : Theme.dockIcon * 0.5
        x: root.vertical ? (shelf.width - width) / 2 : at
        y: root.vertical ? at : (shelf.height - height) / 2
        color: Theme.hairline
    }
}
