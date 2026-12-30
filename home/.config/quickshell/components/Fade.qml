// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   F A D E                                                                │
// │   the shell's effect animation · opacity, never overshooting             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

NumberAnimation {
    duration: Theme.durationMedium
    easing.type: Easing.OutCubic
}
