// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   R E A D I N G                                                          │
// │   the figure a widget is about, in the display cut                       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"

// Shrinks to the width it is given, when it is given one.
Text {
    property int size: Theme.fontSizeFigure

    textFormat: Text.PlainText
    font.family: Theme.fontDisplay
    font.pixelSize: size
    font.weight: Font.DemiBold
    font.letterSpacing: -size * 0.02
    // Figures of one width would widen a hyphen too.
    font.features: ({ "tnum": text.indexOf("-") < 0 ? 1 : 0 })
    fontSizeMode: Text.HorizontalFit
    minimumPixelSize: Math.min(size, Theme.fontSizeSmall)
    verticalAlignment: Text.AlignVCenter
    renderType: Text.CurveRendering
    color: Theme.text
}
