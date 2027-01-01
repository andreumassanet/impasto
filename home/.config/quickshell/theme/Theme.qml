// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T H E M E                                                              │
// │   design tokens · consumed by every component                            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell

import "../services"

// Design tokens for the whole shell. Components read Theme.<token> and never
// hardcode a colour, so a palette change repaints everything.
QtObject {
    id: root

    // ── ACTIVE THEME ────────────────────────────────────────────────────────

    property string activeId: "adaptive"
    property string activeName: "Adaptive (Wallpaper)"

    // ── ISLAND ──────────────────────────────────────────────────────────────

    // Pure black in every palette: the island is the shell's identity, not a
    // themed surface. What changes is how much of it there is
    // (`SettingsService.surfaceStyle`): solid, or glass — the terminal's own
    // ground, the accent scaled towards black at kitty's opacity, over the
    // compositor's blur, with a lit edge — or liquid, a clear pane of light
    // frosted over the blur, lit harder. `island` stays opaque for what is
    // cut out of it; the island, the capsules and the toasts are painted in
    // `islandGround`, and what sits on them in white washes.
    // Game mode is solid everywhere: no glass to blur behind.
    readonly property string surfaceStyle: SettingsService.gameMode ? "classic" : SettingsService.surfaceStyle
    readonly property bool solid: !root.seeThrough(root.surfaceStyle)
    readonly property bool glass: root.seeThrough(root.surfaceStyle)

    // Both glasses let the screen through; only classic does not.
    function seeThrough(style: string): bool {
        return style === "glass" || style === "liquid"
    }

    readonly property color island: "#000000"
    readonly property color islandGround: root.groundOf(root.surfaceStyle)

    // The terminal's ground: `TERMINAL_TINT` and kitty's `background_opacity`.
    readonly property real terminalTint: 0.22
    readonly property real terminalOpacity: 0.90
    readonly property color terminalGround: Qt.rgba(root.accent.r * root.terminalTint,
        root.accent.g * root.terminalTint, root.accent.b * root.terminalTint, root.terminalOpacity)

    // The liquid ground: a light, cool frost rather than the accent's tint,
    // so the blurred wallpaper reads through it in its own colours.
    // Dense enough that muted text holds over a pale wallpaper, where half
    // the alpha leaves the island mid grey.
    readonly property color liquidGround: Qt.rgba(0.06, 0.07, 0.09, 0.66)

    // Any style's ground and rim, for a picture of one that is not chosen.
    function groundOf(style: string): color {
        return style === "liquid" ? root.liquidGround
            : style === "glass" ? root.terminalGround : root.island
    }

    // A ground at a fraction of its own opacity: the Background slider's,
    // which thins the glass the way it thins the black.
    function groundAt(style: string, fraction: real): color {
        const ground = root.groundOf(style)
        return Qt.rgba(ground.r, ground.g, ground.b, ground.a * fraction)
    }

    // Liquid's own rim is only a trace: its light is `litRim`, drawn by the
    // sheen from one side.
    function rimOf(style: string): color {
        return style === "liquid" ? Qt.rgba(1, 1, 1, 0.08)
            : style === "glass" ? Qt.rgba(1, 1, 1, 0.20) : "#262626"
    }
    // Depth is three fills, each a step up: a card, a control on it, and what is
    // chosen inside that control. Nothing is outlined.
    readonly property color islandSurface: "#1a1a1d"
    readonly property color islandSurfaceHover: "#29292d"
    readonly property color islandRaised: "#3a3a40"
    readonly property color islandBorder: "#29292d"

    // The desk's widgets have a ground of their own
    // (`SettingsService.desktopGround`; empty, from an old file, follows).
    readonly property string deskStyle: SettingsService.gameMode ? "classic"
        : SettingsService.desktopGround || root.surfaceStyle
    readonly property bool deskSolid: !root.seeThrough(root.deskStyle)
    readonly property bool deskGlass: root.seeThrough(root.deskStyle)

    // The dock's, the same way (`SettingsService.dockGround`).
    readonly property string dockStyle: SettingsService.gameMode ? "classic"
        : SettingsService.dockGround || root.surfaceStyle
    readonly property bool dockGlass: root.seeThrough(root.dockStyle)

    // The same three on glass: white veils, by style. Only the bar's and the
    // desk's windows are glass, each in its own style (a `glassy` window
    // with a `groundStyle`), and the dock, which asks `dockStyle` directly;
    // everything else — the settings, the lock — stays black, so a part
    // drawn in both asks by its window (`surfaceIn`).
    function veilOf(style: string): color {
        return style === "liquid" ? Qt.rgba(1, 1, 1, 0.07)
            : style === "glass" ? Qt.rgba(1, 1, 1, 0.08) : root.islandSurface
    }

    function veilHoverOf(style: string): color {
        return style === "liquid" ? Qt.rgba(1, 1, 1, 0.13)
            : style === "glass" ? Qt.rgba(1, 1, 1, 0.14) : root.islandSurfaceHover
    }

    function veilLineOf(style: string): color {
        return style === "liquid" ? Qt.rgba(1, 1, 1, 0.18)
            : style === "glass" ? Qt.rgba(1, 1, 1, 0.12) : root.islandBorder
    }

    function veilRaisedOf(style: string): color {
        return style === "classic" ? root.islandRaised : Qt.rgba(1, 1, 1, 0.24)
    }

    function styleIn(window: var): string {
        return !!window && window.glassy === true && !SettingsService.gameMode
            ? (window.groundStyle ?? root.surfaceStyle) : "classic"
    }

    function surfaceIn(window: var): color {
        return root.veilOf(root.styleIn(window))
    }

    function surfaceHoverIn(window: var): color {
        return root.veilHoverOf(root.styleIn(window))
    }

    function surfaceRaisedIn(window: var): color {
        return root.veilRaisedOf(root.styleIn(window))
    }

    function borderIn(window: var): color {
        return root.veilLineOf(root.styleIn(window))
    }
    // The outline of the island, the capsules and the desk's widgets: the
    // hairline on solid, a line of light on glass.
    readonly property color islandRim: root.rimOf(root.surfaceStyle)
    // A see-through ground under the pointer: the same glass, a little lit.
    readonly property color islandGroundLit: Qt.tint(root.islandGround, Qt.rgba(1, 1, 1, 0.10))
    // Under the bar's icons when its sides are on the wallpaper.
    readonly property color barShadow: "#000000"
    readonly property int barShadowReach: 8
    // An empty workspace there: white held back, not the dim grey made for
    // a black ground.
    readonly property color barInkDim: Qt.rgba(1, 1, 1, 0.72)
    // The glass style's thick edge (`GlassSheen`): light caught inside the
    // rim, and falling from the top edge.
    readonly property real glassEdge: 0.12
    readonly property color glassSheen: Qt.rgba(1, 1, 1, 0.10)

    // The same, by style: liquid catches more of it, from one side.
    function edgeOf(style: string): real {
        return style === "liquid" ? 0.72 : root.glassEdge
    }

    // Liquid is lit from one side (`LitEdge`): its rim and thick edge are full
    // at the top-left and bottom-right corners and fade to `litTrace` toward
    // the other two.
    function litOf(style: string): bool {
        return style === "liquid"
    }

    readonly property real litRim: 0.88
    readonly property real litTrace: 0.06

    function sheenOf(style: string): color {
        return style === "liquid" ? Qt.rgba(1, 1, 1, 0.20) : root.glassSheen
    }

    // An application's icon, from the theme chosen in Settings, or else from
    // the one `shell.qml` names and from the application's own. WhiteSur draws
    // some under another name, and every file manager as the Finder.
    readonly property var whiteSurAliases: ({
        "vesktop": "Vesktop",
        "org.gnome.Nautilus": "impasto-files",
        "thunar": "impasto-files",
        "org.xfce.thunar": "impasto-files"
    })

    function appIcon(name: string): string {
        const wanted = IconService.theme.startsWith("WhiteSur") ? root.whiteSurAliases[name] ?? name : name
        return IconService.find(wanted) || Quickshell.iconPath(wanted, true)
    }

    // How far down a shape that light reaches, in pixels, so a short pane and
    // a tall one are lit alike; a shape shorter than this keeps some at its
    // foot.
    readonly property int glassSheenDepth: 48

    // ── SEMANTIC COLOURS ────────────────────────────────────────────────────

    property color background: "#0c0c0c"
    property color surface: "#141414"
    property color surfaceHover: "#202020"
    property color border: "#282828"
    property color text: "#ffffff"
    property color paletteMuted: "#8e8e93"
    // The palette's muted grey, lifted toward the text while any ground is
    // liquid: over a pale wallpaper that glass measures mid grey, where the
    // palette's own grey is under 2:1.
    readonly property color textMuted: root.litOf(root.surfaceStyle)
            || root.litOf(root.dockStyle) || root.litOf(root.deskStyle)
        ? Qt.tint(root.paletteMuted, Qt.alpha(root.text, root.mutedLift))
        : root.inkAt(root.paletteMuted, 7.6)
    // A step below, for what is only there to be found: units, times, counts.
    readonly property color textFaint: root.contrasting(root.paletteMuted, 4.6)
    readonly property real mutedLift: 0.45
    property color accent: "#0a84ff"
    property color accentHover: "#409cff"
    property color accentText: "#ffffff"

    // ── ACCENT JOBS ─────────────────────────────────────────────────────────
    //
    // The accent as each job needs it, by contrast on the island's black, so a
    // wallpaper's near-black accent still reads: `accentFill` under what is on
    // or filled (with `accentOn` over it), `accentTint` for the ground of what
    // is chosen, `accentTintHigh` a control on that ground, `accentInk` for
    // text, icons and lines. `accent` itself is only for showing the palette.
    readonly property color accentFill: root.contrasting(root.accent, 4.2)
    readonly property color accentTint: root.contrasting(root.accent, 1.5)
    readonly property color accentTintHigh: root.contrasting(root.accent, 1.8)
    readonly property color accentInk: root.contrasting(root.accent, 11.5)
    readonly property color accentOn: "#ffffff"

    function luminance(colour: color): real {
        const channel = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
        return 0.2126 * channel(colour.r) + 0.7152 * channel(colour.g) + 0.0722 * channel(colour.b)
    }

    // The same hue at the lightness that stands `ratio` to 1 on black.
    function contrasting(colour: color, ratio: real): color {
        const hue = Math.max(0, colour.hslHue)
        const saturation = colour.hslHue < 0 ? 0 : colour.hslSaturation
        let low = 0
        let high = 1
        for (let i = 0; i < 12; i++) {
            const middle = (low + high) / 2
            if ((root.luminance(Qt.hsla(hue, saturation, middle, 1)) + 0.05) / 0.05 < ratio)
                low = middle
            else
                high = middle
        }
        return Qt.hsla(hue, saturation, high, 1)
    }

    // A colour as it is where it already reads, lifted where it does not.
    function inkAt(colour: color, ratio: real): color {
        return (root.luminance(colour) + 0.05) / 0.05 >= ratio ? colour : root.contrasting(colour, ratio)
    }

    property color red: "#ff453a"
    // Red under `accentOn`, for what is asked twice or thrown away.
    readonly property color redFill: root.contrasting(root.red, 4.2)
    property color green: "#32d74b"
    property color yellow: "#ffd60a"
    property color blue: "#0a84ff"

    // Status indicators are fixed: a wallpaper-derived accent must not change
    // what a battery ring means.
    readonly property color indicator: "#ffffff"
    readonly property color indicatorDim: "#4d4d4d"
    readonly property color indicatorGood: "#32d74b"
    readonly property color indicatorWarn: "#ffd60a"
    readonly property color indicatorBad: "#ff453a"
    readonly property color indicatorTimer: "#64d2ff"

    // What is being watched or listened to, in a phone's colours for the
    // same thing: the microphone orange, the camera green, the screen blue.
    // Fixed, as warnings are.
    readonly property color privacyMicrophone: "#ff9f0a"
    readonly property color privacyCamera: root.indicatorGood
    readonly property color privacyScreen: "#0a84ff"

    // One coat per pet species. Fixed, so a pet looks the same on every
    // wallpaper and palette.
    readonly property color petDot: "#cba6f7"
    readonly property color petSprout: "#a6e3a1"
    readonly property color petEmber: "#f38ba8"
    readonly property color petSol: "#f9e2af"
    readonly property color petDrift: "#89b4fa"

    // Ground and ink over photographs. Fixed, since the ground is always dark.
    readonly property color scrim: "#bf000000"
    // Not `onScrim`: QML parses "on" + capital as a signal handler.
    readonly property color scrimText: "#ffffff"
    readonly property color hairline: "#20ffffff"

    // Sticky-note paper: a palette tint washed towards white, with ink that
    // stays dark in every palette.
    readonly property color paperWash: "#c4ffffff"
    readonly property color paperInk: "#1c1c1e"
    readonly property color paperInkMuted: "#8a1c1c1e"
    readonly property color paperLine: "#261c1c1e"

    // Contribution graph, empty to busiest. GitHub's dark ramp, fixed across
    // palettes; the empty step is lifted off black so it reads as a cell.
    readonly property var githubLevels: [
        "#26292e", "#0e4429", "#006d32", "#26a641", "#39d353"
    ]

    // Ranked groups in a chart, as steps of the accent: one hue, so no two
    // groups collide whatever the palette. Everything past them is `text` at
    // `rankRest`.
    readonly property var rankShades: [1, 0.62, 0.4, 0.24]
    readonly property real rankRest: 0.14

    function rankColorIn(rank: int, accent: color, text: color): color {
        return rank >= 0 && rank < root.rankShades.length
            ? Qt.rgba(accent.r, accent.g, accent.b, root.rankShades[rank])
            : Qt.rgba(text.r, text.g, text.b, root.rankRest)
    }

    readonly property int paletteTransition: 260

    Behavior on background   { ColorAnimation { duration: root.paletteTransition } }
    Behavior on surface      { ColorAnimation { duration: root.paletteTransition } }
    Behavior on surfaceHover { ColorAnimation { duration: root.paletteTransition } }
    Behavior on border       { ColorAnimation { duration: root.paletteTransition } }
    Behavior on text         { ColorAnimation { duration: root.paletteTransition } }
    Behavior on paletteMuted { ColorAnimation { duration: root.paletteTransition } }
    Behavior on accent       { ColorAnimation { duration: root.paletteTransition } }
    Behavior on accentHover  { ColorAnimation { duration: root.paletteTransition } }
    Behavior on accentText   { ColorAnimation { duration: root.paletteTransition } }

    // ── METRICS ─────────────────────────────────────────────────────────────

    // The bar's scale. Ring chips, the resting island and the one-capsule
    // band are all one capsule tall.
    readonly property int capsuleHeight: SettingsService.barHeight
    readonly property int barTopMargin: SettingsService.barMargin
    readonly property int capsuleSpacing: 8

    // Exclusive zone: exactly what the bar paints. Hyprland adds `gaps_out`
    // below it, so reserving more leaves a larger top gap than on the other
    // edges.
    readonly property int barReserve: root.barTopMargin + root.capsuleHeight

    // Where the bar's input region ends: 8 px of slack under the capsules.
    readonly property int barBand: root.barReserve + 8

    // ── DESKTOP GRID ────────────────────────────────────────────────────────
    //
    // Widgets span whole cells. The gutter matches Hyprland's `gaps_out`.
    // A square is at least `desktopCell` and grows up to `desktopCellLargest`
    // so the board's margin is the same on all four sides
    // (`DesktopService.gridFor`). At the least, a 4 × 2 widget is 398 × 190,
    // which fits a two-row module card with one gutter around it; a larger
    // detail needs a larger cell.
    readonly property int desktopCell: 86
    readonly property int desktopCellLargest: 108
    readonly property int desktopGutter: 18
    readonly property int desktopStride: root.desktopCell + root.desktopGutter

    // ── CONTROL CENTRE GRID ─────────────────────────────────────────────────
    //
    // Up to 6 × 8 cells (`ControlsService.columns`, `rows`); one cell is one
    // toggle tile, and blocks span whole cells. A round button in the session
    // and shortcut blocks, and the gap between two: six across two cells.
    readonly property int centreColumns: 6
    readonly property int centreRows: 8
    // Three columns of cells are `panelWidth` across with its padding.
    readonly property int centreButton: 44
    readonly property int centreButtonGap: 8
    readonly property int centreCellWidth: 152
    readonly property int centreCellHeight: 64
    readonly property int centreGutter: 8
    readonly property int centreStrideX: root.centreCellWidth + root.centreGutter
    readonly property int centreStrideY: root.centreCellHeight + root.centreGutter

    // The pager strip (dots and chevrons) along the bottom of a paged block.
    readonly property int centrePagerLane: 14
    // What a row is given instead of a cell's height, while the grid is not
    // being arranged, when what stands on it asks for it
    // (`ControlsService.wants`): a level is slimmer, pills carry a label.
    readonly property int centreLevel: 48
    readonly property int centrePills: 76
    readonly property int centreNet: 70

    readonly property int panelPadding: 14

    // ── PIECES ──────────────────────────────────────────────────────────────
    //
    // Every surface is made of the same few: a round button, a switcher, a
    // joined list, a level, a card. Island panels are `panelWidth` across, or
    // `panelWide` when they hold two columns.
    readonly property int panelWidth: 500
    readonly property int panelWide: 780
    readonly property int panelTop: 18
    readonly property int panelHeader: 44
    readonly property int panelGap: 8

    readonly property int controlHeight: 40
    readonly property int controlSmall: 32
    readonly property int joinGap: 2
    readonly property int rowHeight: 50
    readonly property int rowTall: 58
    readonly property int rowPadding: 16
    readonly property int rowGap: 14
    // The field a panel is searched from, and the ranked rows under it.
    readonly property int searchHeight: 54
    readonly property int resultHeight: 56

    // Icons, by where they sit: in a line of text, on a control, on a row,
    // and the mark of a page.
    readonly property int iconSmall: 16
    readonly property int iconBar: 18
    // On the bar, where line icons sit beside logos and the pet: an icon
    // carries a margin inside its box and a logo fills its own, so each gets
    // the box that leaves both as large to the eye.
    readonly property int barMark: Math.min(20, root.capsuleHeight - 8)
    readonly property int barLogo: Math.round(root.barMark * 0.8)
    readonly property int iconMedium: 20
    readonly property int iconLarge: 22
    readonly property int iconHuge: 28
    // How solid the coat behind a painted-in icon is.
    readonly property real iconCoat: 0.34

    readonly property real disabled: 0.42
    readonly property real pressed: 0.92

    // A page the control centre opens into (`DetailPage`): its header, then
    // sections, each a heading over levels or joined rows.
    readonly property int detailHeader: root.panelHeader
    readonly property int detailGap: 12
    readonly property int detailTitle: 38
    readonly property int detailHero: 76

    // The height of a page's header and its margins, and of a section under
    // it: joined rows `rowTall` or `rowHeight` tall, or levels.
    readonly property int detailBase: 2 * root.panelPadding + root.detailHeader
    // The header with the gap under it, which a page opened from the bar has not.
    readonly property int detailLead: root.detailHeader + root.detailGap

    function detailRows(rows: int, height: int): int {
        return root.detailTitle + rows * height + Math.max(0, rows - 1) * root.joinGap
    }

    function detailLevels(rows: int): int {
        return root.detailTitle + rows * root.centreLevel + Math.max(0, rows - 1) * root.panelGap
    }

    // ── MODULE CARDS ────────────────────────────────────────────────────────
    //
    // A module's detail (`ModuleCard`): the island's rim around it, its own
    // padding, a heading on a mark, then rows of one height — a limit, a fact,
    // a level or a choice — so every card has the same margins and one card
    // can be sized from its count of rows before it is built.
    readonly property int cardRowGap: 8
    // A segmented control's height, wherever it sits.
    readonly property int segmentHeight: 36

    // The card a detail opens on: a gauge at its left and the reading beside
    // it. Under it, headings (`CardHeading`) and joined rows.
    readonly property int cardReading: 148
    readonly property int cardGauge: 112
    readonly property int cardGaugeLine: 10
    readonly property int cardHeading: 20
    readonly property int cardTitled: root.cardHeading + root.panelGap
    // A card of hours, or of bars, under it.
    readonly property int cardStrip: 104
    // The month: its header, the weekdays, six weeks, and the picked day
    // with as many rows as it has.
    readonly property int calendarWeek: 46
    function calendarHeight(rows: int): int {
        return root.panelHeader + 28 + 6 * root.calendarWeek
            + root.panelGap + root.cardTitled + root.listHeight(rows, root.rowHeight)
    }

    // A joined list of `count` rows, and a panel of blocks a gap apart with its
    // padding: a block of 0 is not there.
    function listHeight(count: int, row: int): int {
        return count > 0 ? count * row + (count - 1) * root.joinGap : 0
    }

    function stackHeight(blocks: var): int {
        const shown = blocks.filter(block => block > 0)
        return 2 * root.panelPadding + shown.reduce((sum, block) => sum + block, 0)
            + Math.max(0, shown.length - 1) * root.panelGap
    }

    // A readout over the bar: the volume, the brightness, an event.
    readonly property int osdWidth: 340
    readonly property int osdHeight: 60
    readonly property int osdSlim: 300
    // The same upright, on the side of the screen.
    readonly property int edgeLevelWidth: 48
    readonly property int edgeLevelHeight: 220
    readonly property int edgeNoticeWidth: 112

    // The sky's own colours, wherever the weather is drawn.
    readonly property color skySun: "#ffc27a"
    readonly property color skyMoon: root.accentInk
    readonly property color skyRain: "#8fc7ff"

    // ── DOCK ────────────────────────────────────────────────────────────────
    //
    // Everything scales off the icon size. The margin matches `gaps_out`.
    readonly property int dockIcon: SettingsService.dockIconSize
    // Little room round the icons, so the icon is most of the dock.
    readonly property int dockPadding: 6
    readonly property int dockGap: root.capsuleSpacing
    readonly property int dockMargin: root.desktopGutter

    // The icons are centred across the dock; the running dot sits in the
    // padding on the screen-edge side. An icon is drawn `dockInset` inside its
    // square, so the dot clears both it and the rim.
    readonly property int dockDot: 4
    readonly property int dockInset: 1

    // The launcher button is a glyph narrower than an icon, so its square is
    // too: the mark with room either side, or it reads as a gap.
    readonly property int dockLauncher: Math.round(root.dockIcon * 0.7)
    readonly property int dockThickness: root.dockIcon + 2 * root.dockPadding

    // Screen-edge strip a hidden dock still listens on.
    readonly property int dockReveal: 4

    // Fixed width so a long window title does not stretch the menu.
    readonly property int dockMenuWidth: 250
    readonly property int dockMenuPadding: 6

    readonly property int dockRadius: root.desktopRadius

    // Hover scale when the dock does not magnify. Small enough that the
    // neighbours never move.
    readonly property real dockLift: 1.125


    // ── ON-SCREEN KEYBOARD ──────────────────────────────────────────────────

    // One key is a square of this side; wider keys are multiples of it.
    readonly property int oskKey: 46
    readonly property int oskFnKey: 32
    readonly property int oskGap: 5
    readonly property int oskPadding: 12
    readonly property int oskButton: 40

    // Magnifying, the icon under the pointer grows to this, and the swell
    // falls off over this many icons either side.
    readonly property real dockMagnify: 1.7
    readonly property real dockReach: 2.5

    // Matches Hyprland's `rounding`: widgets sit among windows.
    readonly property int desktopRadius: 22
    // A widget on the desk: a card on the wallpaper, rounder than a window.
    readonly property int widgetRadius: 30
    readonly property int widgetPadding: 18
    // A widget open as its own editor, and with a photo's picker in it.
    readonly property int editorWidth: 476
    readonly property int pickerWidth: 700
    // The border of a photo's print, and a record's grooves.
    readonly property color photoPaper: "#f4f1ea"
    readonly property color vinylGroove: "#12ffffff"
    // The screen's own corners, when they are rounded: the same curve.
    readonly property int screenRadius: root.desktopRadius

    // Outer less padding is inner: the island's corner, a card's, a control's,
    // and the corner two joined rows share.
    readonly property int radiusSmall: 12
    readonly property int radiusMedium: 20
    readonly property int radiusLarge: 34
    readonly property int radiusJoin: 6
    // A key cap, and the smallest pieces inside a control.
    readonly property int radiusCap: 8
    readonly property int radiusPill: 999

    // Corner radius for pictures, as a fraction of the box. They range from
    // 20 px to 58 px, and no fixed radius looks right at both ends.
    readonly property real pictureCorner: 0.24

    // Where the notch meets the screen edge.
    readonly property int radiusNotch: 6

    // ── FIXED COLOURS ───────────────────────────────────────────────────────
    //
    // For what can be told to keep one colour whatever the palette does (the
    // cursor, the sound bars); "palette" beside them is the accent.
    readonly property var fixedColours: [
        { id: "#000000", label: "Black" },
        { id: "#ffffff", label: "White" },
        { id: "#e5484d", label: "Red" },
        { id: "#f76b15", label: "Orange" },
        { id: "#f5c518", label: "Yellow" },
        { id: "#46a758", label: "Green" },
        { id: "#3b82f6", label: "Blue" },
        { id: "#8b5cf6", label: "Purple" },
        { id: "#e93d82", label: "Pink" }
    ]

    // ── SPECTRUM ────────────────────────────────────────────────────────────
    //
    // Sound bars along a screen edge, as they are placed: a bar
    // `spectrumBar` wide with `spectrumGap` between, reaching `spectrumReach`
    // in from the edge at full level and `spectrumFloor` in silence. Each strip
    // can change the three. Solid at the edge, fading to `spectrumTip` at the
    // end.
    readonly property int spectrumBar: 10
    readonly property int spectrumGap: 6
    readonly property int spectrumReach: 170
    readonly property int spectrumFloor: 3
    readonly property real spectrumBase: 0.95
    readonly property real spectrumTip: 0.25

    // cava reports linear amplitude; a fractional power keeps quiet passages
    // visible.
    readonly property real spectrumCurve: 0.55

    // ── SHADOW ──────────────────────────────────────────────────────────────
    //
    // Shared by Hyprland's `decoration:shadow` (CompositorService) and the
    // shell's own, so both sit at the same height. Each is drawn only while
    // its setting is on.
    readonly property int shadowRange: 14
    readonly property real shadowOpacity: 0.5
    readonly property color shadowColor: "#000000"

    // For the shell's own shadows. A Gaussian is at half strength on the edge
    // of its source shape, while Hyprland's shadow is at full strength against
    // the window; blurring a slightly grown copy moves the half-way point
    // outside the shape.
    readonly property int shadowSpread: 4

    // The bar's capsules are small and have open wallpaper on every side, so
    // the same reach reads much heavier. Scale the reach, keep the darkness.
    readonly property real shadowBarScale: 0.6
    readonly property int shadowBarRange: Math.round(root.shadowRange * root.shadowBarScale)
    readonly property int shadowBarSpread: Math.round(root.shadowSpread * root.shadowBarScale)

    // ── TYPOGRAPHY ──────────────────────────────────────────────────────────

    // Qt matches one family and never a list: a comma-separated stack names
    // no installed font, and fontconfig's default sans is drawn instead. Both
    // settings hold a stack, so Qt is handed the first family in it that
    // exists, or the generic name at the end when none of them do.
    readonly property var installedFonts: Qt.fontFamilies()

    function fontOf(stack: string): string {
        const names = stack.split(",")
        for (const name of names) {
            const family = name.trim()
            if (family !== "" && root.installedFonts.indexOf(family) !== -1)
                return family
        }
        return names[names.length - 1].trim()
    }

    readonly property string fontFamily: root.fontOf(SettingsService.fontFamily)
    readonly property string fontMono: root.fontOf(SettingsService.fontMono)

    // Type drawn very large: Inter's display cut, tighter and finer at that
    // size, when the family is Inter; any other family as it is.
    readonly property string fontDisplay: root.fontFamily === "Inter"
        ? root.fontOf("Inter Display, Inter") : root.fontFamily

    // The shell's own name, which keeps its face whatever family is chosen.
    readonly property string fontWordmark:
        root.fontOf(`Inter Display, Inter, ${root.fontFamily}`)

    // Handwriting, shipped with the shell: photo captions and notes.
    readonly property string fontSignature:
        root.fontOf(`Grape Nuts, Georgia, ${root.fontFamily}`)

    // Note bodies: handwriting unless switched off.
    readonly property string fontHand: SettingsService.notesHandwriting
        ? root.fontSignature : root.fontFamily

    readonly property int fontSizeLabel: 12
    readonly property int fontSizeSmall: 13
    readonly property int fontSizeRegular: 14
    readonly property int fontSizeMedium: 15
    readonly property int fontSizeLarge: 17
    // A panel's own heading, and the figure a card is about.
    readonly property int fontSizeTitle: 24
    readonly property int fontSizeFigure: 34

    // Desktop widgets are read from further away. `fontSizeDisplay` is for
    // faces that are a single number (the large clocks).
    readonly property int fontSizeWidget: 30
    readonly property int fontSizeDisplay: 68

    // ── MOTION ──────────────────────────────────────────────────────────────

    // Game mode stills the shell whatever the pace says: nothing morphs and
    // nothing loops while it is on.
    readonly property real motion: SettingsService.gameMode ? 0 : SettingsService.motionScale / 100
    readonly property bool lively: !SettingsService.gameMode
    // The shell's own shadows are blurred on the GPU, so game mode drops them
    // with the compositor's; the settings come back when it is off.
    readonly property bool barShadowShown: SettingsService.barShadow && !SettingsService.gameMode
    readonly property bool dockShadowShown: SettingsService.dockShadow && !SettingsService.gameMode
    readonly property bool widgetShadowShown: SettingsService.widgetShadow && !SettingsService.gameMode

    readonly property var easingCurves: [
        { id: "OutCubic", label: "Smooth",  type: Easing.OutCubic },
        { id: "OutQuint", label: "Snappy",  type: Easing.OutQuint },
        { id: "OutBack",  label: "Springy", type: Easing.OutBack },
        { id: "Linear",   label: "Flat",    type: Easing.Linear }
    ]

    readonly property int easing: {
        const curve = root.easingCurves.find(entry => entry.id === SettingsService.motionCurve)
        return curve ? curve.type : Easing.OutCubic
    }

    // A preset writes `motionScale` and `motionCurve` together; there is no
    // stored preset key.
    readonly property var motionPresets: [
        { id: "smooth",  label: "Smooth",  scale: 100, curve: "OutCubic" },
        { id: "snappy",  label: "Snappy",  scale: 70,  curve: "OutQuint" },
        { id: "springy", label: "Springy", scale: 110, curve: "OutBack" },
        { id: "off",     label: "None",    scale: 0,   curve: "Linear" }
    ]

    function easingTypeOf(id: string): int {
        const curve = root.easingCurves.find(entry => entry.id === id)
        return curve ? curve.type : Easing.OutCubic
    }

    readonly property int durationFast: Math.round(140 * root.motion)
    readonly property int durationMedium: Math.round(200 * root.motion)
    readonly property int durationMorph: Math.round(380 * root.motion)

    // The curve of everything that changes place, size or shape (`Move`), for
    // each of the settings' own. Only Springy passes its mark.
    readonly property var moveCurves: ({
        "OutCubic": [0.22, 1, 0.36, 1, 1, 1],
        "OutQuint": [0.22, 1, 0.36, 1, 1, 1],
        "OutBack": [0.42, 1.67, 0.21, 0.9, 1, 1],
        "Linear": [0, 0, 1, 1, 1, 1]
    })
    readonly property var moveCurve: root.moveCurves[SettingsService.motionCurve] ?? root.moveCurves.OutCubic

    // How long a text caret stays lit, and dark.
    readonly property int caretBlink: 530

    // A panel's rows arriving (`Rise`): how far, and how long after the last.
    readonly property int riseBy: 18
    readonly property int riseBeat: Math.round(26 * root.motion)

    // How long anything that screenshots the screen (lock, picker, capture)
    // waits after closing the island: the morph plus a couple of frames.
    readonly property int durationIslandGone: root.durationMorph + 40


    // ── CAPTURE ─────────────────────────────────────────────────────────────

    // Wash outside the selection. Neutral black: a tinted wash would recolour
    // the screenshot being cropped.
    readonly property color captureWash: "#99000000"

    readonly property int captureBarMargin: root.barTopMargin + 14

    // ── APPLICATION ─────────────────────────────────────────────────────────

    readonly property var tokens: [
        "background", "surface", "surfaceHover", "border", "text", "textMuted",
        "accent", "accentHover", "accentText", "red", "green", "yellow", "blue"
    ]

    // Tokens a palette does not define keep their current value.
    function apply(colors: var, name: string): void {
        if (!colors)
            return
        if (name)
            root.activeName = name
        for (const token of root.tokens) {
            if (colors[token])
                root[token === "textMuted" ? "paletteMuted" : token] = colors[token]
        }
    }
}
