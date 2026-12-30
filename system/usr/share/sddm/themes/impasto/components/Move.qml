// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M O V E                                                                │
// │   the motion of anything that changes place, size or shape               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "."

NumberAnimation {
    duration: Theme.durationMorph
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.moveCurve
}
