// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L O C K F I G U R E S                                                  │
// │   one line of the lock's clock                                           │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"

Text {
    id: root

    property int size: 340

    anchors.horizontalCenter: parent.horizontalCenter
    // Spacing follows every figure, the last one too.
    anchors.horizontalCenterOffset: root.font.letterSpacing / 2
    font.family: Theme.fontDisplay
    font.pixelSize: root.size
    font.weight: Font.DemiBold
    font.letterSpacing: -Math.round(root.size * 0.05)
    font.features: { "tnum": 1 }
    // The other renderer cuts corners off figures this large.
    renderType: Text.CurveRendering
    color: Theme.text
}
