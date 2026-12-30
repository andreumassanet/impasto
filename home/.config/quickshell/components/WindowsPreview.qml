// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W I N D O W S   P R E V I E W                                          │
// │   two tiled windows, drawn at the numbers the sliders hold               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

import "../theme"
import "../services"

// The desk with three windows tiled on it, laid out, shaped and layered as the
// settings say, at 1:1 rather than to scale (a scaled-down screen would shrink
// the gaps and corners to a few pixels); a stage that wants more of the desk
// scales the whole. The focused window is drawn like kitty's.
//
// Reads the store before the compositor: `remember` stores on every drag step
// while the push to Hyprland is coalesced, so reading the compositor back
// would lag the slider.
Item {
    id: root

    // What the bar keeps clear along the top.
    property int reserve: 0
    // No windows, only what is under them.
    property bool empty: false

    readonly property int rounding: root.live("decoration:rounding", 22)
    readonly property int borderWidth: root.live("general:border_size", 0)
    readonly property int gapsIn: root.live("general:gaps_in", 7)
    readonly property int gapsOut: root.live("general:gaps_out", 18)
    readonly property real inactiveOpacity: root.live("decoration:inactive_opacity", 1)
    // hyprglass, which replaces Hyprland's blur on the windows it draws.
    readonly property bool glassed: SettingsService.windowGlass && CompositorService.glassAvailable
        && !SettingsService.gameMode
    readonly property bool lifted: SettingsService.windowShadow && !SettingsService.gameMode
    // Hyprland's blur size; zero is off. Approximated as size × 2^passes,
    // with look.lua's two passes.
    readonly property int blur: {
        const kept = SettingsService.compositor
        const raw = kept && kept["decoration:blur:enabled"] !== undefined
            ? kept["decoration:blur:enabled"]
            : CompositorService.value("decoration:blur:enabled", true)
        const on = String(raw) === "true" || raw === 1
        return on && !SettingsService.gameMode ? root.live("decoration:blur:size", 6) : 0
    }
    readonly property string layout: CompositorService.windowLayout

    function live(option: string, fallback: real): real {
        const kept = SettingsService.compositor
        if (kept && kept[option] !== undefined)
            return Number(kept[option])
        return Number(CompositorService.value(option, fallback))
    }

    implicitHeight: 190

    Component.onCompleted: {
        CompositorService.load()
        CompositorService.loadGlass()
    }

    // ── LAYOUT ──────────────────────────────────────────────────────────────

    readonly property real roomX: root.gapsOut
    readonly property real roomY: root.reserve + root.gapsOut
    readonly property real roomWidth: root.width - 2 * root.gapsOut
    readonly property real roomHeight: root.height - root.reserve - 2 * root.gapsOut
    // `gaps_in` applies to each side of each window, so 2× between the pair.
    readonly property real between: 2 * root.gapsIn

    // `[x, y, width, height]` of the focused window and the two after it.
    readonly property var places: {
        const x = root.roomX, y = root.roomY, w = root.roomWidth, h = root.roomHeight, g = root.between
        const half = (w - g) / 2
        if (root.layout === "scrolling") {
            // A row wider than the screen, running off its edge.
            const wide = w * 0.44
            return [[x, y, wide, h], [x + wide + g, y, wide, h], [x + 2 * (wide + g), y, wide, h]]
        }
        if (root.layout === "master") {
            const main = (w - g) * 0.55, rest = w - g - main, tall = (h - g) / 2
            return [[x, y, main, h], [x + main + g, y, rest, tall], [x + main + g, y + tall + g, rest, tall]]
        }
        const quarter = (half - g) / 2
        return [[x, y, half, h], [x + half + g, y, quarter, h], [x + half + g + quarter + g, y, quarter, h]]
    }

    // The windows arrive again, as the chosen preset has them arrive.
    readonly property string preset: SettingsService.animationPreset
    onPresetChanged: arrival.restart()

    Image {
        id: paper

        anchors.fill: parent
        source: WallpaperService.currentWallpaper ? `file://${WallpaperService.currentWallpaper}` : ""
        sourceSize.width: 1700
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Repeater {
        model: root.empty ? 0 : 3

        Pane { }
    }

    SequentialAnimation {
        id: arrival

        property real into: 1

        PropertyAction { target: arrival; property: "into"; value: 0 }
        PauseAnimation { duration: 260 }
        PropertyAction { target: arrival; property: "into"; value: 1 }
    }

    // A row from `Motion.presets`; Hyprland counts in deciseconds.
    readonly property var arriving: Motion.presets.find(row => row.id === root.preset) ?? null
    readonly property bool slides: String(root.arriving?.windows ?? "").startsWith("slide")
    readonly property bool still: !root.arriving || !root.arriving.curve
    readonly property int span: root.still ? 0 : root.arriving.slow * 100
    readonly property var bezier: root.still ? [0, 0, 1, 1, 1, 1] : root.arriving.curve.concat([1, 1])

    // ── ONE WINDOW ──────────────────────────────────────────────────────────

    component Pane: Item {
        id: pane

        required property int index

        readonly property var place: root.places[pane.index]
        readonly property bool focused: pane.index === 0
        // Hyprland clamps the radius to half the window.
        readonly property real corner: Math.min(root.rounding, pane.height / 2, pane.width / 2)
        // Only the last one arrives: the others are already there.
        readonly property real into: pane.index === 2 ? arrival.into : 1

        x: pane.place[0]
        y: pane.place[1]
        width: Math.max(0, pane.place[2])
        height: Math.max(0, pane.place[3])
        opacity: (pane.focused ? 1 : root.inactiveOpacity) * (pane.into === 0 ? 0 : 1)
        scale: root.slides ? 1 : 0.8 + 0.2 * pane.into
        transform: Translate {
            y: root.slides ? (1 - pane.into) * 60 : 0

            Behavior on y { enabled: !root.still && pane.into === 1; NumberAnimation { duration: root.span; easing.type: Easing.Bezier; easing.bezierCurve: root.bezier } }
        }

        Behavior on scale { enabled: !root.still && pane.into === 1; NumberAnimation { duration: root.span; easing.type: Easing.Bezier; easing.bezierCurve: root.bezier } }

        // The windows' own shadow: a grown silhouette, blurred.
        RectangularShadow {
            anchors.fill: parent
            visible: root.lifted
            opacity: Theme.shadowOpacity
            radius: pane.corner
            spread: Theme.shadowSpread
            blur: Theme.shadowRange * 1.6
            color: Theme.shadowColor
        }

        ClippingRectangle {
            anchors.fill: parent
            radius: pane.corner
            color: "transparent"
            border.width: root.borderWidth
            border.color: pane.focused ? Theme.accentFill : Theme.islandRaised
            contentUnderBorder: true

            // The wallpaper behind the window, offset to line up, as the
            // blur's source.
            Item {
                id: through

                anchors.fill: parent
                visible: false

                Image {
                    x: -pane.x
                    y: -pane.y
                    width: root.width
                    height: root.height
                    source: paper.source
                    sourceSize: paper.sourceSize
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            // look.lua sets the glass blur below Hyprland's (0.7 × 12 px vs
            // size 6 × 2 passes), so glass is sharper than blur. Saturation
            // 0.9 in the plugin is an offset of -0.10 here.
            MultiEffect {
                anchors.fill: parent
                source: through
                autoPaddingEnabled: false
                blurEnabled: root.glassed || root.blur > 0
                blur: 1
                blurMax: root.glassed ? 8 : Math.max(1, root.blur * 4)
                saturation: root.glassed ? -0.10 : 0
            }

            // The rim and the light from the top, under the window's own
            // ground as the plugin draws them, so they show only through it.
            Rectangle {
                anchors.fill: parent
                visible: root.glassed
                color: "transparent"
                radius: pane.corner
                border.width: 2
                border.color: Qt.rgba(1, 1, 1, 0.5)
            }

            Rectangle {
                width: parent.width
                height: parent.height * 0.45
                visible: root.glassed
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.25) }
                    GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) }
                }
            }

            Rectangle {
                anchors.fill: parent
                color: pane.focused ? Theme.groundOf(SettingsService.terminalGround || "glass")
                    : Qt.alpha(Theme.islandSurface, 0.94)
            }

            Lines {
                visible: pane.index !== 1
                x: 18
                y: 18
                room: pane.width - 36
                tint: pane.focused ? Theme.accentInk : Theme.textMuted
            }

            // Something with a toolbar and a picture in it.
            Item {
                anchors.fill: parent
                visible: pane.index === 1

                Rectangle {
                    x: 16
                    y: 16
                    width: Math.max(0, (parent.width - 32) * 0.6)
                    height: 18
                    radius: height / 2
                    color: Theme.islandRaised
                }

                Rectangle {
                    x: 16
                    y: 46
                    width: Math.max(0, parent.width - 32)
                    height: Math.max(0, parent.height - 62)
                    radius: Theme.radiusSmall
                    color: Theme.islandSurfaceHover
                }
            }
        }
    }

    // Text at a distance: bars of uneven length, one in three coloured.
    component Lines: Column {
        id: lines

        property real room: 0
        property color tint: Theme.accentInk

        spacing: 12

        Repeater {
            model: [0.42, 0.66, 0.9, 0.5, 0.78, 0.34, 0.7, 0.55, 0.82]

            Rectangle {
                required property real modelData
                required property int index

                width: lines.room * modelData * 0.8
                height: 8
                radius: height / 2
                color: index % 3 === 1 ? Qt.alpha(lines.tint, 0.5) : Qt.alpha(Theme.text, 0.16)
            }
        }
    }
}
