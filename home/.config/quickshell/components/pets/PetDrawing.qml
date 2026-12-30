// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P E T   D R A W I N G                                                  │
// │   a pet out of a table of cuts, with a face on it                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"

// What the three drawn styles share: a style hands over the cuts of a species,
// back to front (`PetPart`), and where its face goes (`PetSoftFace`). Detail
// falls away with the size, so the bar gets a silhouette and two eyes.
Item {
    id: root

    property real size: 40
    property color coat: Theme.petDot
    property string mood: "content"
    property real blink: 1
    property real chew: 0
    property bool starred: false

    property var parts: []
    property var face: ({})

    readonly property int detail: root.size < 26 ? 0 : root.size < 60 ? 1 : 2

    readonly property var cuts: {
        const out = []
        for (const part of root.parts) {
            if ((part.from ?? 0) > root.detail)
                continue
            out.push({ part: part, flipped: false })
            if (part.both)
                out.push({ part: part, flipped: true })
        }
        return out
    }

    PetCoat {
        id: dye
        coat: root.coat
    }

    Item {
        width: 100
        height: 100
        scale: root.size / 100
        transformOrigin: Item.TopLeft

        Repeater {
            model: root.cuts

            PetPart {
                required property var modelData

                part: modelData.part
                flipped: modelData.flipped
                tones: dye
            }
        }

        PetSoftFace {
            tones: dye
            place: root.face
            mood: root.mood
            blink: root.blink
            chew: root.chew
            starred: root.starred
            detail: root.detail
            // A line never thinner than a pixel and a bit.
            pen: Math.max(4, 120 / root.size)
        }
    }
}
