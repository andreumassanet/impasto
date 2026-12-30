// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S O F T   S H A D O W                                                  │
// │   the shadow under a capsule or a card in a preview                      │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Effects

import "../../theme"

RectangularShadow {
    radius: Theme.radiusMedium
    blur: Theme.shadowRange
    spread: 2
    opacity: Theme.shadowOpacity
    color: Theme.shadowColor
}
