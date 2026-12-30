// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T H E M E                                                              │
// │   login screen design tokens                                             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick

// Fixed tokens: the greeter runs before any user's palette applies. Values
// match the shell's fixed island colours and its default accent.
QtObject {
    id: root

    // ── COLOUR ──────────────────────────────────────────────────────────────

    // The shell's black and the fills that step up from it.
    readonly property color island: "#000000"
    readonly property color islandSurface: "#1a1a1d"
    readonly property color islandSurfaceHover: "#29292d"
    readonly property color islandRaised: "#3a3a40"

    readonly property color text: "#ffffff"
    readonly property color textMuted: "#9b9ba0"

    // The shell's default accent, as the ground of what is chosen, a mark
    // on that ground, and the ink over it.
    readonly property color accentTint: "#002c58"
    readonly property color accentTintHigh: "#003870"
    readonly property color accentInk: "#8bc5ff"

    readonly property color indicatorGood: "#32d74b"
    readonly property color indicatorWarn: "#ffd60a"
    readonly property color indicatorBad: "#ff453a"

    // ── METRIC ──────────────────────────────────────────────────────────────

    readonly property int capsuleHeight: 32
    readonly property int barTopMargin: 16

    readonly property int controlHeight: 40
    readonly property int rowHeight: 50
    readonly property int rowPadding: 16
    readonly property int rowGap: 14
    readonly property int joinGap: 2
    readonly property int panelGap: 8
    readonly property int panelPadding: 14
    readonly property int iconSmall: 16
    readonly property int iconBar: 18
    readonly property int iconMedium: 20
    readonly property int iconLarge: 22
    readonly property real iconCoat: 0.34

    readonly property int radiusJoin: 6
    readonly property int radiusMedium: 20
    readonly property int radiusLarge: 34
    readonly property int radiusPill: 999

    // ── TYPE ────────────────────────────────────────────────────────────────

    // Qt matches one family and never a list: a comma-separated stack names
    // no installed font, and the default sans is drawn instead. Qt is handed
    // the first family in the stack that exists.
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

    readonly property string fontFamily:
        root.fontOf("Inter, Cantarell, SF Pro Text, sans-serif")

    // Inter's display cut, for the clock.
    readonly property string fontDisplay:
        root.fontOf("Inter Display, Inter, Cantarell, sans-serif")

    readonly property int fontSizeSmall: 13
    readonly property int fontSizeRegular: 14
    readonly property int fontSizeLarge: 17
    readonly property int fontSizeDate: 26
    readonly property int fontSizeClock: 300

    // ── MOTION ──────────────────────────────────────────────────────────────

    readonly property int durationFast: 140
    readonly property int durationMedium: 200
    readonly property int durationMorph: 380
    readonly property int easing: Easing.OutCubic
    // The curve of what moves (`Move`).
    readonly property var moveCurve: [0.22, 1, 0.36, 1, 1, 1]
    // A control held down.
    readonly property real pressed: 0.92
}
