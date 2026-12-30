// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M O V E                                                                │
// │   the shell's spatial animation · size, place and shape                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

// For anything that changes place, size or shape, in the curve the settings
// chose. Colour and opacity use `Fade`.
NumberAnimation {
    duration: Theme.durationMorph
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.moveCurve
}
