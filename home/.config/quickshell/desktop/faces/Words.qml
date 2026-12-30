// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W O R D S                                                              │
// │   a line of text on a widget                                             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"

Text {
    elide: Text.ElideRight
    textFormat: Text.PlainText
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeSmall
    font.weight: Font.Medium
    // Figures of one width would widen a hyphen too.
    font.features: ({ "tnum": text.indexOf("-") < 0 ? 1 : 0 })
    color: Theme.text
}
