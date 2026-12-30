// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B L E E D                                                              │
// │   what runs to the widget's edge, cut to its corners                     │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import Quickshell.Widgets

import "../../theme"

// A `ClippingRectangle` rather than `clip`, which is square-cornered.
ClippingRectangle {
    anchors.fill: parent
    radius: Theme.widgetRadius
    color: "transparent"
}
