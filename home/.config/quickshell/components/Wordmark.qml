// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W O R D M A R K                                                        │
// │   the shell's name, as it is always set                                  │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import "../theme"

Text {
    id: root

    property int size: Theme.fontSizeTitle

    text: "impasto"
    font.family: Theme.fontWordmark
    font.weight: Font.Bold
    font.pixelSize: root.size
    font.letterSpacing: -0.045 * root.size
    color: Theme.text
}
